local _, W = ...
local style = W.style
local classNames = {
    WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue", PRIEST="Priest",
    SHAMAN="Shaman", MAGE="Mage", WARLOCK="Warlock", DRUID="Druid",
}

local function professionText(row,selected,short)
    local skills = row.profile and row.profile.skills or {}
    local names = {}
    for code in (selected or row.spec):gmatch(".") do
        names[#names+1] = W.professions[code] .. (skills[code] and " " .. skills[code] or "")
    end
    if short and #names>1 then return names[1] .. "  +" .. (#names-1) end
    return table.concat(names,", ")
end

local function unitFor(guid)
    if not guid or guid == "-" then return end
    if UnitTokenFromGUID then
        local ok,unit = pcall(UnitTokenFromGUID,guid)
        if ok and canaccessvalue(unit) then
            if unit and UnitGUID(unit)==guid then return unit end
        end
    end
    for _,unit in ipairs({"target","focus","party1","party2","party3","party4"}) do
        if UnitGUID(unit)==guid then return unit end
    end
end

-- A still portrait only needs a unit while it is being painted. Do not create
-- models, inspect remote players, or subscribe to per-frame portrait updates.
local function portrait(r,profile,icon,compact)
    local face = r.face
    local class = profile and profile.class
    local unit = not compact and profile and SetPortraitTexture and unitFor(profile.guid)
    local race = not compact and profile and profile.face
    local key = unit and profile.guid or race or class or icon
    if r.faceKey == key then return end
    r.faceKey = key
    face:SetTexture(nil)
    face:SetTexCoord(0,1,0,1)
    if unit then
        local ok,painted = pcall(SetPortraitTexture,face,unit)
        if ok and painted ~= false then return end
    end
    if class and face.SetAtlas and C_Texture and C_Texture.GetAtlasInfo then
        local atlas = race and C_Texture.GetAtlasInfo(race) and race or ("classicon-" .. class:lower())
        if C_Texture.GetAtlasInfo(atlas) then
            face:SetAtlas(atlas)
            return
        end
    end
    face:SetTexture("Interface\\Icons\\" .. icon)
end

local function rect(frame,layer,x,y,w,h)
    local t = frame:CreateTexture(nil,layer)
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(w,h)
    return t
end

local function place(widget,x,y,width)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT",x,-y)
    if width then widget:SetWidth(width) end
end

local function sizeButton(b,x,y,width)
    place(b,x,y,width)
    b.wyftFace.text:SetWidth(width-6)
end

-- Window scaling also scales the font. Fit each name in UI units instead,
-- restoring the chosen size when a recycled row gets a shorter name.
local function fitName(text)
    local width = text.available
    local path,size,flags = text:GetFont()
    if not path then return end
    local base = text.baseSize or size
    if size ~= base then text:SetFont(path,base,flags) end
    local needed
    if text.GetUnboundedStringWidth then needed = text:GetUnboundedStringWidth()
    else
        text:SetWidth(0)
        needed = text:GetStringWidth()
        text:SetWidth(width)
    end
    if needed > width then
        text:SetFont(path,math.max(8,math.floor(base*(width-2)/needed)),flags)
    end
end

local function layout(r,i,compact,hideIcons)
    local x = hideIcons and 10 or 57
    r.face:SetShown(not hideIcons)
    r.band:SetShown(not compact)
    r.rule:SetShown(not compact)
    r.faceKey = nil
    if compact then
        r:SetSize(648,31)
        place(r,0,21+(i-1)*32)
        place(r.face,4,5)
        r.face:SetSize(21,21)
        local left = hideIcons and 5 or 31
        r.nameText.available = 177-left
        place(r.nameText,left,1,r.nameText.available)
        place(r.identity,left,16,r.nameText.available)
        place(r.service,181,1,111)
        place(r.serviceInfo,181,16,111)
        place(r.location,297,1,109)
        place(r.landmark,297,16,109)
        place(r.fare,410,8,72)
        place(r.waiting,486,8,30)
        sizeButton(r.view,518,3,56)
        sizeButton(r.book,576,3,70)
    else
        r:SetSize(210,164)
        place(r,((i-1)%3)*219,math.floor((i-1)/3)*172)
        place(r.face,9,6)
        r.face:SetSize(39,39)
        r.nameText.available = 202-x
        place(r.nameText,x,8,r.nameText.available)
        place(r.identity,x,28,202-x)
        place(r.service,10,59,190)
        place(r.location,10,81,190)
        place(r.fare,10,104,99)
        place(r.waiting,111,104,89)
        sizeButton(r.view,10,130,92)
    end
    r.serviceInfo:SetShown(compact)
    r.landmark:SetShown(compact)
    r.waiting:SetJustifyH(compact and "CENTER" or "RIGHT")
    local town = not style.flat and r.theme ~= "classic"
    if compact then
        r.surface:SetColorTexture(town and 0.25 or 0.7,0.35,0.3,i%2==0 and 0.13 or 0.025)
    else
        if r.customArt then r.surface:SetColorTexture(0,0,0,0.14)
        elseif town then r.surface:SetColorTexture(1,0.91,0.70,0.47)
        else r.surface:SetColorTexture(0.15,0.19,0.23,0.80) end
        r.band:SetColorTexture(town and 0.25 or 0.045,town and 0.12 or 0.07,town and 0.055 or 0.09,0.96)
        r.rule:SetColorTexture(0.77,0.54,0.22,0.8)
    end
end

function W.makeListings(parent,label,button,ink,action,icons,openLocation,scroll)
    local board = CreateFrame("Frame",nil,parent)
    board:SetPoint("TOPLEFT",21,-212)
    board:SetSize(648,341)
    board:Hide()
    board:SetScript("OnMouseWheel",function(_,delta) scroll(-delta) end)
    local header = CreateFrame("Frame",nil,board)
    header:SetAllPoints()
    local columns = {}
    for _,col in ipairs({{5,172,"Player / lvl"},{181,111,"Service"},{297,109,"Location v"},
                         {410,72,"Price"},{486,32,"Wait"},{518,125,"Actions"}}) do
        columns[#columns+1] = {label(header,col[1],1,col[2],"GameFontHighlightSmall"),col[3]}
    end
    local locationHeader = CreateFrame("Button",nil,header)
    locationHeader:SetPoint("TOPLEFT",297,0)
    locationHeader:SetSize(109,20)
    locationHeader:SetScript("OnClick",openLocation)
    local pool = {}
    for i=1,10 do
        ---@class WyftListingRow : Frame
        ---@field item table?
        ---@field who string
        local r = CreateFrame("Frame",nil,board)
        pool[i]=r
        r.surface = r:CreateTexture(nil,"BACKGROUND")
        r.surface:SetAllPoints()
        r.glow = r:CreateTexture(nil,"HIGHLIGHT")
        r.glow:SetAllPoints()
        r.glow:SetColorTexture(1,0.83,0.44,0.12)
        r.band = rect(r,"BORDER",0,0,210,51)
        r.rule = rect(r,"ARTWORK",0,50,210,2)
        r.face = rect(r,"ARTWORK",9,6,39,39)
        r.nameText = label(r,0,0,140,"GameFontNormal")
        r.nameText.fitName = true
        r.identity = label(r,0,0,140,"GameFontHighlightSmall")
        r.service = label(r,0,0,190)
        r.serviceInfo = label(r,0,0,111,"GameFontHighlightSmall")
        r.landmark = label(r,0,0,109,"GameFontHighlightSmall")
        r.location = label(r,0,0,190,"GameFontHighlightSmall")
        r.fare = label(r,0,0,100,"GameFontNormal")
        r.waiting = label(r,0,0,90,"GameFontHighlightSmall")
        r.book = button(r,0,0,90,"Book",function() action(r,2) end)
        r.view = button(r,0,0,90,"View",function() action(r,1) end)
        r.book.wyftPrimary=true
        -- Disabled buttons don't consistently receive mouse events in WoW.
        local help=CreateFrame("Frame",nil,r.book)
        r.bookHelp=help
        help:SetAllPoints(r.book)
        help:EnableMouse(true)
        help:Hide()
        help:SetScript("OnEnter",function()
            local reason=r.item and W.bookingBlock(r.item)
            if not reason then return end
            GameTooltip:SetOwner(r.book,"ANCHOR_CURSOR")
            GameTooltip:SetText("Booking unavailable")
            GameTooltip:AddLine(reason,1,0.8,0.5,true)
            GameTooltip:Show()
        end)
        help:SetScript("OnLeave",function() GameTooltip:Hide() end)
        help:SetScript("OnHide",function()
            if GameTooltip:IsOwned(r.book) then GameTooltip:Hide() end
        end)
        local function remember() r.pressed=r.item end
        r.book:SetScript("OnMouseDown",remember)
        r.view:SetScript("OnMouseDown",remember)
        r:EnableMouse(true)
        r:SetScript("OnMouseDown",remember)
        r:SetScript("OnMouseUp",function(_,mouse)
            if mouse=="RightButton" and r.item and r:IsMouseOver() then action(r,3) end
            if mouse=="LeftButton" and r.item and r.item.service=="craft" and r:IsMouseOver() then action(r,1) end
            r.pressed=nil
        end)
        r:SetScript("OnEnter",function()
            local item = r.item
            if not item then return end
            GameTooltip:SetOwner(r,"ANCHOR_RIGHT")
            GameTooltip:SetText(item.name)
            GameTooltip:AddLine(r.who,1,1,1,true)
            GameTooltip:AddLine(item.version and "Wyft v"..item.version or "Wyft version not reported",0.5,0.9,1)
            local reason=W.bookingBlock(item)
            if reason then GameTooltip:AddLine(reason,1,0.55,0.3,true) end
            GameTooltip:AddLine(W.location(item),1,1,1,true)
            if item.service=="craft" then
                GameTooltip:AddLine(professionText(item),1,1,1,true)
                GameTooltip:AddLine("View opens the profession. Fee excludes materials.")
            end
            GameTooltip:AddLine(W.money(item.fare) .. "   /   " .. item.waiting .. " waiting")
            W.reviewTooltip(item.name,"seller")
            local pref = W.preference(item.name)
            if pref then
                if pref.bookmark then GameTooltip:AddLine("Bookmarked") end
                if pref.rating then GameTooltip:AddLine("Your rating: "..pref.rating.."/5") end
                if pref.avoid then GameTooltip:AddLine("Avoided",1,0.4,0.4) end
            end
            GameTooltip:AddLine("Right-click to bookmark, rate or avoid.",0.5,0.9,1)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end

    function board:draw(results,first,options,selected,customArt,minimum,scrollOnly)
        local compact = options.listView == true
        local changed = self.compact ~= compact or self.theme ~= options.theme or self.noIcons ~= options.noIcons or self.customArt ~= customArt
        self.customArt = customArt
        self.compact,self.theme,self.noIcons = compact,options.theme,options.noIcons
        if not scrollOnly then
            self:Show()
            self:EnableMouseWheel(compact)
            header:SetShown(compact)
            if compact then for _,col in ipairs(columns) do ink(col[1],col[2],true) end end
        end
        -- A circular pool keeps overlapping rows bound to the same player.
        -- A one-line scroll repaints just the entering row.
        for i=1,#pool do
            local r = pool[compact and ((first+i-2)%#pool+1) or i]
            if changed then
                r.theme = options.theme
                r.customArt = customArt
                layout(r,i,compact,options.noIcons)
            elseif compact and r.slot ~= i then
                place(r,0,21+(i-1)*32)
                r.surface:SetColorTexture((not style.flat and r.theme~="classic") and 0.25 or 0.7,0.35,0.3,i%2==0 and 0.13 or 0.025)
            end
            r.slot = i
            local item = (compact or i<=6) and results[first+i-1] or nil
            local repaint = not scrollOnly or changed or r.item~=item
            r.item=item
            if repaint then r:SetShown(item~=nil) end
            if item and repaint then
                local p = item.profile
                local craft = item.service=="craft"
                local code = craft and (selected or (minimum and minimum>0 and W.qualifiedProfession(item,nil,minimum)))
                local service = craft and professionText(item,code,true)
                    or item.service=="lock" and ("Lockpicking " .. item.spec) or W.description(item)
                local name = item.name:match("^[^-]+") or item.name
                local location = item.zone .. (item.spot~="" and " - " .. item.spot or "")
                r.who = p and (classNames[p.class] .. "  /  lvl " .. p.level) or "Class and level unknown"
                local reputation,_,reviews=W.reviews.summary(item.name,"seller")
                local identity=reviews>0 and (reputation.."  "..(p and classNames[p.class] or "")) or r.who
                if compact then
                    local extra = ""
                    if craft then
                        local id = code or item.spec:sub(1,1)
                        local rank = p and p.skills[id]
                        service = W.professions[id]
                        extra = (rank and "Skill "..rank or "") .. (not selected and #item.spec>1 and "  +"..(#item.spec-1) or "")
                    elseif item.service=="portal" then service,extra = "Portal",item.spec
                    elseif item.service=="lock" then service,extra = "Lockpicking","Skill "..item.spec
                    elseif item.service~="summon" then service,extra = W.services[item.service].name,"x"..item.spec end
                    location = item.zone
                    ink(r.serviceInfo,extra,true)
                    ink(r.landmark,item.spot,true)
                    ink(r.nameText,name)
                    ink(r.identity,(p or reviews>0) and identity or "",true)
                else
                    ink(r.nameText,name,false,style.flat and style.fg or "ffdf99")
                    ink(r.identity,identity,true,style.flat and style.muted or "f5ecdc")
                    local tint = p and RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.class]
                    if tint then r.rule:SetColorTexture(tint.r,tint.g,tint.b,0.9)
                    else r.rule:SetColorTexture(0.77,0.54,0.22,0.8) end
                    sizeButton(r.book,108,130,92)
                end
                fitName(r.nameText)
                if not options.noIcons then portrait(r,p,icons[item.service] or "INV_Scroll_03",compact) end
                if not compact and item.service=="summon" then
                    service,location=item.spot~="" and item.spot or item.zone,
                        item.spot~="" and "Summon  /  "..item.zone or "Warlock summon"
                end
                ink(r.service,service)
                ink(r.location,location,true)
                ink(r.fare,W.money(item.fare),false,style.flat and style.accent or nil)
                ink(r.waiting,compact and tostring(item.waiting) or
                    (item.waiting==0 and "No queue" or item.waiting .. " waiting"),true)
                r.view:Show()
                style.caption(r.view,craft and "View" or (compact and "Tell" or "Whisper"))
                style.caption(r.book,craft and "Whisper" or "Book")
                local blocked=W.bookingBlock(item)
                r.book:SetEnabled(not blocked)
                r.bookHelp:SetShown(not not blocked)
            end
        end
    end
    return board
end
