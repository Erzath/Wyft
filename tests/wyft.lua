-- Run from the project directory under Lua 5.1: lua tests/wyft.lua
local now, clients, packets = 0, {}, {}
local function split(delimiter, text)
    local pos = text:find(delimiter, 1, true)
    if not pos then return text end
    return text:sub(1, pos-1), split(delimiter, text:sub(pos+1))
end

local function noop() end
local widget = {}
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
function widget:IsEnabled() return not self.disabled end
function widget:IsMouseOver() return false end
function widget:GetFont() return self.font or "Game.ttf", self.fontSize or 12, "" end
function widget:SetFont(path,size,flags)
    self.font,self.fontSize,self.flags = path,size,flags
    return true
end
function widget:GetTextColor() return 1,1,1 end
function widget:GetRegions() end
function widget:GetFontString() self.label=self.label or frame(); return self.label end
widget.SetTextColor, widget.HookScript = noop, noop
widget.SetFrameLevel, widget.RegisterForClicks, widget.ClearAllPoints = noop, noop, noop
widget.SetTexture, widget.SetHighlightTexture, widget.SetTexCoord = noop, noop, noop
widget.SetBackdrop, widget.SetShadowOffset = noop, noop
widget.SetClampRectInsets, widget.SetFontString = noop, noop
function widget:GetFrameLevel() return 1 end
function widget:SetScale(v) self.scale = v end
function widget:SetAtlas(v) self.atlas=v end
function widget:GetScale() return self.scale end
function widget:GetCenter() return 980,530 end
function widget:StartMoving() self.dragging = true end
function widget:StopMovingOrSizing() self.dragging = false end

local function client(name, class, saved, fonts, profile, faction)
    local w, objects = {sounds={}}, {}
    local env = setmetatable({
        time=function() return 1800000000 + now end, GetTime=function() return now end,
        GetNormalizedRealmName=function() return "Realm" end, UnitName=function() return name end,
        UnitClass=function() return class,class end, UnitFactionGroup=function() return faction or "Alliance" end,
        UnitLevel=function() return 57 end,
        UnitRace=function() return "Human","Human" end, UnitSex=function() return 3 end,
        GetProfessions=function() return 1,2 end,
        GetProfessionInfo=function(slot)
            return "Trade",nil,slot==1 and 265 or 145,300,nil,nil,slot==1 and 164 or 171
        end,
        SetPortraitTexture=function(_,unit) w.portrait=unit; w.paints=(w.paints or 0)+1 end,
        C_Texture={GetAtlasInfo=function() return true end},
        C_SpellBook={IsSpellKnown=function(id) return id ~= w.unlearned end},
        GetRealZoneText=function() return w.zone or "Tanaris" end, strsplit=split,
        GetChannelName=function() return w.channel or 4 end, InCombatLockdown=function() return false end,
        JoinTemporaryChannel=function(channel) w.joined=channel end,
        InviteUnit=function(target) w.invited=target end, date=os.date,
        ChatFrame_SendTell=function(target) w.tell=target end,
        UnitGUID=function(unit) if unit=="player" or unit==w.nearby then return "Player-1234-ABCD1234" end end,
        SetItemRef=function(payload,text,mouse) w.opened={payload,text,mouse} end,
        C_TradeSkillUI={
            CanTradeSkillListLink=function() return not w.notReady end,
            GetTradeSkillListLink=function() return w.tradeLink end,
            IsTradeSkillLinked=function() return w.linked end,
            GetBaseProfessionInfo=function() return {professionID=171} end,
            GetAllRecipeIDs=function() return {1,2,3,4,5} end,
            GetRecipeInfo=function(id)
                return {learned=id~=5, name=({"Healing Potion","Mana Potion","Elixir of Giants","Swiftness Potion","Unlearned"})[id]}
            end,
        },
        C_Timer={NewTicker=function(_, fn) w.tick=fn end}, print=noop,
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
        GameTooltip={Hide=noop}, GetCursorPosition=function() return w.px or 150,w.py or 140 end,
        CreateFrame=function(...)
            local o = frame(...)
            if select(1,...)=="EditBox" then w.edit=o end
            if o.name == "WyftMinimapButton" then w.button = o end
            if o.name == "WyftWindow" then w.window = o end
            if o.name == "WyftResizeGrip" then w.grip = o end
            objects[#objects+1] = o
            return o
        end,
        C_ChatInfo={RegisterAddonMessagePrefix=noop, SendAddonMessage=function(p, text, route, target)
            assert(#text <= 250)
            packets[#packets+1] = {p,text,route,name,target}
            return 0
        end}
    }, {__index=_G})
    for file in io.lines("Wyft/Wyft.toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile("Wyft/" .. file)),env)("Wyft",w) end
    end
    w.event = objects[1].scripts.OnEvent
    w.event(nil,"PLAYER_LOGIN")
    w.open, w.db = env.SlashCmdList.WYFT, env.WyftDB
    function w.visibleListings()
        local found = {}
        for _,o in ipairs(objects) do
            if o.nameText and o:IsShown() then found[#found+1]=o end
        end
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

local driver = client("Warlock","WARLOCK")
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
assert(not a.driver)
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
assert(not driver.driver, "missing service must not become a summon")
driver.click("Summon")
driver.click("Location...")
driver.click("Eastern Kingdoms")
driver.click("Blackrock Mountain")
driver.click("Molten Core")
driver.click("Post Summon")
driver.tick()
deliver()
assert(driver.driver and driver.driver.zone=="Blackrock Mountain")
assert(#a.search("Molten Core",100)==1)
a.click("Pick")
a.click("Kalimdor")
a.click("Tanaris")
a.click("Zul'Farrak")
assert(not pcall(a.click,"Book"))
a.input("Search or pick location","")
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
a.event(nil,"CHAT_MSG_ADDON","WYFT1","F|"..a.ride.id,"WHISPER","Other")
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
assert(not driver.driver and #driver.queue==1 and not next(a.offers))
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
    a.event(nil,"CHAT_MSG_ADDON","WYFT1",text,"CHANNEL","Outside",nil,nil,channel or 4)
end
ad("A|Alliance|4-1|100|1|Tanaris|",5)
ad("A|Horde|4-1|100|1|Tanaris|")
ad("A|Alliance|4-1|-5|1|Tanaris|")
ad("A|Alliance|4-1|100|1|Tanaris|\n")
assert(not next(a.offers))
driver.channel=0
driver.tick()
assert(driver.joined=="WyftSummons" and not driver.channelID)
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
assert(not rogue.driver)
rogue.start("Bank","1","summon")
assert(not rogue.driver)
-- Browsing summons must never select an outgoing service.
rogue.click("Summons")
rogue.open("offer")
assert(not pcall(rogue.click,"Summon") and not pcall(rogue.click,"Choose service"))
rogue.click("Lockpicking")
rogue.click("Post Lockpicking")
assert(not rogue.driver, "lockpicking requires a skill")
rogue.click("Location...")
rogue.click("Current zone")
rogue.click("Other")
rogue.input("Custom landmark","Bad|Name")
rogue.click("Use landmark")
rogue.input("Custom landmark","Bank")
rogue.click("Use landmark")
rogue.input("Your skill (per lock)", "250")
rogue.click("Post Lockpicking")
assert(rogue.driver.service=="lock" and rogue.driver.fare==100)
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
b.click("Travel")
assert(#b.search("",100,false,"travel")==1 and #b.search("",100,false,"supplies")==0)
b.click("Summons")
assert(not pcall(b.click,"Book"))
b.click("Travel")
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
    assert(not a.driver)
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
assert(not a.offers["outside-realm"])
-- An existing character can customize the board without losing service data.
local ledger = {history={}, prices={food="1.25"}, total=125, completed=1}
local custom = client("Custom","MAGE",ledger)
assert(not pcall(custom.click,"All"))
custom.click("Travel")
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
    loaded.event(nil,"CHAT_MSG_ADDON","WYFT1","A|Alliance|1-"..i.."|"..i.."|0|Zone|","CHANNEL","Warlock"..i,nil,nil,4)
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
    crowd.event(nil,"CHAT_MSG_ADDON","WYFT1","A|Alliance|8-"..i.."|100|0|Town|","CHANNEL","Caster"..i,nil,nil,4)
end
crowd.refresh()
local firstSix = {}
for i,r in ipairs(crowd.visibleListings()) do firstSix[i]=r.item.name end
assert(#firstSix==6)
crowd.click("List view")
assert(#crowd.visibleListings()==10)
for i,name in ipairs(firstSix) do assert(crowd.visibleListings()[i].item.name==name) end
crowd.click(">")
local lastPage = crowd.visibleListings()
assert(#lastPage==2)
local eleventh = lastPage[1].item
crowd.click("Card view")
assert(#crowd.visibleListings()==6 and crowd.visibleListings()[5].item==eleventh)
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
assert(not fallback.style.flat and not fallback.db.display.font)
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
-- Any class can publish multiple books. Only the chosen recipe is booked.
local smith = client("Maker","PRIEST")
local buyer = client("Shopper","DRUID")
smith.open("craft")
assert(not pcall(smith.click,"Post Crafting"))
smith.click("My recipes")
smith.linked=true
smith.click("Import open book")
assert(not next(smith.db.books))
smith.linked=false
smith.click("Import open book")
assert(smith.db.books.a.recipes["Healing Potion"] and not smith.db.books.a.recipes.Unlearned)
smith.click("Blacksmithing")
smith.input("Recipe name","Arcanite Reaper")
smith.click("Add recipe")
smith.click("Unlist profession")
assert(smith.publishedBooks()=="a")
smith.click("List profession")
smith.click("Back")
smith.input("Fee per craft (gold)","2.25")
smith.click("Post Crafting")
assert(smith.driver.spec=="ab" and not smith.editRecipe("a","New"))
deliver()
assert(#buyer.search("blacksmith",225,false,"craft")==1)
buyer.click("Crafting")
local card = buyer.visibleListings()[1]
assert(card.item.profile.class=="PRIEST" and card.who=="Priest  /  Level 57")
assert(card.item.profile.skills.b=="265/300" and card.service.text:find("Alchemy 145/300"))
assert(not buyer.portrait and card.face.atlas=="raceicon-human-female")
buyer.nearby="target"
buyer.dirty=true
buyer.refresh()
assert(buyer.portrait=="target")
buyer.dirty=true
buyer.refresh()
assert(buyer.paints==1)
buyer.click("List view")
assert(card.face.atlas=="classicon-priest")
buyer.click("Recipes")
assert(packets[1][3]=="WHISPER")
deliver()
assert(#buyer.catalog.names==3 and buyer.catalog.pages==2)
buyer.click("Next page")
deliver()
assert(buyer.catalog.names[1]=="Swiftness Potion")
buyer.input("Recipe name","mana")
buyer.click("Search")
deliver()
assert(#buyer.catalog.names==1 and buyer.catalog.names[1]=="Mana Potion")
buyer.click("Blacksmithing")
deliver()
buyer.click("Whisper")
assert(buyer.tell=="Maker" and not buyer.ride)
smith.event(nil,"CHAT_MSG_ADDON","WYFT1","R|2-2|"..smith.driver.token.."|b|Fake","WHISPER","Other")
assert(#smith.queue==0)
buyer.click("Request")
deliver()
assert(smith.queue[1].row.recipe=="Arcanite Reaper" and buyer.ride.row.profession=="b")
assert(not smith.driver.recipe and #smith.sounds==1)
smith.click("Ready")
deliver()
assert(buyer.ride.status=="Ready to trade")
smith.click("Done")
deliver()
assert(not buyer.ride and buyer.db.history[1].place:find("Arcanite Reaper") and smith.db.total==225)
buyer.click("Recipes")
deliver()
smith.click("Close listing")
deliver()
buyer.click("Request")
assert(not buyer.ride and #smith.queue==0)
-- A provider can list a native profession without importing or typing recipes.
local tailor = client("Stitch","WARRIOR")
local patron = client("Client","HUNTER")
local link = "trade:Player-1234-ABCD1234:12180:197"
tailor.tradeLink = "|cffffd000|H"..link.."|h[Tailoring]|h|r"
tailor.linked = true
tailor.event(nil,"TRADE_SKILL_SHOW")
assert(not next(tailor.db.books))
tailor.linked = false
tailor.event(nil,"TRADE_SKILL_LIST_UPDATE")
assert(tailor.db.books.t.link==link and tailor.publishedBooks()=="")
tailor.click("Crafting")
tailor.click("List professions")
tailor.click("Tailoring - Link")
tailor.click("Post Crafting")
deliver()
assert(tailor.driver.spec=="t")
patron.click("Crafting")
patron.click("All professions")
patron.click("Alchemy")
assert(not pcall(patron.click,"View"))
patron.click("Alchemy")
patron.click("Tailoring")
local listing = patron.search("",100,false,"craft",nil,"t")[1]
assert(listing.links.t == link)
local function fakeLink(payload,guid)
    patron.event(nil,"CHAT_MSG_ADDON","WYFT1","P|"..listing.token.."|"..payload,"CHANNEL","Stitch",nil,nil,4,nil,nil,nil,nil,guid)
end
fakeLink("item:123")
fakeLink(link:gsub("12180","900"),"Player-1234-00000000")
fakeLink(link:gsub(":197$",":333"))
assert(listing.links.t==link and not listing.links.e)
patron.click("View")
assert(patron.opened[1]==link and patron.opened[3]=="LeftButton" and not patron.ride)
assert(#tailor.queue==0 and not patron.window:IsShown())
-- Lost link advertisement: View asks the crafter, without opening Wyft recipes.
patron.open("browse")
patron.opened,listing.links=nil,nil
patron.click("View")
assert(not patron.catalog and packets[1][2]:match("^V|"))
deliver()
assert(patron.opened[1]==link and not patron.catalog and not patron.window:IsShown())
-- A recipe-only Engineering listing gains a trade link without reposting.
local engineer = client("Mechanic","ROGUE")
local customer = client("Tester","DRUID")
assert(engineer.editRecipe("g","Rough Blasting Powder"))
engineer.open("craft")
engineer.click("Post Crafting")
deliver()
customer.click("Crafting")
customer.click("All professions")
customer.click("Engineering")
customer.click("View")
deliver()
assert(not customer.catalog and not customer.opened and customer.message:find("no shared profession link"))
local engLink="trade:Player-1234-ABCD1234:4036:202"
engineer.open("link |Htrade:Player-1234-FFFFFFFF:4036:202|h[Engineering]|h")
assert(not engineer.db.books.g.link)
engineer.open("link |cffffd000|H"..engLink.."|h[Engineering]|h|r")
deliver()
customer.click("View")
assert(customer.opened[1]==engLink and not customer.catalog and not customer.ride)
customer.open("browse")
customer.click("Recipes")
deliver()
assert(customer.catalog.names[1]=="Rough Blasting Powder")
local horde = client("HordeMage","MAGE",nil,nil,nil,"Horde")
horde.click("Offer")
horde.click("Portal")
horde.start("","1","portal","Ironforge")
assert(not horde.driver)
horde.click("Choose city")
assert(not pcall(horde.click,"Ironforge"))
horde.click("Thunder Bluff")
horde.click("Post Portal")
assert(horde.driver.spec=="Thunder Bluff" and horde.driver.zone=="Tanaris")
assert(horde.canPortal("Orgrimmar") and horde.canPortal("Undercity"))
print("PASS: faction portal destinations, profession links, filters, services, crafting, booking, queue, history, validation, minimap, settings, paging, themes and font fallback")
