local _, W = ...
local prefix, channel
local offers, queue = {}, {}
local listings = {}
W.activeOffers = listings
W.offers, W.queue, W.capacity = offers, queue, 8
local nextJoin, nextPing, serial = 0, 0, 0
local nextVersion = 0
local active, me, realm, faction
-- Forever can hide realm names and return realm ID 0. Never derive a
-- character's ruleset from its current PvP flag, UI preset or realm name.
local function scope()
    local side=UnitFactionGroup("player")
    if side~="Alliance" and side~="Horde" then return end
    local rules,api=Enum and Enum.GameRule,C_GameRules
    if not rules or not rules.RPRuleset or not rules.PvPRuleset or not api or not api.IsGameRuleActive then return end
    local rp=api.IsGameRuleActive(rules.RPRuleset)
    local pvp=api.IsGameRuleActive(rules.PvPRuleset)
    local hc
    if rules.HardcoreRuleset then hc=api.IsGameRuleActive(rules.HardcoreRuleset)
    elseif api.IsHardcoreActive then hc=api.IsHardcoreActive() end
    if type(rp)~="boolean" or type(pvp)~="boolean" or type(hc)~="boolean" then return end
    local id=GetRealmID()
    if type(id)~="number" or id<0 or id>9999999 or id%1~=0 then return end
    local code=side:sub(1,1)..(rp and (pvp and "B" or "R") or (pvp and "P" or "N"))..(hc and "H" or "")
    return "WYFT2"..code..id,"WyftBoard"..code,side
end

local function sameRealm(name)
    local suffix=name:match("^.-%-(.*)$")
    return not suffix or suffix:gsub("%s",""):lower()==realm:lower()
end

local function key(name)
    if not name:find("-", 1, true) then name = name .. "-" .. realm end
    return name:lower()
end

-- Personal preferences never enter the advertisement or ranking protocol.
function W.preference(name)
    return WyftDB.providers[key(name)]
end

function W.setPreference(name,field,value)
    local id = key(name)
    local record = WyftDB.providers[id] or {}
    record[field] = value or nil
    WyftDB.providers[id] = next(record) and record or nil
    W.dirty = true
end

function W.avoided(name)
    local record = W.preference(name)
    return record and record.avoid
end

local function token()
    serial = serial + 1
    return time() .. "-" .. serial
end

local function byToken(owner,id)
    for _,service in ipairs(W.categories) do
        local k = owner and (owner.."|"..service) or service
        local row = (owner and offers or listings)[k]
        if row and row.token == id then return row,k end
    end
end

function W.notice(text)
    W.message = text
    print("|cff51e1c1Wyft:|r " .. text)
    W.dirty = true
end

local function valid(text, size)
    return type(text) == "string" and #text <= size and not text:find("[%c|]")
end

local function send(target, ...)
    if not prefix or (target and not sameRealm(target)) then return false end
    local route = target and "WHISPER" or "CHANNEL"
    target = target or W.channelID
    if not target then return false end
    local data = table.concat({...}, "|")
    if #data > 250 then return false end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, data, route, target)
    local codes = Enum and Enum.SendAddonMessageResult
    return ok and (result == nil or result == true or result == (codes and codes.Success or 0))
end

function W.sendTradeLink(code)
    local link = W.tradePackets(code)[1]
    if link and listings.craft then send(nil,"P",listings.craft.token,link) end
end

local function advertise(d)
    if not W.channelID then return end
    local ok
    if d.service == "summon" then
        ok = send(nil, "A", faction, d.token, d.fare, #queue, d.zone, d.spot)
    else
        ok = send(nil, "S", faction, d.token, d.fare, #queue, d.zone, d.spot, d.service, d.spec)
        if ok and d.service == "craft" then
            -- Send links separately to stay within the packet limit.
            local links = W.tradePackets(d.spec)
            for i=1,#links,3 do
                send(nil,"P",d.token,unpack(links,i,math.min(i+2,#links)))
            end
        end
    end
    -- Optional presentation data.
    if ok then
        local success,ranks = pcall(W.skillSummary,d)
        local _,race = UnitRace("player")
        send(nil,"M",d.token,W.class,UnitLevel("player"),UnitGUID("player") or "-",success and ranks or "-",
            race or "-",UnitSex("player") or 0)
        -- Keep M unchanged: older WYFT2 readers discard profiles with extra fields.
        -- One small update per provider, plus the first post of a new service.
        if not d.nextAd or GetTime()>=nextVersion then
            if send(nil,"Z",d.token,W.version) then nextVersion=GetTime()+60 end
        end
    end
    d.failed = not ok
    d.nextAd = GetTime() + (ok and 20 or 8)
    if not ok and not W.adFailed then W.notice("Listing send failed. Retrying.") end
    if not ok then W.adFailed = true end
end

function W.start(spot, price, service, spec, meetingZone)
    if not prefix then return W.notice("Cannot verify your faction, ruleset or realm. Marketplace offline.") end
    if not service then return W.notice("Choose a service before posting.") end
    if not W.canOffer(service) or (service ~= "craft" and W.services[service].class ~= select(2, UnitClass("player"))) then
        return W.notice("Your class cannot offer this service.")
    end
    spec = spec or ""
    if service == "craft" then
        W.captureLink()
        spec = W.publishedBooks()
        if spec == "" then return W.notice("Select a profession with a trade link first.") end
    end
    if service == "portal" and not W.canPortal(spec) then
        return W.notice("Choose a portal your Mage has learned.")
    end
    if not W.validSpec(service, spec) then
        return W.notice("Enter a whole number from 1 to 999.")
    end
    if W.ride then return W.notice("Finish your booking first.") end
    if listings[service] then return W.notice("This service is already listed.") end
    local origin, fare = GetRealZoneText(), W.price(price)
    local zone = meetingZone or origin
    if not valid(origin, 80) or origin == "" or not valid(zone, 80) or zone == "" then
        return W.notice("Zone unavailable.")
    end
    if not valid(spot, 48) then return W.notice("Use a short landmark without | or control characters.") end
    if not fare then return W.notice("Enter gold from 0 to 99999.99, e.g. 1.50.") end
    WyftDB.prices[service] = price
    local d = {zone=zone, origin=origin, spot=spot, fare=fare, token=token(), service=service, spec=spec}
    listings[service] = d
    W.notice("Listing " .. W.location(d) .. " for " .. W.money(fare) .. ".")
    advertise(d)
end

function W.stop(service)
    for id,d in pairs(listings) do
        if not service or service == id then
            send(nil,"X",d.token)
            listings[id] = nil
        end
    end
    if not next(listings) then W.adFailed = false end
    W.notice((service and "Listing closed." or "All listings closed.") .. " Existing requests stay in your queue.")
end

local function record(role, other, row)
    local history = WyftDB.history
    table.insert(history, 1, {role=role, name=other, place=W.location(row), fare=row.fare, at=time(), service=row.service})
    history[101] = nil
    if role == "Provider" then
        WyftDB.completed = WyftDB.completed + 1
        WyftDB.total = WyftDB.total + row.fare
    end
end

local function liveOffer(row)
    local current = offers[key(row.name).."|"..row.service]
    if current and current.expires > GetTime() and current.token == row.token
        and current.service == row.service and current.spec == row.spec and current.fare == row.fare
        and current.zone == row.zone and current.spot == row.spot then return current end
end

function W.bookingBlock(row)
    if row and W.avoided(row.name) then return "Remove Avoid before contacting this provider." end
    if row and row.service=="craft" then return end
    if W.ride then return "Finish or cancel your current booking first." end
    if #queue>0 then return "Finish serving your queued customers before booking." end
    if row and row.service~="summon" and next(listings) then
        return "Close your listings on Offer or use /wyft stop to book this service."
    end
end

function W.book(row)
    local reason=W.bookingBlock(row)
    if reason then return W.notice(reason) end
    local current = liveOffer(row)
    if not current or current.waiting >= W.capacity or current ~= row or row.service == "craft" then
        return W.notice("That offer has changed. Please choose again.")
    end
    local id = token()
    local sent = send(row.name, "R", id, row.token)
    if not sent then return W.notice("Request failed to send.") end
    W.ride = {id=id, row=row, status="Request sent", expires=GetTime()+15}
    W.notice("Requested " .. W.location(row) .. " from " .. row.name .. " for " .. W.money(row.fare) .. ".")
end

function W.cancel()
    local ride = W.ride
    if not ride then return end
    send(ride.row.name, "C", ride.id)
    W.ride = nil
    W.notice("Request cancelled.")
end

local function reply(i)
    local q = queue[i]
    if not q.manual then send(q.name, q.accepted and "I" or "Q", q.id, i) end
end

local function remove(i, reason)
    local q = table.remove(queue, i)
    if reason and not q.manual then send(q.name, reason, q.id) end
    for j = i, #queue do reply(j) end
    W.dirty = true
end

function W.resolve(q, done)
    for i, entry in ipairs(queue) do
        if entry == q then
            if done then record("Provider", q.name, q.row) end
            remove(i, done and "F" or "D")
            W.notice(q.name .. (done and " marked complete." or " removed from queue."))
            return
        end
    end
end

function W.invite(q)
    if queue[1] ~= q then return W.notice("Serve the first customer in line.") end
    if not W.services[q.row.service].group then
        q.accepted = true
        reply(1)
        return W.notice("Ready for " .. q.name .. ". Complete the trade in game.")
    end
    if InCombatLockdown() then return W.notice("Try again outside combat.") end
    local invite = C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit
    if not invite or not pcall(invite, q.name) then return W.notice("Invite manually: /invite " .. q.name) end
    q.accepted = true
    reply(1)
    W.notice("Invite requested for " .. q.name .. ". Check your party before casting.")
end

local alerts = {
    {name="Map ping", kit=3175}, {name="Whisper", kit=3081},
    {name="Ready check", kit=8960}, {name="Quest log", kit=875},
    {name="Muted"},
}

function W.customerAlert(cycle, play)
    local prefs = WyftDB.display
    local index = prefs.alert or 1
    if not alerts[index] then index = 1 end
    if cycle then
        index = index % #alerts + 1
        prefs.alert = index
    end
    local alert = alerts[index]
    if play and alert.kit and PlaySound then pcall(PlaySound, alert.kit, "SFX") end
    return alert.name, alert.kit ~= nil
end

local function enqueue(name, id, manual, row)
    if W.avoided(name) then return false end
    if not row or (row.service == "craft" and not manual) or #queue >= W.capacity or key(name) == me then return false end
    for _, q in ipairs(queue) do if key(q.name) == key(name) then return false end end
    queue[#queue+1] = {name=name, id=id, row=row, manual=manual, expires=GetTime()+75}
    reply(#queue)
    W.notice(name .. " joined your queue (#" .. #queue .. ") for " .. W.services[row.service].name .. ".")
    if not manual then W.customerAlert(false, true) end
    return true
end

function W.add(name,service)
    local row = listings[service]
    if not row then
        for _,d in pairs(listings) do
            if row then return W.notice("Select a listed service on Offer before adding a customer.") end
            row = d
        end
    end
    if not valid(name, 64) or not sameRealm(name) or not name:match("^[%a\128-\255][%a\128-\255%-%s]*$") or not enqueue(name, token(), true,row) then
        W.notice("Use /wyft add Name while listed, with room for a new customer.")
    end
end

local function identifier(s)
    return s and #s <= 24 and s:match("^%d+%-%d+$")
end

local tradeRequest
function W.liveCraft(row,code)
    return liveOffer(row)==row and row.service=="craft" and row.spec:find(code,1,true) and not W.avoided(row.name)
end

function W.requestBook(row,code)
    if not W.liveCraft(row,code) then return end
    if WyftDB.display.viewer=="native" then
        return W.notice("Native link failed. Try View: Automatic in Options or whisper "..row.name..".")
    end
    local id=token()
    if not send(row.name,"K",id,row.token,code) then return W.notice("Could not reach "..row.name..".") end
    tradeRequest={id=id,row=row,code=code,expires=GetTime()+6,book=true}
    W.notice("Requesting "..row.name.."'s learned recipes...")
end

function W.requestTradeLink(row,code)
    local id = token()
    if not liveOffer(row) or not send(row.name,"V",id,row.token,code) then
        return W.notice("Could not reach the crafter. Ask them to whisper their profession link.")
    end
    tradeRequest = {id=id,row=row,code=code,expires=GetTime()+6}
    W.notice("Requesting " .. row.name .. "'s " .. W.professions[code] .. " link...")
end

function W.cancelTradeLink()
    tradeRequest = nil
    W.cancelView()
end

local classes = {WARRIOR=true, PALADIN=true, HUNTER=true, ROGUE=true, PRIEST=true,
                 SHAMAN=true, MAGE=true, WARLOCK=true, DRUID=true}

local races = {Human="human",Dwarf="dwarf",Gnome="gnome",NightElf="nightelf",
               Orc="orc",Troll="troll",Tauren="tauren",Scourge="undead"}
local function readProfile(row,class,level,guid,ranks,race,sex,owner)
    if not classes[class] or not level or not level:match("^[1-9]%d?%d?$")
        or not valid(guid,40) or (guid ~= "-" and not guid:match("^Player%-%d+%-%x+$"))
        or not valid(ranks,90) or ranks == "" then return end
    if type(owner)=="string" and owner:match("^Player%-") and owner~=guid then return end
    local body = sex=="2" and "male" or sex=="3" and "female"
    local face = races[race] and body and ("raceicon-" .. races[race] .. "-" .. body)
    local old = row.profile
    if old and old.class==class and old.level==level and old.guid==guid and old.ranks==ranks and old.face==face then return end
    local skills = {}
    if ranks ~= "-" then
        if row.service ~= "craft" then return end
        for entry in (ranks .. ","):gmatch("([^,]*),") do
            -- WYFT1 still carries the cap for compatibility. Only display current skill.
            local code,rank = entry:match("^(%a)(%d%d?%d?)/[1-9]%d?%d?$")
            if not code or not row.spec:find(code,1,true) or skills[code] then return end
            skills[code] = rank
        end
    end
    row.profile = {class=class,level=level,guid=guid,ranks=ranks,skills=skills,face=face}
    W.profileDirty = true
end

local declineCooldown, lookupCooldown = {}, {}
local function receive(p, text, route, sender, _, language, localID, _, _, _, _, senderGUID)
    if not prefix or p ~= prefix or not valid(sender, 100) or sender == "" or not sameRealm(sender) or key(sender) == me
       or type(text) ~= "string" or #text > 250 then return end
    local from, now = key(sender), GetTime()
    if text:sub(1,1)=="J" then
        if route=="WHISPER" or (route=="CHANNEL" and W.channelID and
            (type(localID)~="number" or localID<=0 or localID==W.channelID)) then
            W.orders.receive(sender,route,strsplit("|",text))
        end
        return
    end
    local kind, id, a, b, c, zone, spot, service, spec, extra = strsplit("|", text)
    if route == "CHANNEL" then
        if not W.channelID or (type(localID) == "number" and localID > 0 and localID ~= W.channelID) then return end
        local old,k
        if kind=="Z" then
            if b or not valid(a,24) or not byToken(from,id) then return end
            local suffix=a:match("^%d+%.%d+%.%d+(.*)$")
            if suffix~="" and suffix~="-alpha" and suffix~="-beta" then return end
            for _,category in ipairs(W.categories) do
                local offer=offers[from.."|"..category]
                if offer then offer.version=a end
            end
            return
        end
        if kind == "M" or kind == "P" or kind == "X" then old,k = byToken(from,id) end
        if kind == "M" then
            if old and old.token == id and not spec then readProfile(old,a,b,c,zone,spot,service,senderGUID) end
            return
        end
        if kind == "P" then
            if not old or old.service ~= "craft" or old.token ~= id or zone or not a then return end
            local owner = type(senderGUID) == "string" and senderGUID:match("^Player%-%d+%-%x+$")
            for _,payload in ipairs({a,b,c}) do
                local code = W.tradeCode(payload,owner)
                if code and old.spec:find(code,1,true) then
                    old.links = old.links or {}
                    if old.links[code] ~= payload then old.links[code],W.dirty = payload,true end
                end
            end
            return
        end
        if kind == "X" and old and old.token == id then
            offers[k], W.dirty = nil, true
            return
        end
        if kind == "A" and not service then
            service, spec = "summon", ""
        elseif kind ~= "S" or service == "summon" then
            return
        end
        if id == faction and identifier(a) and not extra and W.validSpec(service, spec)
           and b and b:match("^%d+$") and #b <= 7 and c and c:match("^[0-8]$")
           and valid(zone, 80) and zone ~= "" and valid(spot, 48) then
            k = from.."|"..service
            old = offers[k]
            if old and old.token == a and old.fare == tonumber(b) and old.zone == zone
               and old.spot == spot and old.waiting == tonumber(c) and old.service == service and old.spec == spec then
                old.expires = now + 65
                return
            end
            offers[k] = {name=sender, token=a, fare=tonumber(b), waiting=tonumber(c),
                            zone=zone, spot=spot, expires=now+65, service=service, spec=spec,
                             version=old and old.token==a and old.version or nil,
                             links=old and old.token == a and old.spec == spec and old.links or nil,
                            profile=old and old.token == a and old.spec == spec and old.profile or nil}
            W.dirty = true
        end
        return
    end
    if route ~= "WHISPER" or not identifier(id) then return end
    if kind == "V" or kind=="K" then
        local d = listings.craft
        if d and d.service == "craft" and d.token == a and W.professions[b] and d.spec:find(b,1,true)
            and not c and not W.avoided(sender) and (lookupCooldown[from] or 0) <= now + 1 then
            lookupCooldown[from] = math.max(now,lookupCooldown[from] or 0) + 0.5
            if kind=="K" then
                send(sender,"L",id,W.bookPacket(b))
                return
            end
            W.captureLink()
            send(sender,"T",id,W.tradePackets(b)[1] or "-")
        end
        return
    elseif kind == "T" or kind=="L" then
        local req = tradeRequest
        if not req or req.id ~= id or key(req.row.name) ~= from or req.expires <= now or b then return end
        local row = liveOffer(req.row)
        if not row or not W.liveCraft(row,req.code) then return end
        if req.book then
            if kind~="L" then return end
            tradeRequest=nil
            local known=W.readBook(req.code,a)
            if not known then return W.notice("Update Wyft and ask "..sender.." to reopen "..W.professions[req.code]..".") end
            W.notice("Showing "..sender.."'s last shared recipes.")
            return W.viewer:open(row,req.code,known)
        end
        if kind~="T" then return end
        if a == "-" then
            tradeRequest = nil
            return W.requestBook(row,req.code)
        end
        local owner = type(senderGUID) == "string" and senderGUID:match("^Player%-%d+%-%x+$")
        if W.tradeCode(a,owner) ~= req.code then return end
        tradeRequest = nil
        row.links = row.links or {}
        row.links[req.code] = a
        W.showProfession(row,req.code)
        return
    end
    if kind == "R" or kind == "C" or kind == "H" then
        for i, q in ipairs(queue) do
            if not q.manual and key(q.name) == from and q.id == id then
                if kind == "C" then remove(i); W.notice(sender .. " cancelled.")
                elseif now >= q.expires - 70 then q.expires = now + 75; reply(i) end
                return
            end
        end
        if kind == "R" and identifier(a) then
            if not b and enqueue(sender,id,false,byToken(nil,a)) then return end
            if not declineCooldown[from] then
                declineCooldown[from] = now + 2
                send(sender, "D", id)
            end
        end
        return
    end
    local ride = W.ride
    if not ride or key(ride.row.name) ~= from or ride.id ~= id then return end
    if (kind == "Q" or kind == "I") and a and a:match("^[1-8]$") then
        local ready = W.services[ride.row.service].group and "Invite requested" or "Ready to trade"
        local status = kind == "I" and ready or "Queue #" .. a
        if ride.status ~= status then W.notice(sender .. ": " .. status) end
        ride.status, ride.expires = status, now + 75
    elseif kind == "F" or kind == "D" then
        if kind == "F" then record("Customer", sender, ride.row) end
        W.ride = nil
        W.notice(kind == "F" and "Provider marked your booking complete." or "Request declined or listing changed.")
    end
end

-- The prefix is the mandatory scope on every packet, including whispers.
-- Register only our own scope and never negotiate down to WYFT1.
local function connectScope()
    local ok,p,c,side=pcall(scope)
    if not ok or not p or C_ChatInfo.RegisterAddonMessagePrefix(p)==false or
        (C_ChatInfo.IsAddonMessagePrefixRegistered and not C_ChatInfo.IsAddonMessagePrefixRegistered(p)) then
        W.scopeMissing=true
        return
    end
    prefix,channel,faction=p,c,side
    W.scopeMissing=nil
    W.initOrders(send,key,token,identifier,valid,faction)
    W.dirty=true
end

local function tick()
    local now = GetTime()
    if tradeRequest and tradeRequest.expires <= now then
        local req=tradeRequest
        tradeRequest = nil
        if req.book then W.notice("No recipes received. Ask the crafter to update Wyft and reopen their profession.")
        else W.requestBook(req.row,req.code) end
    end
    if active and not prefix and now>=nextJoin then
        connectScope()
        if not prefix then nextJoin=now+5 end
    end
    if active and prefix then
        local id = GetChannelName(channel)
        if not W.channelID and id and id > 0 then
            for _,d in pairs(listings) do d.nextAd = 0 end
        end
        W.channelID = id and id > 0 and id or nil
        if not W.channelID and now >= nextJoin then
            nextJoin = now + 30
            local join = JoinTemporaryChannel or JoinChannelByName
            if join then pcall(join, channel) end
        end
    end
    for k, untilTime in pairs(declineCooldown) do
        if now >= untilTime then declineCooldown[k] = nil end
    end
    for k, untilTime in pairs(lookupCooldown) do
        if now >= untilTime then lookupCooldown[k] = nil end
    end
    if next(listings) then
        local zone = GetRealZoneText()
        local failed = false
        for service,d in pairs(listings) do
            if zone and zone ~= "" and zone ~= d.origin then W.stop(service)
            else
                if now >= (d.nextAd or 0) then advertise(d) end
                failed = failed or d.failed
            end
        end
        W.adFailed = failed
    end
    for k, d in pairs(offers) do
        if now >= d.expires then offers[k], W.dirty = nil, true end
    end
    for i = #queue, 1, -1 do
        local q = queue[i]
        if not q.manual and now >= q.expires then remove(i, "D"); W.notice(q.name .. " timed out.") end
    end
    local ride = W.ride
    if ride and now >= ride.expires then
        W.cancel()
        W.notice("Booking timed out. Check with the provider before rebooking.")
    elseif ride and now >= nextPing and ride.status ~= "Request sent" then
        nextPing = now + 20
        send(ride.row.name, "H", ride.id)
    end
    if prefix then W.orders.tick(now) end
    W.refresh()
end

function W.connect()
    active = true
    tick()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("TRADE_SKILL_SHOW")
frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
frame:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
local capturePending
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        WyftDB = WyftDB or {history={}, completed=0, total=0}
        realm = (GetNormalizedRealmName() or GetRealmName() or ""):gsub("%s","")
        me, faction = key(UnitName("player")), UnitFactionGroup("player")
        W.class = select(2, UnitClass("player"))
        WyftDB.prices = WyftDB.prices or {}
        WyftDB.providers = WyftDB.providers or {}
        WyftDB.books = WyftDB.books or {}
        WyftDB.orderHistory = WyftDB.orderHistory or {}
        connectScope()
        if W.canOffer("summon") and WyftDB.price and not WyftDB.prices.summon then
            WyftDB.prices.summon = WyftDB.price
        end
        W.init()
        C_Timer.NewTicker(1, tick)
    elseif event == "CHAT_MSG_ADDON" then
        if active then receive(...) end
    else
        W.captureLink()
        -- The first event can fire before the profession's Link button is ready.
        if not capturePending and C_Timer.After then
            capturePending = true
            C_Timer.After(0.5,function() capturePending=nil; W.captureRecipes() end)
        end
    end
end)
