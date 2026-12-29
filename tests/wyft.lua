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
function widget:CreateFontString() return frame() end
function widget:SetScript(name, fn) self.scripts[name] = fn end
function widget:SetText(text) self.text = text end
function widget:GetText() return self.text end
function widget:Show() self.visible = true end
function widget:Hide() self.visible = false end
function widget:SetShown(v) self.visible = v end
function widget:IsShown() return self.visible and (not self.parent or self.parent:IsShown()) end
function widget:SetEnabled(v) self.disabled = not v end

local function client(name, class)
    local w, objects = {}, {}
    local env = setmetatable({
        time=function() return 1800000000 + now end, GetTime=function() return now end,
        GetNormalizedRealmName=function() return "Realm" end, UnitName=function() return name end,
        UnitClass=function() return class,class end, UnitFactionGroup=function() return "Alliance" end,
        GetRealZoneText=function() return w.zone or "Tanaris" end, strsplit=split,
        GetChannelName=function() return w.channel or 4 end, InCombatLockdown=function() return false end,
        JoinTemporaryChannel=function(channel) w.joined=channel end,
        InviteUnit=function(target) w.invited=target end, date=os.date,
        C_Timer={NewTicker=function(_, fn) w.tick=fn end}, print=noop,
        SlashCmdList={}, tinsert=table.insert, UISpecialFrames={},
        CreateFrame=function(...)
            local o = frame(...)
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

driver.click("Drive")
driver.click("Go online")
deliver()
assert(#a.search("tan",99)==0 and #a.search("TaN",100)==1)
a.click("Book")
packets[2]=packets[1] -- duplicate request
deliver()
assert(#driver.queue==1 and a.ride.status=="Queue #1")
b.click("Book")
deliver()
assert(b.ride.status=="Queue #2")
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
driver.start("Gadgetzan","2.50")
a.click("Book") -- request using previous listing before new ad arrives
deliver()
assert(not a.ride and #driver.queue==0)
a.click("Book")
deliver()
for i=1,5 do now=now+20; a.tick(); driver.tick(); deliver() end
assert(a.ride and #driver.queue==1)
now=now+76
driver.tick()
deliver()
assert(not a.ride and #driver.queue==0)
driver.open("add Manual")
assert(driver.queue[1].manual)
driver.zone="Durotar"
driver.tick()
deliver()
assert(not driver.driver and #driver.queue==1 and not next(a.offers))
driver.resolve(driver.queue[1],false)
driver.start("","0")
deliver()
assert(#a.search("",0)==1)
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
print("PASS: pricing, fair ranking, UI, booking, queue, sender checks, stale offers, heartbeat, expiry and history")
