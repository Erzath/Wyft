-- Run from the project directory under Lua 5.1: lua tests/wyft.lua
local now, clients, packets = 0, {}, {}
local function split(delimiter, text)
    local pos = text:find(delimiter, 1, true)
    if not pos then return text end
    return text:sub(1, pos-1), split(delimiter, text:sub(pos+1))
end

local function noop() end
local widget = {}
function widget:EnableMouseWheel(enabled) self.wheel=enabled end
local function frame(_, name, parent)
    local obj = setmetatable({scripts={}, visible=true, parent=parent}, {__index=widget})
    if name then obj.name = name end
    return obj
end
for method in ("SetPoint SetSize SetColorTexture SetAllPoints SetWidth SetJustifyH SetWordWrap SetAutoFocus SetMaxLetters ClearFocus SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag StartMoving StopMovingOrSizing RegisterEvent"):gmatch("%S+") do
    widget[method] = noop
end
function widget:CreateTexture() return frame() end
function widget:CreateFontString() return frame(nil,nil,self) end
function widget:SetScript(name, fn) self.scripts[name] = fn end
function widget:SetText(text) self.text = text end
function widget:GetText() return self.text end
function widget:Show() self.visible = true end
function widget:Hide() self.visible = false end
function widget:SetShown(v) self.visible = v end
function widget:IsShown() return self.visible and (not self.parent or self.parent:IsShown()) end
function widget:SetEnabled(v) self.disabled = not v end
function widget:SetFrameStrata(v) self.strata=v end
function widget:IsEnabled() return not self.disabled end
function widget:IsMouseOver() return false end
function widget:GetFont() return self.font or "Game.ttf", self.fontSize or 12, "" end
function widget:GetUnboundedStringWidth()
    local plain = self.text:gsub("|cff%x%x%x%x%x%x",""):gsub("|r","")
    return #plain * self.fontSize * 0.65
end
function widget:SetFont(path,size,flags)
    self.font,self.fontSize,self.flags = path,size,flags
    return true
end
function widget:GetTextColor() return 1,1,1 end
function widget:GetRegions() end
function widget:GetFontString() self.label=self.label or frame(); return self.label end
widget.SetTextColor, widget.HookScript = noop, noop
widget.SetFrameLevel, widget.RegisterForClicks, widget.ClearAllPoints = noop, noop, noop
widget.SetHighlightTexture, widget.SetTexCoord = noop, noop
local missingArt = false
function widget:SetTexture(path)
    if missingArt and type(path)=="string" and path:find("Background.tga",1,true) then return false end
    self.texture = path
    return true
end
function widget:GetTexture() return self.texture end
widget.SetBackdrop, widget.SetShadowOffset = noop, noop
widget.SetClampRectInsets, widget.SetFontString = noop, noop
function widget:GetFrameLevel() return 1 end
function widget:SetScale(v) self.scale = v end
function widget:SetAtlas(v) self.atlas=v end
function widget:GetScale() return self.scale end
function widget:GetRight() return self.right or 1200 end
function widget:GetLeft() return self:GetRight()-690 end
function widget:SetPoint(...) self.anchor={...} end
function widget:GetCenter() return 980,530 end
function widget:StartMoving() self.dragging = true end
function widget:StopMovingOrSizing() self.dragging = false end

local function client(name, class, saved, fonts, profile, faction, rules)
    rules=rules or {}
    local w, objects = {sounds={},timers={}}, {}
    local env
    env = setmetatable({
        time=function() return 1800000000 + now end, GetTime=function() return now end,
        GetNormalizedRealmName=function() return rules.realm or "Realm" end, UnitName=function() return name end,
        GetRealmID=function() return rules.realmID or 42 end,
        Enum={GameRule={RPRuleset="rp",PvPRuleset="pvp",HardcoreRuleset="hc"},SendAddonMessageResult={Success=0}},
        C_GameRules={IsGameRuleActive=function(flag)
            if rules.failed then error("unavailable") end
            if rules.missing~=flag then return rules[flag]==true end
        end},
        UnitClass=function() return class,class end, UnitFactionGroup=function() return faction or "Alliance" end,
        UnitLevel=function() return 57 end,
        C_Item={GetItemCount=function(id,bank) assert(not bank);return id==4357 and 5 or 0 end,
            GetItemIconByID=function(id) if id==280311 then return w.gogglesIcon end end},
        C_Spell={GetSpellTexture=function(id) if id==w.testEnchant then return 136244 end end},
        UnitRace=function() return "Human","Human" end, UnitSex=function() return 3 end,
        GetProfessions=function() return 1,2 end,
        GetProfessionInfo=function(slot)
            return "Trade",nil,slot==1 and 265 or 145,300,nil,nil,slot==1 and 164 or 171
        end,
        SetPortraitTexture=function(_,unit) w.portrait=unit; w.paints=(w.paints or 0)+1 end,
        C_Texture={GetAtlasInfo=function() return true end},
        C_SpellBook={IsSpellKnown=function(id) return id ~= w.unlearned end},
        GetRealZoneText=function() return w.zone or "Tanaris" end, strsplit=split,
        GetChannelName=function() return w.channel or 4 end, InCombatLockdown=function() return w.combat or false end,
        UnitInParty=function(target) return target==w.grouped end,
        JoinTemporaryChannel=function(channel) w.joined=channel end,
        C_PartyInfo={InviteUnit=function(target) w.invited=target;w.invites=(w.invites or 0)+1 end}, date=os.date,
        ChatFrameUtil={SendTell=function(target) w.tell=target end},
        IsShiftKeyDown=function() return w.shift end,
        UnitGUID=function(unit) if unit=="player" or unit==w.nearby then return w.guid or "Player-1234-ABCD1234" end end,
        SetItemRef=function(payload,text,mouse)
            w.opened={payload,text,mouse}
            w.attempts=(w.attempts or 0)+1
        end,
        C_TradeSkillUI={
            GetAllRecipeIDs=function() return w.ids end,
            CanTradeSkillListLink=function() return not w.notReady end,
            GetTradeSkillListLink=function() return w.tradeLink end,
            IsTradeSkillLinked=function() return w.linked,w.linkedName end,
            GetRecipeInfo=function(id)
                if w.recipeError then error("book unavailable") end
                if w.skills then return {recipeID=id,learned=w.skills[id]} end
                return {recipeID=id,learned=w.learned}
            end,
            GetBaseProfessionInfo=function() return {professionID=w.profID or 171} end,
        },
        C_Timer={NewTicker=function(_, fn) w.tick=fn end,
            After=function(_,fn) table.insert(w.timers,fn) end}, print=noop,
        SlashCmdList={}, tinsert=table.insert, UISpecialFrames={},
        WyftDB=saved, NaowhForever=profile,
        GameFontNormal=frame(), STANDARD_TEXT_FONT="Game.ttf",
        LibStub=fonts and {GetLibrary=function()
            return {
                List=function() local names={} for k in pairs(fonts) do names[#names+1]=k end return names end,
                Fetch=function(_,kind,key) return fonts[key] end,
            }
        end},
        PlaySound=function(kit,channel) assert(channel=="SFX"); table.insert(w.sounds,kit) end,
        UIParent={GetEffectiveScale=function() return 0.5 end,GetWidth=function() return 1920 end,GetHeight=function() return 1080 end,IsShown=function() return true end},
        Minimap={GetFrameLevel=function() return 3 end, IsShown=function() return true end,
            GetWidth=function() return 140 end, GetHeight=function() return 140 end,
            GetCenter=function() return 300,200 end, GetEffectiveScale=function() return 0.5 end},
        GameTooltip={Hide=noop,Show=noop,SetOwner=function(_,owner) w.tipOwner=owner end,SetText=function() w.tip={} end,
            AddLine=function(_,s) w.tip[s]=true end},
        GetCursorPosition=function() return w.px or 150,w.py or 140 end,
        CreateFrame=function(...)
            local o = frame(...)
            if select(1,...)=="EditBox" then w.edit=o end
            if o.name then
                assert(o.name=="WyftWindow" or o.name=="WyftProfessionViewer", "Unexpected named frame: "..o.name)
            end
            if select(1,...)=="Button" and o.parent==env.Minimap then w.button = o end
            if o.name == "WyftWindow" then w.window = o end
            if select(1,...)=="Button" and o.parent==w.window and not select(4,...) then w.grip = o end
            objects[#objects+1] = o
            return o
        end,
        C_ChatInfo={RegisterAddonMessagePrefix=function(p) assert(#p<=16); w.prefix=p;return 0 end,
          IsAddonMessagePrefixRegistered=function(p) return p==w.prefix end,
          SendAddonMessage=function(p, text, route, target)
            assert(p==w.prefix)
            assert(type(target)=="string" and (route~="CHANNEL" or tonumber(target)==(w.channel or 4)))
            assert(#text <= 250)
            packets[#packets+1] = {p,text,route,name,target}
            return 0
        end}
    }, {__index=_G})
    env._G=env
    env.C_AddOns={GetAddOnMetadata=function() return rules.version or w.tocVersion end}
    getmetatable(env).__newindex=function(t,k,v)
        assert(k=="WyftDB" or k=="WyftModules" or k=="SLASH_WYFT1", "Unexpected addon global: "..k)
        rawset(t,k,v)
    end
    local function loadAddon(name,private)
        for file in io.lines(name.."/"..name..".toc") do
            w.tocVersion=w.tocVersion or file:match("^## Version: (.+)$")
            if file:match("%.lua$") then setfenv(assert(loadfile(name.."/"..file)),env)(name,private) end
        end
    end
    loadAddon("Wyft",w)
    if not rules.noCraft then loadAddon("Wyft_Crafting",{}) end
    if not rules.noTrade then loadAddon("Wyft_TradeServices",{}) end
    w.event = objects[1].scripts.OnEvent
    w.event(nil,"PLAYER_LOGIN")
    w.open, w.db = env.SlashCmdList.WYFT, env.WyftDB
    function w.advance()
        local timers=w.timers
        w.timers={}
        for _,fn in ipairs(timers) do fn() end
    end
    function w.nativeUI()
        env.ChatFrameUtil={
            SendTell=function(target) w.nativeTell=target end,
            SendTellWithMessage=function(target,text) w.to,w.draft=target,text end,
            InsertLink=function(link) w.inserted=link;return true end,
        }
        env.C_Item.GetItemInfo=function(id) if id==2996 then return "Bolt","|Hitem:2996|h[Bolt]|h" end end
        env.C_Spell.GetSpellLink=function(id) return "|Hspell:"..id.."|h[Enchant]|h" end
    end
    function w.visibleListings()
        local found = {}
        for _,o in ipairs(objects) do
            if o.nameText and o:IsShown() then found[#found+1]=o end
        end
        table.sort(found,function(a,b) return a.slot<b.slot end)
        return found
    end
    function w.input(hint, value)
        for _,o in ipairs(objects) do
            if o.hint and o.hint.text == hint and o:IsShown() then
                o:SetText(value)
                if o.scripts.OnTextChanged then o.scripts.OnTextChanged(o) end
                return
            end
        end
        error("No input: " .. hint)
    end
    function w.click(text)
        for _,o in ipairs(objects) do
            if o.text == text and o:IsShown() and not o.disabled then
                o.scripts.OnClick(o)
                return
            end
        end
        error("No available button: " .. text)
    end
    clients[name] = w
    w.open("ride")
    return w
end

local function deliver()
    local count = 0
    while #packets > 0 do
        count = count + 1
        assert(count < 100, "message loop")
        local p = table.remove(packets,1)
        for name,w in pairs(clients) do
            if p[3]=="CHANNEL" or name==p[5] then
                w.event(nil,"CHAT_MSG_ADDON",p[1],p[2],p[3],p[4],nil,nil,4)
            end
        end
    end
    for _,w in pairs(clients) do w.refresh() end
end

-- Install with no optional TOCs, either one, and both (reverse load order).
do
    local saved={prices={summon="3"},completed=1,total=100,history={{name="Old",role="Customer",service="craft",place="Tailoring",fare=100,at=os.time()}},
        books={t={listed=true}},orderHistory={{spell=2963}},providers={}}
    local core=client("Core","WARLOCK",saved,nil,nil,nil,{noCraft=true,noTrade=true})
    local trades=client("Trade","MAGE",nil,nil,nil,nil,{noCraft=true})
    local crafts=client("Craft","MAGE",nil,nil,nil,nil,{noTrade=true})
    local full=client("Both","ROGUE")
    assert(#core.sections==3 and #trades.sections==5 and #crafts.sections==5 and #full.sections==7)
    assert(full.sections[4][1]=="supplies" and full.sections[7][1]=="orders")
    assert(not core.orders and not core.recipes and not core.viewer and not core.loadRecipes)
    assert(not pcall(core.click,"Work Orders") and not pcall(core.click,"Food & Water"))
    assert(not pcall(trades.click,"Crafting") and not pcall(crafts.click,"Lockpicking"))
    core.open("orders")
    assert(core.message:find("requires") and saved.books.t.listed and saved.orderHistory[1].spell==2963)
    core.open("history")
    core.click("Review")
    core.click("Close")
    core.open("offer")
    core.click("Summon")
    core.click("Post Summon")
    trades.start("","1","food","20")
    deliver()
    assert(#core.search("",1000)==0 and #crafts.search("",1000)==1 and #full.search("",1000)==2)
    core.event(nil,"CHAT_MSG_ADDON",core.prefix,"JO|Alliance|1-1|2963|1|100|1|600|Town|","CHANNEL","Other",nil,nil,4)
    core.tick()
    assert(not core.orders and not core.recipes)
    crafts.open("config")
    crafts.click("Orders: auto invite")
    assert(crafts.db.display.manualOrders)
    crafts.open("browse")
    crafts.click("Summons")
    crafts.click("Book")
    deliver()
    core.click("Invite")
    deliver()
    core.click("Done")
    deliver()
    assert(crafts.db.history[1].reviewable and saved.history[1].fare==300)
    core.open("buyer Craft")
    core.click("Avoid")
    core.click("Close")
    crafts.click("Book")
    deliver()
    assert(not crafts.ride and not next(core.queue))
    trades.open("offer")
    trades.click("Portal")
    trades.click("Choose city")
    trades.click("Stormwind")
    trades.click("Location...")
    trades.click("Anywhere")
    trades.click("Post Portal")
    deliver()
    local traveling=full.search("",1000,false,"portal",nil,nil,"Stormwind","Blackrock Mountain","Molten Core")[1]
    assert(traveling.zone=="Anywhere" and traveling.spot=="")
    assert(#full.search("",1000,false,"portal",nil,nil,"Ironforge","Tanaris")==0)
    trades.zone="Ironforge"
    trades.tick()
    deliver()
    assert(trades.activeOffers.portal and not trades.activeOffers.food and #full.search("",1000,false,"food")==0)
    full.book(traveling)
    deliver()
    assert(trades.queue[1].row.zone=="Anywhere")
    for _,name in ipairs({"Core","Trade","Craft","Both"}) do clients[name]=nil end
end

do
    -- Deliver across all simulated channels, even when the server would filter.
    local function player(name,flags,side)
        flags.realm,flags.realmID="",flags.realmID or 0
        local w=client(name,"WARLOCK",nil,nil,nil,side,flags)
        w.open("orders")
        return w
    end
    local host=player("Host",{rp=true,pvp=true})
    local peer=player("Peer",{rp=true,pvp=true})
    local missing={missing="rp"}
    local offline=player("Offline",missing)
    local others={player("Normal",{}),player("Pvp",{pvp=true}),player("Rp",{rp=true}),
        player("Hard",{rp=true,pvp=true,hc=true}),player("Other",{rp=true,pvp=true},"Horde"),
        player("Realm",{rp=true,pvp=true,realmID=22}),player("Unknown",{rp=true,pvp=true},"Neutral"),
        player("Failed",{failed=true}),offline}
    assert(not offline.prefix and not offline.channelID)
    offline.start("","0","summon")
    assert(not next(offline.activeOffers) and #packets==0)
    host.start("","0","summon")
    assert(host.orders.post({spell=16729,crafts=1,fee=100,place="Forge",note="",mode=1,minutes=15}))
    deliver()
    assert(#peer.search("",0)==1 and next(peer.orders.available))
    local function inject(p,name)
        host.event(nil,"CHAT_MSG_ADDON",p,"R|1-1|"..host.activeOffers.summon.token,"WHISPER",name)
        host.event(nil,"CHAT_MSG_ADDON",p,"JCC|"..host.orders.mine.id.."|1-2","WHISPER",name)
        host.event(nil,"CHAT_MSG_ADDON",p,"A|Alliance|1-2|0|0|Zone|","CHANNEL",name,nil,nil,4)
        host.event(nil,"CHAT_MSG_ADDON",p,"JO|Alliance|1-3|16729|1|0|1|50|Town|","CHANNEL",name,nil,nil,4)
    end
    for _,w in ipairs(others) do
        assert(not next(w.offers) and not next(w.orders.available))
        inject(w.prefix,"Peer")
    end
    inject("WYFT1","Peer")
    inject(host.prefix,"Peer-Foreign")
    assert(#host.queue==0 and host.orders.mine.state=="Open" and #packets==0)
    assert(not next(host.offers) and not next(host.orders.available))
    peer.book(peer.search("",0)[1])
    peer.orders.claim(select(2,next(peer.orders.available)))
    deliver()
    assert(#host.queue==1 and peer.ride and peer.orders.claimed.state=="Claimed")
    peer.event(nil,"CHAT_MSG_ADDON",others[2].prefix,"F|"..peer.ride.id,"WHISPER","Host")
    host.event(nil,"CHAT_MSG_ADDON",others[5].prefix,"JRC|"..host.orders.mine.id.."|"..host.orders.mine.nonce,"WHISPER","Peer")
    assert(peer.ride and host.orders.mine.state=="Claimed")
    missing.missing=nil
    now=now+6
    offline.tick()
    assert(offline.prefix==others[1].prefix and offline.channelID)
    for name in pairs(clients) do clients[name]=nil end
    now=0
end

do
    local c=client("Catalog","MAGE")
    assert(not c.recipes)
    c.click("Work Orders")
    local all=c.findRecipes("",{})
    assert(#all==2234)
    local texture=frame()
    for _,r in ipairs(all) do
        assert(c.professions[r.prof] and r.skill>0 and #r.mats%2==0)
        for i=1,#r.mats,2 do assert(c.reagents[r.mats[i]] and r.mats[i+1]>0) end
        local original=r.icon
        texture.texture=nil
        c.setRecipeIcon(texture,r)
        assert(texture.texture and texture.texture~=0)
        if original and original>0 and original~=134400 then assert(texture.texture==original) end
        if r.item==0 then c.testEnchant=r.id end
    end
    local goggles=c.recipes[1308184]
    c.setRecipeIcon(texture,goggles)
    assert(texture.texture==133071)
    c.gogglesIcon=133023
    c.setRecipeIcon(texture,goggles)
    assert(texture.texture==133023)
    c.setRecipeIcon(texture,c.recipes[c.testEnchant])
    assert(texture.texture==136244)
    c.setRecipeIcon(texture,{item=1,kind="Explosives",icon=0})
    assert(texture.texture==133714)
    local helm=c.findRecipes("Lionheart Helm",{prof="b",kind="Armor",slot="Head",material="Plate"})[1]
    assert(helm.id==16729 and helm.item==12640 and helm.skill==300)
    assert(#c.findRecipes("arcanite bar",{prof="b"})>0)
    c.click("All professions")
    c.click("Blacksmithing")
    c.input("Item or reagent","Lionheart Helm")
    c.click("Find crafters")
    assert(not pcall(c.click,"Crafting"))
    c.open("orders")
    c.click("Select")
    c.input("Crafts","0")
    c.click("Save draft")
    assert(not c.db.orderDraft)
    c.input("Crafts","2")
    c.input("Total tip (gold)","15.50")
    c.input("Meeting point","Ironforge")
    c.click("Save draft")
    assert(c.db.orderDraft.spell==16729 and c.db.orderDraft.fee==1550 and c.db.orderDraft.place=="Ironforge")
    c.click("Back to recipes")
    c.click("Resume draft")
    local mats=c.materials(c.recipes[3919],3)
    assert(c.recipes[3919].makes==2 and mats[1].need==3 and mats[1].owned==5)
    assert(#packets==0)
    clients.Catalog=nil
end
do
    local seller=client("Seller","WARLOCK",nil,nil,nil,nil,{version="0.19.0-beta"})
    local viewer=client("Viewer","MAGE")
    seller.start("","0","summon")
    deliver()
    local row=viewer.visibleListings()[1]
    assert(row.item.version=="0.19.0-beta" and viewer.version==viewer.tocVersion and row.book:IsEnabled())
    viewer.event(nil,"CHAT_MSG_ADDON",viewer.prefix,"Z|"..row.item.token.."|fake","CHANNEL","Seller",nil,nil,4)
    viewer.event(nil,"CHAT_MSG_ADDON",viewer.prefix,"Z|1-1|1.0.0","CHANNEL","Seller",nil,nil,4)
    row.scripts.OnEnter()
    assert(viewer.tip["Wyft v0.19.0-beta"])
    viewer.start("","0","food","10")
    viewer.profID,viewer.ids,viewer.learned=164,{2660},true
    viewer.tradeLink="|Htrade:Player-1234-ABCD1234:3100:164|h[Blacksmithing]|h"
    viewer.open("link")
    viewer.db.books.b.listed=true
    viewer.start("","2","craft")
    local craft=viewer.activeOffers.craft
    viewer.add("Customer","craft")
    deliver()
    row.scripts.OnEnter()
    assert(not row.book:IsEnabled() and viewer.tip[viewer.bookingBlock(row.item)])
    assert(row.bookHelp:IsShown())
    row.bookHelp.scripts.OnEnter()
    assert(viewer.tipOwner==row.book and viewer.tip[viewer.bookingBlock(row.item)])
    viewer.resolve(viewer.queue[1],true)
    deliver()
    assert(row.book:IsEnabled() and viewer.bookingBlock({name="Other",service="portal"}))
    assert(not row.bookHelp:IsShown())
    viewer.click("Book")
    deliver()
    assert(#seller.queue==1 and viewer.ride and not row.book:IsEnabled())
    assert(viewer.activeOffers.craft==craft and viewer.activeOffers.food)
    viewer.open("offer")
    viewer.click("Crafting")
    viewer.click("Food")
    viewer.click("Close listing")
    deliver()
    assert(viewer.ride and not viewer.activeOffers.food and viewer.activeOffers.craft==craft)
    seller.resolve(seller.queue[1],true)
    deliver()
    assert(not viewer.ride and viewer.activeOffers.craft==craft and #seller.search("",200,false,"craft")==1)
    viewer.zone="Ironforge"
    viewer.tick()
    deliver()
    assert(not viewer.activeOffers.craft and not next(seller.offers))
    clients.Seller,clients.Viewer=nil,nil
end
local driver = client("Warlock","WARLOCK")
do
    local buyer=client("Buyer","HUNTER")
    local one=client("One","MAGE")
    local two=client("Two","WARRIOR")
    local enemy=client("Enemy","WARRIOR",nil,nil,nil,"Horde")
    for _,w in ipairs({buyer,one,two,enemy}) do w.open("orders") end
    buyer.input("Item or reagent","Lionheart Helm")
    buyer.click("Select")
    buyer.input("Total tip (gold)","15")
    buyer.input("Order notes","Meet by forge")
    buyer.click("Post work order")
    deliver()
    assert(buyer.orders.mine.state=="Open" and not next(enemy.orders.available))
    local order=one.orders.available["buyer-realm"]
    assert(order.spell==16729 and order.fee==1500 and order.note=="Meet by forge")
    one.click("Available")
    one.click("All skills")
    one.click("My professions")
    assert(not pcall(one.click,"Details")) -- rank 265 is below 300
    one.learned=true
    one.linked=true
    assert(one.recipeKnown(order.spell)==nil)
    one.linked=false
    one.recipeError=true
    assert(one.recipeKnown(order.spell)==nil)
    one.recipeError=false
    one.learned=false
    one.orders.claim(order)
    assert(not one.orders.claimed and #packets==0)
    one.learned=true
    one.click("Within rank")
    one.click("Details")
    one.click("Claim order")
    two.orders.claim(two.orders.available["buyer-realm"])
    assert(not one.invited and not two.invited)
    deliver()
    assert(buyer.orders.mine.peer=="One" and one.orders.claimed.state=="Claimed" and not two.orders.claimed)
    assert(one.invited=="Buyer" and not two.invited and not buyer.invited)
    assert(#buyer.sounds==1 and #one.sounds==1)
    assert(not next(two.orders.available))
    local claim=one.orders.claimed
    one.event(nil,"CHAT_MSG_ADDON",one.prefix,"JAB|"..claim.id.."|"..claim.nonce,"WHISPER","Buyer")
    assert(one.invites==1)
    buyer.event(nil,"CHAT_MSG_ADDON",buyer.prefix,"JRC|"..claim.id.."|"..claim.nonce,"WHISPER","Two")
    assert(buyer.orders.mine.peer=="One")
    one.click("Release claim")
    deliver()
    assert(buyer.orders.mine.state=="Paused")
    buyer.click("Reopen order")
    deliver()
    assert(buyer.orders.mine.id~=order.id)
    two.grouped="Buyer"
    two.orders.claim(two.orders.available["buyer-realm"])
    deliver()
    assert(two.orders.claimed.state=="Claimed" and not two.invited)
    two.click("Claimed")
    two.click("Confirm completion")
    deliver()
    assert(buyer.orders.mine.otherDone)
    buyer.click("Confirm completion")
    deliver()
    assert(not buyer.orders.mine and not two.orders.claimed)
    assert(buyer.db.orderHistory[1].status=="Completed" and buyer.db.orderHistory[1].peer=="Two")
    assert(two.db.orderHistory[1].role=="Crafter" and one.db.orderHistory[1].status=="Released")
    assert(not buyer.db.orderHistory[1].note and not next(enemy.db.orderHistory))
    two.grouped=nil
    two.db.display.manualOrders=true
    buyer.orders.post(buyer.db.orderDraft)
    deliver()
    two.orders.claim(two.orders.available["buyer-realm"])
    deliver()
    assert(not two.invited and two.message:find("/invite Buyer"))
    buyer.orders.cancel()
    deliver()
    buyer.click("Order log")
    buyer.click("Place Order")
    buyer.click("Resume draft")
    buyer.click("Post work order")
    deliver()
    now=now+1801
    buyer.tick()
    deliver()
    assert(not buyer.orders.mine and not next(one.orders.available))
    assert(buyer.db.orderHistory[1].status=="Expired")
    buyer.orders.post(buyer.db.orderDraft)
    deliver()
    one.combat=true
    one.orders.claim(one.orders.available["buyer-realm"])
    deliver()
    assert(one.invites==1 and one.orders.claimed.state=="Claimed" and one.message:find("/invite Buyer"))
    one.combat=false
    now=now+76
    buyer.tick()
    one.tick()
    deliver()
    assert(buyer.orders.mine.state=="Paused" and not one.orders.claimed)
    assert(one.db.orderHistory[1].status=="Timed out")
    buyer.orders.cancel()
    deliver()
    for _,name in ipairs({"Buyer","One","Two","Enemy"}) do clients[name]=nil end
    now=0
end
local a,b = client("Rider","MAGE"),client("Second","PRIEST")
local icon = a.button
assert(icon:IsShown())
icon.scripts.OnClick(icon,"LeftButton")
assert(not a.window:IsShown())
icon.scripts.OnClick(icon,"RightButton")
assert(a.window:IsShown())
assert(not pcall(a.input,"Destination city",""), "must choose a service first")
icon.scripts.OnDragStart()
icon.scripts.OnUpdate()
icon.scripts.OnDragStop()
assert(not icon.scripts.OnUpdate and math.abs(a.db.minimapAngle - math.pi/2)<0.001)
a.open("minimap hide")
assert(not icon:IsShown())
a.open("minimap reset")
assert(icon:IsShown() and not a.db.minimapAngle)
a.open("browse")
assert(a.price("0")==0 and a.price("1.5")==150 and a.price("5.04")==504)
for _,bad in ipairs({"1.234","-1","1e5","100000","abc",""}) do assert(not a.price(bad)) end
a.start("Wrong class","0")
assert(not next(a.activeOffers))
-- Every possible shuffle of three exact ties: each gets first place twice.
local wins = {}
for i=1,3 do for j=1,2 do
    local rows = {}
    for _,name in ipairs({"Zed","Founder","Ace"}) do
        rows[#rows+1]={name=name,creator=name=="Founder",fare=100,waiting=1}
    end
    local winner = a.rank(rows,false,function(n) return n==3 and i or j end)[1].name
    wins[winner]=(wins[winner] or 0)+1
end end
assert(wins.Zed==2 and wins.Founder==2 and wins.Ace==2)
local rows = {{fare=500,waiting=0,creator=true},{fare=100,waiting=2},{fare=100,waiting=1}}
assert(a.rank(rows,false)[1].waiting==1)
assert(a.rank(rows,true)[1].fare==500)

driver.click("Offer")
driver.start("","1")
assert(not next(driver.activeOffers), "missing service must not become a summon")
driver.click("Summon")
driver.click("Location...")
driver.click("Eastern Kingdoms")
driver.click("Blackrock Mountain")
driver.click("Molten Core")
driver.click("Post Summon")
driver.tick()
deliver()
assert(driver.activeOffers.summon.zone=="Blackrock Mountain")
assert(#a.search("Molten Core",100)==1)
do
    local row = a.visibleListings()[1]
    row.IsMouseOver=function() return true end
    row.scripts.OnMouseDown(row,"RightButton")
    row.scripts.OnMouseUp(row,"RightButton")
    a.click("Bookmark")
    a.click("5/5")
    assert(a.preference("Warlock-Realm").rating==5 and not b.preference("Warlock"))
    a.click("Close")
    a.click("All providers")
    assert(#a.visibleListings()==1)
    a.click("Bookmarks")
    assert(#a.visibleListings()==1)
    row.scripts.OnMouseUp(row,"RightButton")
    a.click("Avoid")
    assert(#a.visibleListings()==0 and #b.visibleListings()==1 and #packets==0)
    a.click("Rated 4+")
    assert(#a.visibleListings()==1 and not pcall(a.click,"Book"))
    a.open("unavoid Warlock")
    a.click("Avoided")
    assert(#a.visibleListings()==1 and a.preference("Warlock").bookmark)
end
a.click("Any location")
a.click("Kalimdor")
a.click("Tanaris")
a.click("Zul'Farrak")
assert(not pcall(a.click,"Book"))
a.click("Zul'Farrak")
a.click("Clear location")
a.click("Any location")
a.click("My zone")
assert(#a.visibleListings()==0)
a.zone="Blackrock Mountain"
a.tick()
assert(#a.visibleListings()==1)
a.click("My zone: Blackrock Mountain")
a.click("Clear location")
a.zone=nil
driver.click("Close listing")
deliver()
driver.click("Location...")
driver.click("Current zone")
driver.click("Zone only")
driver.click("Post Summon")
deliver()
assert(#a.search("tan",99)==0 and #a.search("TaN",100)==1)
a.click("Book")
packets[2]=packets[1] -- duplicate request
deliver()
assert(#driver.queue==1 and a.ride.status=="Queue #1")
assert(#driver.sounds==1 and driver.sounds[1]==3175 and #a.sounds==0)
driver.open("config")
driver.click("Map ping")
driver.click("Test")
assert(driver.sounds[2]==3081)
driver.open("offer")
b.click("Book")
deliver()
assert(b.ride.status=="Queue #2")
assert(#driver.sounds==3 and driver.sounds[3]==3081)
driver.open("config")
driver.click("Whisper")
driver.click("Ready check")
driver.click("Quest log")
assert(not pcall(driver.click,"Test"))
driver.open("offer")
a.event(nil,"CHAT_MSG_ADDON",a.prefix,"F|"..a.ride.id,"WHISPER","Other")
assert(a.ride and #a.db.history==0)
a.click("Cancel")
deliver()
assert(b.ride.status=="Queue #1")
driver.click("Invite")
deliver()
assert(driver.invited=="Second" and b.ride.status=="Invite requested")
driver.click("Done")
deliver()
assert(not b.ride and driver.db.total==100 and #b.db.history==1 and #driver.queue==0)
b.click("History")
do
    driver.open("history")
    driver.click("Review")
    driver.input("Private note","not for sharing")
    driver.click("Save note")
    assert(driver.preference("Second").note=="not for sharing" and #packets==0)
    driver.click("Choose score")
    driver.click("No outcome")
    driver.click("Paid")
    driver.click("Publish review")
    assert(#packets==1 and packets[1][2]:match("^Y|Second|buyer|1|3|%d+$"))
    local first=packets[1][2]
    deliver()
    local text,issues,n=a.reviews.summary("Second","buyer")
    assert(text=="1.0/5 (1)" and issues==1 and n==1 and not a.avoided("Second"))
    assert(not a.reviews.publish("Second","buyer",1,3))
    assert(b.reviews.publish("Warlock","seller",5,2))
    deliver()
    assert(a.reviews.summary("Warlock","seller")=="5.0/5 (1)" and a.reviews.summary("Warlock","buyer")=="No reviews")
    now=now+1
    assert(driver.reviews.publish("Second","buyer",4,2))
    deliver()
    a.event(nil,"CHAT_MSG_ADDON",a.prefix,first,"CHANNEL","Warlock",nil,nil,4)
    a.event(nil,"CHAT_MSG_ADDON",a.prefix,first,"CHANNEL","Second",nil,nil,4)
    a.event(nil,"CHAT_MSG_ADDON",a.prefix,first,"CHANNEL","Other",nil,nil,5)
    assert(a.reviews.summary("Second","buyer")=="4.0/5 (1)")
    local late=client("Late","MAGE")
    assert(late.reviews.query("Second","buyer") and not late.reviews.query("Second","buyer"))
    deliver()
    assert(late.reviews.summary("Second","buyer")=="4.0/5 (1)")
    now=now+1
    driver.open("buyer Second")
    driver.click("Withdraw review")
    deliver()
    assert(late.reviews.summary("Second","buyer")=="No reviews")
    local previousTime=now
    now=now+31*86400
    late.reviews.tick()
    assert(late.reviews.summary("Warlock","seller")=="No reviews")
    now=previousTime
    clients.Late=nil
    driver.click("Close")
    driver.open("offer")
end
driver.stop()
driver.start("Gadgetzan","2.50","summon")
a.click("Book") -- request using previous listing before new ad arrives
deliver()
assert(not a.ride and #driver.queue==0)
a.click("Book")
deliver()
for i=1,5 do now=now+20; a.tick(); driver.tick(); deliver() end
assert(a.ride and #driver.queue==1)
assert(#driver.sounds==3)
driver.open("config")
driver.click("Muted")
now=now+76
driver.tick()
deliver()
assert(not a.ride and #driver.queue==0)
driver.open("add Manual")
assert(driver.queue[1].manual and #driver.sounds==3)
driver.zone="Durotar"
driver.tick()
deliver()
assert(not next(driver.activeOffers) and #driver.queue==1 and not next(a.offers))
driver.resolve(driver.queue[1],false)
driver.start("","0","summon")
deliver()
assert(#a.search("",0)==1)
assert(#a.search("",0,false,"summon")==1 and #a.search("",0,false,"travel")==0)
now=now+66
a.tick()
assert(not next(a.offers))
-- Different channel, faction, malformed price, invalid control characters.
local function ad(text, channel)
    a.event(nil,"CHAT_MSG_ADDON",a.prefix,text,"CHANNEL","Outside",nil,nil,channel or 4)
end
ad("A|Alliance|4-1|100|1|Tanaris|",5)
ad("A|Horde|4-1|100|1|Tanaris|")
ad("A|Alliance|4-1|-5|1|Tanaris|")
ad("A|Alliance|4-1|100|1|Tanaris|\n")
assert(not next(a.offers))
driver.channel=0
driver.tick()
assert(driver.joined=="WyftBoardAN" and not driver.channelID)
driver.channel=4
driver.tick()
deliver()
assert(#a.search("",0)==1)
for _,name in ipairs({"A","B","C","D","E","F","G","H","Overflow"}) do driver.add(name) end
assert(#driver.queue==8)
now=now+20
driver.tick()
deliver()
assert(#a.search("",0)==0)
local rogue = client("Keys", "ROGUE", {prices={summon="15"}, history={}, completed=0,total=0})
rogue.start("Bank","1","food","20")
assert(not next(rogue.activeOffers))
rogue.start("Bank","1","summon")
assert(not next(rogue.activeOffers))
-- Browsing summons must never select an outgoing service.
rogue.click("Summons")
rogue.open("offer")
assert(not pcall(rogue.click,"Summon") and not pcall(rogue.click,"Choose service"))
rogue.click("Lockpicking")
rogue.click("Post Lockpicking")
assert(not next(rogue.activeOffers), "lockpicking requires a skill")
rogue.click("Location...")
rogue.click("Current zone")
rogue.click("Other")
rogue.input("Custom landmark","Bad|Name")
rogue.click("Use landmark")
rogue.input("Custom landmark","Bank")
rogue.click("Use landmark")
rogue.input("Your skill (per lock)", "250")
rogue.click("Post Lockpicking")
assert(rogue.activeOffers.lock.fare==100)
assert(packets[1][2]:match("^S|Alliance|.-|lock|250$"))
deliver()
assert(#a.search("Bank",math.huge,false,"summon")==0)
local shown=a.search("Bank",100,false,"lock",250)[1]
assert(a.location(shown)=="Lockpicking (skill 250, 1 lock)  /  Tanaris - Bank")
assert(#a.search("Bank",100,false,"lock",250)==1 and #a.search("",100,false,"lock",251)==0)
a.click("Lockpicking")
a.input("Min. skill","251")
assert(not pcall(a.click,"Book"))
a.input("Min. skill","250")
a.click("Book")
deliver()
rogue.click("Ready")
deliver()
assert(not rogue.invited and a.ride.status=="Ready to trade")
rogue.click("Done")
deliver()
assert(a.db.history[1].service=="lock" and rogue.db.total==100)
a.click("Offer")
a.click("Portal")
assert(not pcall(a.click,"Post Portal"), "portal destination required")
a.unlearned=11419
a.click("Choose city")
assert(not pcall(a.click,"Darnassus") and not pcall(a.click,"Orgrimmar"))
a.click("Stormwind")
a.click("Location...")
a.click("Kalimdor")
a.click("Tanaris")
a.click("Gadgetzan")
a.click("Post Portal")
b.open("browse")
deliver()
assert(#b.search("Stormwind",100,false,"portal")==1 and #b.search("Tanaris",100,false,"portal")==1)
b.click("Portals")
assert(#b.search("",100,false,"travel")==1 and #b.search("",100,false,"supplies")==0)
b.click("Summons")
assert(not pcall(b.click,"Book"))
b.click("Portals")
b.click("All cities")
b.click("Ironforge")
assert(not pcall(b.click,"Book"), "destination must match even when the meeting place matches")
b.click("Ironforge")
b.click("Stormwind")
b.click("Book")
deliver()
a.click("Invite")
deliver()
assert(a.invited=="Second" and b.ride.status=="Invite requested")
a.click("Done")
a.click("Close listing")
deliver()
for _,id in ipairs({"food","water","combo"}) do
    local label = a.services[id].name
    a.click(label)
    a.input(a.services[id].hint,"0")
    a.click("Post "..label)
    assert(not next(a.activeOffers))
    a.input(a.services[id].hint,"40")
    a.input("Total gold (0 = free)","0.25")
    a.click("Post "..label)
    deliver()
    if id=="food" then b.click("Food & Water") end
    assert(#b.search("",25,false,"supplies")==1 and #b.search("",25,false,"travel")==0)
    b.click("Any service")
    b.click(label)
    b.click("Book")
    deliver()
    assert(b.ride.row.service==id and b.ride.row.spec=="40" and b.ride.row.fare==25)
    a.click("Ready")
    deliver()
    assert(b.ride.status=="Ready to trade")
    a.click("Done")
    a.click("Close listing")
    deliver()
    assert(b.db.history[1].service==id and #b.search("",100,false,id)==0)
    b.click(label)
    b.click("All services")
end
assert(a.db.total==175)
for _,suffix in ipairs({"unknown|10","food|0","lock|-1","portal|","water|20|extra","summon|"}) do
    ad("S|Alliance|4-1|100|1|Tanaris||"..suffix)
end
for _,row in pairs(a.offers) do assert(row.name~="Outside") end
-- An existing character can customize the board without losing service data.
local ledger = {history={}, prices={food="1.25"}, total=125, completed=1}
local custom = client("Custom","MAGE",ledger)
assert(not pcall(custom.click,"All"))
custom.click("Portals")
custom.click("History")
assert(not pcall(custom.click,"Food & Water"))
custom.click("Browse")
custom.click("All")
custom.click("Crafting")
custom.open("")
custom.open("")
assert(not pcall(custom.click,"All"))
custom.click("Crafting")
custom.click("All")
local grip = custom.grip
grip.scripts.OnMouseDown(grip,"LeftButton")
custom.px,custom.py = 150+172.5,140-150.25
grip.scripts.OnUpdate()
assert(custom.window:GetScale()==1.5)
custom.px = 4000
grip.scripts.OnUpdate()
assert(custom.window:GetScale()==1.79)
custom.px = -4000
grip.scripts.OnUpdate()
assert(custom.window:GetScale()==0.5)
grip.scripts.OnMouseUp(grip)
assert(not grip.scripts.OnUpdate)
grip.scripts.OnMouseDown(grip,"RightButton")
assert(custom.window:GetScale()==1)
custom.window.scripts.OnDragStart()
custom.window.scripts.OnDragStop()
assert(ledger.display.x==20 and ledger.display.y==-10)
custom.click("Options")
assert(not pcall(custom.click,"Book"))
custom.click("Classic")
custom.click("Compact (8)")
custom.click("Icons shown")
custom.click("Movable")
custom.click("Button shown")
custom.click("Lowest price first")
custom.click("+")
assert(ledger.display.theme=="classic" and ledger.display.noIcons and ledger.display.fastest and ledger.display.roomy)
assert(not custom.button:IsShown() and custom.window:GetScale()==1.05)
local loaded = client("Custom","MAGE",ledger)
loaded.window.scripts.OnDragStart()
assert(not loaded.window.dragging and not loaded.button:IsShown() and loaded.window:GetScale()==1.05)
for i=1,7 do
    loaded.event(nil,"CHAT_MSG_ADDON",loaded.prefix,"A|Alliance|1-"..i.."|"..i.."|0|Zone|","CHANNEL","Warlock"..i,nil,nil,4)
end
loaded.refresh()
assert(#loaded.visibleListings()==6 and not ledger.display.listView)
loaded.click("List view")
assert(#loaded.visibleListings()==7 and ledger.display.listView and not pcall(loaded.click,">"))
loaded.click("Card view")
loaded.click(">")
assert(#loaded.visibleListings()==1)
loaded.click("Book")
assert(loaded.ride.row.fare==7)
loaded.open("config")
loaded.click("Restore defaults")
assert(loaded.window:GetScale()==1 and loaded.button:IsShown() and not ledger.display.locked)
assert(loaded.ride and ledger.prices.food=="1.25" and ledger.total==125 and ledger.completed==1)
local crowd = client("Crowd","WARRIOR")
for i=1,12 do
    crowd.event(nil,"CHAT_MSG_ADDON",crowd.prefix,"A|Alliance|8-"..i.."|100|0|Town|","CHANNEL","Caster"..i,nil,nil,4)
end
crowd.refresh()
local firstSix = {}
for i,r in ipairs(crowd.visibleListings()) do firstSix[i]=r.item.name end
assert(#firstSix==6)
crowd.click("List view")
assert(#crowd.visibleListings()==10)
for i,name in ipairs(firstSix) do assert(crowd.visibleListings()[i].item.name==name) end
local firstRows = crowd.visibleListings()
local viewport = firstRows[1].parent
assert(viewport.wheel)
local searchBefore,packetCount = crowd.search,#packets
crowd.search=function() error("scroll must not rescan offers") end
viewport.scripts.OnMouseWheel(viewport,-1)
assert(crowd.visibleListings()[1]==firstRows[2] and crowd.visibleListings()[10]==firstRows[1])
viewport.scripts.OnMouseWheel(viewport,1)
assert(crowd.visibleListings()[1].item.name==firstSix[1])
crowd.click(">")
local lastPage = crowd.visibleListings()
assert(#lastPage==10 and lastPage[1]==firstRows[3] and not pcall(crowd.click,">"))
assert(#packets==packetCount)
crowd.search=searchBefore
crowd.click("Card view")
assert(#crowd.visibleListings()==6 and crowd.visibleListings()[3].item.name==firstSix[3] and not viewport.wheel)
-- Artwork and listing text work without any media libraries.
crowd.click("Options")
crowd.click("Listing appearance")
crowd.click("Use image")
crowd.click("Shade: 50%")
crowd.input("Text hex or blank","#FFE6A3")
crowd.click("Save appearance")
assert(crowd.db.display.art and crowd.db.display.dim==60)
crowd.click("Browse")
local sample = crowd.visibleListings()[1]
assert(sample.nameText.text:find("FFE6A3") and sample.service.text:find("FFE6A3"))
crowd.click("List view")
assert(crowd.visibleListings()[1].location.text:find("FFE6A3"))
crowd.click("Options")
crowd.click("Listing appearance")
crowd.input("Text hex or blank","invalid")
crowd.click("Save appearance")
crowd.click("Cancel")
assert(crowd.db.display.listingColor=="FFE6A3")
crowd.click("Listing appearance")
crowd.click("Reset appearance")
assert(crowd.db.display.listView and not crowd.db.display.art and not crowd.db.display.listingColor)
missingArt = true
crowd.click("Listing appearance")
crowd.click("Use image")
crowd.click("Save appearance")
crowd.click("Cancel")
assert(not crowd.db.display.art)
missingArt = false
-- Scrolling through a larger marketplace must keep a fixed widget pool.
do
    local many = client("Scroller","HUNTER")
    for i=1,500 do
        many.event(nil,"CHAT_MSG_ADDON",many.prefix,"A|Alliance|9-"..i.."|"..(501-i).."|0|Town|","CHANNEL","Trader"..i,nil,nil,4)
    end
    many.refresh()
    many.click("List view")
    local pool = {}
    for _,r in ipairs(many.visibleListings()) do pool[r]=true end
    local view = many.visibleListings()[1].parent
    local messages = #packets
    many.search = function() error("wheel caused a search") end
    for i=1,495 do view.scripts.OnMouseWheel(view,-1) end
    for i,r in ipairs(many.visibleListings()) do assert(pool[r] and r.item.fare==490+i) end
    assert(#packets==messages)
    clients.Scroller=nil
end
local media = {Naowh="Naowh.ttf",["PT Sans"]="PT.ttf",["Other Font"]="Other.ttf"}
local ui = client("Styles","MAGE",{display={classic=true},history={},total=0,completed=0},media)
assert(ui.db.display.theme=="classic")
ui.open("config")
ui.click("Modern")
assert(ui.style.flat and ui.style.fontName()=="Auto: PT Sans")
ui.click("Match UI")
ui.click("Auto")
ui.click("A+")
ui.click("Plain")
ui.click("Auto: Naowh")
ui.input("Search installed fonts","other")
ui.click("Select")
assert(ui.db.display.font=="lsm:Other Font" and ui.db.display.accent=="Class")
assert(ui.edit.font=="Other.ttf" and ui.edit.fontSize==14 and ui.edit.flags=="OUTLINE")
ui.click("Other Font")
ui.click("Next")
ui.click("Previous")
ui.click("Use automatic font")
ui.click("Browse")
assert(ui.window:IsShown() and ui.style.fontName()=="Auto: Naowh")
ui.click("Options")
ui.click("Auto: Naowh")
ui.input("Search installed fonts","Naowh")
ui.click("Select")
local fallback = client("Styles","MAGE",ui.db)
assert(fallback.style.flat and fallback.style.fontName(ui.db.display.font)=="Unavailable - Game UI")
fallback.open("options")
fallback.click("Restore defaults")
assert(fallback.style.flat and not fallback.db.display.font)
local profile = {THEME={accent={r=1,g=0.5,b=0}},UIFontPath=function() return "Personal.ttf" end}
local matched=client("Profile","WARLOCK",nil,media,profile)
matched.open("config")
matched.click("Match UI")
assert(matched.edit.font=="Personal.ttf" and matched.style.accent=="ff8000")
profile.THEME.accent = {r=0,g=1,b=0}
profile.UIFontPath = function() error("font not available") end
matched.open("config")
assert(matched.style.accent=="00ff00" and matched.edit.font=="Naowh.ttf")
matched.click("Town board")
assert(matched.edit.font=="Game.ttf" and profile.THEME.accent.g==1)
-- A provider can list a native profession without importing or typing recipes.
local tailor = client("Stitch","WARRIOR")
local patron = client("Client","HUNTER")
patron.guid="Player-1234-FEED9876"
patron.nativeUI()
tailor.profID=197
tailor.ids={2963,2387}
tailor.skills={[2963]=true,[2387]=false}
local link = "trade:Player-1234-ABCD1234:12180:197"
tailor.tradeLink = "|cffffd000|H"..link.."|h[Tailoring]|h|r"
tailor.linked = true
tailor.event(nil,"TRADE_SKILL_SHOW")
tailor.advance()
assert(not next(tailor.db.books))
tailor.linked = false
tailor.event(nil,"TRADE_SKILL_LIST_UPDATE")
tailor.advance()
assert(tailor.db.books.t.known[2963] and not tailor.db.books.t.known[2387])
assert(tailor.db.books.t.link==link and tailor.publishedBooks()=="")
tailor.click("Crafting")
tailor.click("List professions")
assert(tailor.message=="Saved Tailoring: 1 recipe")
tailor.click("Continue")
tailor.click("Tailoring - Saved: 1")
tailor.click("Post Crafting")
for _,packet in ipairs(packets) do assert(not packet[2]:find("trade:",1,true)) end
deliver()
assert(tailor.activeOffers.craft.spec=="t")
patron.click("Crafting")
patron.click("All professions")
patron.click("Alchemy")
assert(not pcall(patron.click,"View"))
patron.click("Alchemy")
patron.click("Tailoring")
local listing = patron.search("",100,false,"craft",nil,"t")[1]
assert(listing.spec=="t" and not listing.links)
patron.event(nil,"CHAT_MSG_ADDON",patron.prefix,"M|"..listing.token.."|WARRIOR|57|-|t36/300|Human|2","CHANNEL","Stitch",nil,nil,4)
patron.refresh()
for _,toggle in ipairs({"List view","Card view"}) do
    local row = patron.visibleListings()[1]
    local text = row.service.text..(row.serviceInfo.text or "")
    assert(row.identity.text:find("lvl 57") and text:find("Tailoring") and text:find("36") and not text:find("/300"))
    patron.click(toggle)
end
patron.input("Min. skill","250")
assert(#patron.visibleListings()==0)
patron.event(nil,"CHAT_MSG_ADDON",patron.prefix,"M|"..listing.token.."|WARRIOR|57|-|t250/300|Human|2","CHANNEL","Stitch",nil,nil,4)
patron.refresh()
assert(#patron.visibleListings()==1)
patron.input("Min. skill","")
local function fakeLink(payload,guid)
    patron.event(nil,"CHAT_MSG_ADDON",patron.prefix,"P|"..listing.token.."|"..payload,"CHANNEL","Stitch",nil,nil,4,nil,nil,nil,nil,guid)
end
fakeLink("item:123")
fakeLink(link:gsub("12180","900"),"Player-1234-00000000")
fakeLink(link:gsub(":197$",":333"))
assert(not listing.links)
patron.click("Whisper")
assert(patron.nativeTell=="Stitch" and not pcall(patron.click,"Recipes"))
-- Even a saved native-only preference must request the book immediately.
patron.db.display.viewer="native"
patron.click("View")
assert(not patron.opened and not patron.ride and #tailor.queue==0 and patron.window:IsShown())
assert(#packets==1 and packets[1][2]:match("^K|") and packets[1][3]=="WHISPER")
local bits=tailor.bookPacket("t")
assert(not patron.readBook("b",bits) and not patron.readBook("t",bits.."0"))
local bookID=packets[1][2]:match("^K|([^|]+)")
patron.event(nil,"CHAT_MSG_ADDON",patron.prefix,"L|"..bookID.."|"..bits,"WHISPER","Other")
assert(not patron.viewer:IsShown())
deliver()
assert(patron.viewer:IsShown() and not pcall(patron.click,"Linen Cloak"))
assert(patron.viewer.anchor[2]==patron.window and patron.viewer.anchor[3]=="TOPRIGHT")
assert(patron.visibleListings()[1].item==listing)
patron.input("Search learned recipes","zzz")
assert(not pcall(patron.click,"Link to Crafter"))
patron.input("Search learned recipes","linen")
patron.shift=true
patron.click("Bolt of Linen Cloth")
patron.shift=false
patron.click("Link to Crafter")
assert(patron.to=="Stitch" and patron.inserted=="|Hitem:2996|h[Bolt]|h" and patron.draft==patron.inserted.." ")
patron.viewer:Hide()
patron.window.right=1900
patron.click("View")
deliver()
assert(not patron.opened and patron.viewer:IsShown())
assert(patron.viewer.anchor[3]=="TOPLEFT")
patron.viewer:open({name="Enchanter"},"e",{[7418]=true})
patron.shift=true
patron.click("Enchant Bracer - Inferior Stamina")
assert(patron.inserted=="|Hspell:7418|h[Enchant]|h")
patron.shift=false
patron.viewer:Hide()
patron.click("View")
local cancelledID=packets[1][2]:match("^K|([^|]+)")
patron.click("Whisper")
patron.event(nil,"CHAT_MSG_ADDON",patron.prefix,"L|"..cancelledID.."|"..bits,"WHISPER","Stitch")
deliver()
assert(not patron.viewer:IsShown())
do
    local provider=client("Booktest","HUNTER")
    provider.loadRecipes()
    for line,code in pairs({[171]="a",[164]="b",[185]="c",[333]="e",[129]="f",[202]="g",[165]="l",[186]="m",[197]="t"}) do
        local book={link="trade:Player-1234-ABCD1234:1:"..line,known={}}
        provider.db.books[code]=book
        for id,r in pairs(provider.recipes) do if r.prof==code then book.known[id]=true end end
        local packet=provider.bookPacket(code)
        assert(#packet+27<=250)
        local decoded=patron.readBook(code,packet)
        for id in pairs(book.known) do assert(decoded[id]) end
    end
end
-- A Rogue can post, refresh and withdraw services independently.
local engineer = client("Grimble Cogshank Longname","ROGUE")
local customer = client("Tester","DRUID")
engineer.open("offer")
engineer.click("Lockpicking")
engineer.input(engineer.services.lock.hint,"220")
engineer.click("Post Lockpicking")
engineer.click("Crafting")
assert(not pcall(engineer.click,"My recipes") and not pcall(engineer.click,"Post Crafting"))
local engLink="trade:Player-1234-ABCD1234:4036:202"
engineer.click("Choose professions")
engineer.open("link |H"..engLink.."|h[Engineering]|h")
engineer.click("Engineering - Open first")
engineer.profID,engineer.ids,engineer.learned=202,{3918},false
engineer.tradeLink=engLink
engineer.event(nil,"TRADE_SKILL_SHOW")
engineer.advance()
engineer.click("Check again")
assert(not pcall(engineer.click,"Continue") and not pcall(engineer.click,"Post Crafting"))
engineer.learned=true
engineer.event(nil,"TRADE_SKILL_LIST_UPDATE")
engineer.advance()
engineer.refresh()
assert(engineer.message=="Saved Engineering: 1 recipe")
engineer.click("Continue")
engineer.click("Engineering - Saved: 1")
engineer.input("Fee per craft (gold)","2.25")
engineer.click("Post Crafting")
deliver()
local function find(service)
    return customer.search("Tanaris",500,false,service)[1]
end
assert(find("craft").spec=="g" and find("craft").fare==225 and find("lock").fare==100)
customer.click("Lockpicking")
assert(customer.visibleListings()[1].nameText:GetUnboundedStringWidth()<=145)
customer.click("List view")
assert(customer.visibleListings()[1].nameText:GetUnboundedStringWidth()<=169)
customer.click("Book")
deliver()
assert(engineer.queue[1].row.service=="lock")
engineer.open("add Manual")
assert(engineer.queue[2].row.service=="craft")
now=now+21
engineer.tick()
deliver()
assert(find("craft").waiting==2 and find("lock").waiting==2)
engineer.click("Lockpicking")
engineer.click("Close listing")
deliver()
assert(not find("lock") and find("craft").spec=="g" and #engineer.queue==2)
engineer.click("Done")
deliver()
assert(not customer.ride and engineer.db.total==100)
engineer.open("stop")
deliver()
assert(not find("craft") and #engineer.queue==1)
-- Two simultaneous bookable services must route by token, not selected tab.
local mage = client("Conjurer","MAGE")
local first = client("Thirsty","DRUID")
local second = client("Hungry","HUNTER")
mage.start("Bank","2","food","10")
mage.start("Inn","3","water","20")
deliver()
first.book(first.search("",300,false,"water")[1])
second.book(second.search("",300,false,"food")[1])
deliver()
assert(mage.queue[1].row.spot=="Inn" and mage.queue[2].row.spot=="Bank")
assert(first.ride.status=="Queue #1" and second.ride.status=="Queue #2")
mage.stop()
deliver()
assert(not next(first.offers) and not next(second.offers) and #mage.queue==2)
mage.resolve(mage.queue[1],true)
deliver()
assert(second.ride.status=="Queue #1" and mage.db.total==300)
local horde = client("HordeMage","MAGE",nil,nil,nil,"Horde")
horde.click("Offer")
horde.click("Portal")
horde.start("","1","portal","Ironforge")
assert(not next(horde.activeOffers))
horde.click("Choose city")
assert(not pcall(horde.click,"Ironforge"))
horde.click("Thunder Bluff")
horde.click("Post Portal")
assert(horde.activeOffers.portal.spec=="Thunder Bluff" and horde.activeOffers.portal.zone=="Tanaris")
assert(horde.canPortal("Orgrimmar") and horde.canPortal("Undercity"))
print("PASS: faction portal destinations, profession links, filters, services, crafting, booking, queue, history, validation, minimap, settings, paging, themes and font fallback")
