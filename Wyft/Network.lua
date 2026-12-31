local _, W = ...
local prefix, channel = "WYFT1", "WyftSummons"
local offers, queue = {}, {}
W.offers, W.queue, W.capacity = offers, queue, 8
local nextJoin, nextAd, nextPing, serial = 0, 0, 0, 0
local active, me, realm, faction
local function key(name)
    if not name:find("-", 1, true) then name = name .. "-" .. realm end
    return name:lower()
end

local function token()
    serial = serial + 1
    return time() .. "-" .. serial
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
    if link and W.driver then send(nil,"P",W.driver.token,link) end
end

local function advertise()
    local d = W.driver
    if not d or not W.channelID then return end
    -- Old clients understand A as a summon. Never expose other services as A.
    local ok
    if d.service == "summon" then
        ok = send(nil, "A", faction, d.token, d.fare, #queue, d.zone, d.spot)
    else
        ok = send(nil, "S", faction, d.token, d.fare, #queue, d.zone, d.spot, d.service, d.spec)
        if ok and d.service == "craft" then
            -- Separate packets keep 0.5.0 clients compatible with the listing.
            local links = W.tradePackets(d.spec)
            for i=1,#links,3 do
                send(nil,"P",d.token,unpack(links,i,math.min(i+2,#links)))
            end
        end
    end
    -- Optional presentation data: older clients can still read the original ad.
    if ok then
        local success,ranks = pcall(W.skillSummary,d)
        local _,race = UnitRace("player")
        send(nil,"M",d.token,W.class,UnitLevel("player"),UnitGUID("player") or "-",success and ranks or "-",
            race or "-",UnitSex("player") or 0)
    end
    nextAd = GetTime() + (ok and 20 or 8)
    if W.adFailed ~= (not ok) then
        W.adFailed = not ok
        if not ok then W.notice("Listing send failed. Retrying.") end
    end
end

function W.start(spot, price, service, spec, meetingZone)
    if not service then return W.notice("Choose a service before posting.") end
    if not W.canOffer(service) or (service ~= "craft" and W.services[service].class ~= select(2, UnitClass("player"))) then
        return W.notice("Your class cannot offer this service.")
    end
    spec = spec or ""
    if service == "craft" then
        W.captureLink()
        spec = W.publishedBooks()
        if spec == "" then return W.notice("Add recipes and list a profession first.") end
    end
    if service == "portal" and not W.canPortal(spec) then
        return W.notice("Choose a portal your Mage has learned.")
    end
    if not W.validSpec(service, spec) then
        return W.notice("Enter a whole number from 1 to 999.")
    end
    if W.ride or W.driver or #queue > 0 then return W.notice("Finish current bookings first.") end
    local origin, fare = GetRealZoneText(), W.price(price)
    local zone = meetingZone or origin
    if not valid(origin, 80) or origin == "" or not valid(zone, 80) or zone == "" then
        return W.notice("Zone unavailable.")
    end
    if not valid(spot, 48) then return W.notice("Use a short landmark without | or control characters.") end
    if not fare then return W.notice("Enter gold from 0 to 99999.99, e.g. 1.50.") end
    WyftDB.prices[service] = price
    W.driver = {zone=zone, origin=origin, spot=spot, fare=fare, token=token(), service=service, spec=spec}
    W.notice("Listing " .. W.location(W.driver) .. " for " .. W.money(fare) .. ".")
    advertise()
end

function W.stop()
    if W.driver then send(nil, "X", W.driver.token) end
    W.driver, W.adFailed = nil, false
    W.notice("Listing closed. Existing requests stay in your queue.")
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
    local current = offers[key(row.name)]
    if current and current.expires > GetTime() and current.token == row.token
        and current.service == row.service and current.spec == row.spec and current.fare == row.fare
        and current.zone == row.zone and current.spot == row.spot then return current end
end

function W.book(row, profession, recipe)
    if W.ride or W.driver or #queue > 0 then return W.notice("Finish current bookings first.") end
    local current = liveOffer(row)
    if not current or current.waiting >= W.capacity or (row.service ~= "craft" and current ~= row) then
        return W.notice("That offer has changed. Please choose again.")
    end
    local id = token()
    local sent
    if row.service == "craft" then
        row = W.craftOrder(current, profession, recipe)
        if not row then return W.notice("Choose a recipe first.") end
        sent = send(row.name, "R", id, row.token, profession, recipe)
    else
        sent = send(row.name, "R", id, row.token)
    end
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

local function enqueue(name, id, manual, profession, recipe)
    if not W.driver or #queue >= W.capacity or key(name) == me then return false end
    for _, q in ipairs(queue) do if key(q.name) == key(name) then return false end end
    local row = W.driver
    if row.service == "craft" then
        local book = WyftDB.books[profession]
        if not book or not book.listed or not book.recipes[recipe] then return false end
        row = W.craftOrder(row,profession,recipe)
        if not row then return false end
    elseif profession or recipe then return false end
    queue[#queue+1] = {name=name, id=id, row=row, manual=manual, expires=GetTime()+75}
    reply(#queue)
    W.notice(name .. " joined your queue (#" .. #queue .. ")." .. (recipe and " " .. recipe or ""))
    if not manual then W.customerAlert(false, true) end
    return true
end

function W.add(name)
    if W.driver and W.driver.service == "craft" then return W.notice("Customers must select a recipe for craft orders.") end
    if not valid(name, 64) or not name:match("^[%a\128-\255][%a\128-\255%-]*$") or not enqueue(name, token(), true) then
        W.notice("Use /wyft add Name while listed, with room for a new customer.")
    end
end

local function identifier(s)
    return s and #s <= 24 and s:match("^%d+%-%d+$")
end

function W.askRecipes(row, code, page, query)
    local request = {row=row, code=code, page=page, query=query, id=token(), expires=GetTime()+10}
    W.catalog = request
    if not liveOffer(row) then request.error = "Listing expired. Go back and choose another crafter."
    elseif not valid(query,70) then request.error = "Use a short search without | or control characters."
    elseif not send(row.name,"L",request.id,row.token,code,page,query) then
        request.error = "Could not reach the crafter. Try Search again."
    end
    W.dirty = true
end

local tradeRequest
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
            local code,rank,cap = entry:match("^(%a)(%d%d?%d?)/([1-9]%d?%d?)$")
            if not code or not row.spec:find(code,1,true) or skills[code] then return end
            skills[code] = rank .. "/" .. cap
        end
    end
    row.profile = {class=class,level=level,guid=guid,ranks=ranks,skills=skills,face=face}
    W.profileDirty = true
end

local declineCooldown, lookupCooldown = {}, {}
local function receive(p, text, route, sender, _, language, localID, _, _, _, _, senderGUID)
    if p ~= prefix or not valid(sender, 100) or sender == "" or key(sender) == me
       or type(text) ~= "string" or #text > 250 then return end
    local from, now = key(sender), GetTime()
    local kind, id, a, b, c, zone, spot, service, spec, extra = strsplit("|", text)
    if route == "CHANNEL" then
        if not W.channelID or (type(localID) == "number" and localID > 0 and localID ~= W.channelID) then return end
        local old = offers[from]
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
            offers[from], W.dirty = nil, true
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
            if old and old.token == a and old.fare == tonumber(b) and old.zone == zone
               and old.spot == spot and old.waiting == tonumber(c) and old.service == service and old.spec == spec then
                old.expires = now + 65
                return
            end
            offers[from] = {name=sender, token=a, fare=tonumber(b), waiting=tonumber(c),
                            zone=zone, spot=spot, expires=now+65, service=service, spec=spec,
                            links=old and old.token == a and old.spec == spec and old.links or nil,
                            profile=old and old.token == a and old.spec == spec and old.profile or nil}
            W.dirty = true
        end
        return
    end
    if route ~= "WHISPER" or not identifier(id) then return end
    if kind == "V" then
        local d = W.driver
        if d and d.service == "craft" and d.token == a and W.professions[b] and d.spec:find(b,1,true)
            and not c and (lookupCooldown[from] or 0) <= now + 1 then
            lookupCooldown[from] = math.max(now,lookupCooldown[from] or 0) + 0.5
            W.captureLink()
            send(sender,"T",id,W.tradePackets(b)[1] or "-")
        end
        return
    elseif kind == "T" then
        local req = tradeRequest
        if not req or req.id ~= id or key(req.row.name) ~= from or req.expires <= now or b then return end
        local row = liveOffer(req.row)
        if not row then return end
        if a == "-" then
            tradeRequest = nil
            return W.notice(sender .. " has no shared profession link. Ask them to open the profession or whisper its link.")
        end
        local owner = type(senderGUID) == "string" and senderGUID:match("^Player%-%d+%-%x+$")
        if W.tradeCode(a,owner) ~= req.code then return end
        tradeRequest = nil
        row.links = row.links or {}
        row.links[req.code] = a
        W.showProfession(row,req.code)
        return
    elseif kind == "L" then
        local d = W.driver
        if d and d.service == "craft" and a == d.token and W.professions[b] and d.spec:find(b,1,true)
            and c and #c <= 4 and c:match("^[1-9]%d*$") and valid(zone,70) and not spot
            and (lookupCooldown[from] or 0) <= now + 1 then
            -- Allow a short burst of page changes, then four queries per second.
            lookupCooldown[from] = math.max(now,lookupCooldown[from] or 0) + 0.25
            local names,pages = W.recipePage(b,zone,tonumber(c))
            send(sender,"B",id,pages,unpack(names))
        end
        return
    elseif kind == "B" then
        local request = W.catalog
        if request and request.id == id and key(request.row.name) == from and not request.names
            and not request.error and now < request.expires and liveOffer(request.row)
            and a and #a <= 4 and a:match("^[1-9]%d*$") and not spot then
            local names = {b,c,zone}
            for _,name in ipairs(names) do if not W.recipeName(name) then return end end
            request.names,request.pages,W.dirty = names,tonumber(a),true
            request.page = math.min(request.page,request.pages)
        end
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
            if W.driver and a == W.driver.token and not zone and enqueue(sender, id, false, b, c) then return end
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

local function tick()
    local now = GetTime()
    if tradeRequest and tradeRequest.expires <= now then
        tradeRequest = nil
        W.notice("No profession link received. Ask the crafter to whisper their link or update Wyft.")
    end
    if active then
        local id = GetChannelName(channel)
        if not W.channelID and id and id > 0 then nextAd = 0 end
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
    local request = W.catalog
    if request and not request.names and not request.error and now >= request.expires then
        request.error,W.dirty = "No reply. Try Search again or choose another crafter.",true
    end
    if W.driver then
        local zone = GetRealZoneText()
        if zone and zone ~= "" and zone ~= W.driver.origin then W.stop()
        elseif now >= nextAd then advertise() end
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
        realm = GetNormalizedRealmName() or GetRealmName():gsub("%s", "")
        me, faction = key(UnitName("player")), UnitFactionGroup("player")
        W.class = select(2, UnitClass("player"))
        WyftDB.prices = WyftDB.prices or {}
        WyftDB.books = WyftDB.books or {}
        if W.canOffer("summon") and WyftDB.price and not WyftDB.prices.summon then
            WyftDB.prices.summon = WyftDB.price
        end
        C_ChatInfo.RegisterAddonMessagePrefix(prefix)
        W.init()
        C_Timer.NewTicker(1, tick)
    elseif event == "CHAT_MSG_ADDON" then
        if active then receive(...) end
    else
        W.captureLink()
        -- The first event can fire before the profession's Link button is ready.
        if not capturePending and C_Timer.After then
            capturePending = true
            C_Timer.After(0.5,function() capturePending=nil; W.captureLink() end)
        end
    end
end)
