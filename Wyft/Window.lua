local _, W = ...
W.version=C_AddOns.GetAddOnMetadata("Wyft","Version") or "0.21.4"
local style = W.style
local win, panel, page, rows, results = nil, "Ride", 1, {}, {}
local tabs, controls = {}, {}
local search, maximum, order, price, toggle
local locationMenu, meeting, meetingZone, landmark = nil, nil, nil, ""
local locationFilter, browseZone, browseSpot, localZone, craftSkill
local categories, filter, offering, spec, skill = {}, nil, nil, nil, nil
local network, summary, detail, feedback, previous, following, counter, cancel
local options, settings, launcher, board, classic, empty, layoutRow
local picker, nativeClose, flatClose
local design, picture, shade, listingColor
local offerButtons, offerLabel = {}, nil
local queueToggle, showQueue
local profession, professionMenu, listCraft, craftSetup
local serviceMenu, serviceFilter, refine, refineLabel
local portalButton, portalLabel, destination
local listings, viewToggle
local listOffset = 0
local sidebar, categoryTitle, orders
local providerMenu, providerFilter, providerMode
local sidebarWidth = 174
local gold, muted = "ffcf57", "f5deb1"
local icons = {
    summon="Spell_Shadow_Twilight", portal="Spell_Arcane_PortalStormWind",
    food="INV_Misc_Food_73CinnamonRoll", water="INV_Drink_18",
    combo="INV_Misc_Food_01", lock="Spell_Nature_MoonKey",
    craft="Trade_BlackSmithing",
}

local function fill(parent, r, g, b, a)
    local texture = parent:CreateTexture(nil, "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a or 1)
    return texture
end

local function label(parent, x, y, width, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    text:SetPoint("TOPLEFT", x, -y)
    text:SetWidth(width)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    style.label(text, font or "GameFontHighlight")
    return text
end

local function color(hex, text)
    return "|cff" .. hex .. text .. "|r"
end

local function button(parent, x, y, width, text, click)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 25)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetText(text)
    style.button(b, width)
    b.wyftFace.text:SetText(text)
    b:SetScript("OnClick", click)
    return b
end

local function artwork(parent, x, y, size)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetPoint("TOPLEFT", x, -y)
    return t
end

local function ink(text, value, secondary)
    local textColor = style.flat and (secondary and style.muted or style.fg)
        or options.theme == "classic" and (secondary and "ebd7ad" or gold)
        or (secondary and "4f2b13" or "301707")
    text:SetShadowOffset(0, options.theme == "classic" and -1 or 0)
    text:SetText(color(textColor, value))
end

local function listingInk(text,value,secondary,cardColor)
    local tint = listingColor or cardColor
    if not tint then return ink(text,value,secondary) end
    text:SetShadowOffset(1,-1)
    text:SetText(color(tint,value))
end

local function maxScale()
    return math.floor(100 * math.min(UIParent:GetWidth()/(690+sidebarWidth), UIParent:GetHeight()/601))
end

local function placeWindow()
    win:SetScale(math.min(maxScale(), math.max(50, options.scale or 100))/100)
    if W.viewer then W.viewer:SetScale(win:GetScale()) end
    win:ClearAllPoints()
    win:SetPoint("CENTER", UIParent, "CENTER", options.x or 0, options.y or 0)
end

local function makeGrip()
    local grip = CreateFrame("Button", nil, win)
    grip:SetSize(22,22)
    grip:SetPoint("BOTTOMRIGHT", -1, 1)
    grip:SetFrameLevel(win:GetFrameLevel()+10)
    local icon = artwork(grip,0,0,22)
    icon:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Drag to resize / Right-click for 100%")
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local function stop(self) self:SetScript("OnUpdate",nil) end
    grip:SetScript("OnMouseUp",stop)
    grip:SetScript("OnHide",stop)
    grip:SetScript("OnMouseDown",function(self,mouse)
        GameTooltip:Hide()
        if mouse == "RightButton" then
            options.scale = nil
            placeWindow()
            settings:refresh()
            return
        end
        if mouse ~= "LeftButton" or options.locked then return end
        local x,y = GetCursorPosition()
        local cx,cy = win:GetCenter()
        local scale = win:GetScale()
        local left,top = (cx-345)*scale, (cy+300.5)*scale
        self:SetScript("OnUpdate",function()
            local px,py = GetCursorPosition()
            local delta = ((px-x)*690 + (y-py)*601) / ((690^2+601^2)*UIParent:GetEffectiveScale())
            local percent = math.min(maxScale(),math.max(50,math.floor((scale+delta)*100+0.5)))
            if percent == options.scale then return end
            local s = percent/100
            options.scale = percent
            -- Keep the opposite corner fixed until the screen edge clamps it.
            options.x = (left-UIParent:GetWidth()/2)/s + 345
            options.y = (top-UIParent:GetHeight()/2)/s - 300.5
            placeWindow()
            if settings:IsShown() then settings:refresh() end
        end)
    end)
end

local function rememberWindow()
    win:StopMovingOrSizing()
    local x,y = win:GetCenter()
    if not x then return end
    options.x = x - UIParent:GetWidth() / (2 * win:GetScale())
    options.y = y - UIParent:GetHeight() / (2 * win:GetScale())
end

local function reset()
    page, listOffset, W.dirty = 1, 0, true
    W.refresh()
end

local function applyOptions()
    style.apply(options)
    if W.viewer then W.viewer:paint() end
    board:SetShown(not style.flat and options.theme ~= "classic")
    classic:SetShown(options.theme == "classic")
    nativeClose:SetShown(not style.flat)
    flatClose:SetShown(style.flat)
    placeWindow()
    for i,r in ipairs(rows) do layoutRow(r, i) end
    if launcher then launcher() end
    style.caption(order, options.fastest and "Shortest queue first" or "Lowest price first")
    reset()
end

local function makeSettings()
    local f = CreateFrame("Frame", nil, win)
    f:SetAllPoints()
    f:Hide()
    local themes = {}
    for i,id in ipairs({"town","classic","modern","match"}) do
        local name = ({town="Town board",classic="Classic",modern="Modern",match="Match UI"})[id]
        local b = button(f, 22+(i-1)*119, 79, 115, name, function()
            options.theme = id
            applyOptions()
        end)
        b.wyftSelected = true
        themes[id] = b
    end
    button(f, 511, 79, 155, "Restore defaults", function()
        options = {theme="modern"}
        WyftDB.display = options
        WyftDB.hideMinimap, WyftDB.minimapAngle = nil, nil
        applyOptions()
    end)
    label(f, 23, 119, 212, "GameFontNormalSmall"):SetText("Typeface")
    local family = button(f, 22, 135, 210, "Automatic", function() picker:open() end)
    label(f, 242, 119, 130, "GameFontNormalSmall"):SetText("Text size")
    local function adjust(delta)
        local offset = math.min(2,math.max(-1,(options.fontDelta or 0)+delta))
        options.fontDelta = offset ~= 0 and offset or nil
        applyOptions()
    end
    local down = button(f,240,135,39,"A-",function() adjust(-1) end)
    local fontSize = label(f,280,141,45)
    fontSize:SetJustifyH("CENTER")
    local up = button(f,326,135,39,"A+",function() adjust(1) end)
    label(f,375,119,125,"GameFontNormalSmall"):SetText("Text edges")
    local outline = button(f,374,135,121,"Plain",function()
        options.outline = not options.outline
        applyOptions()
    end)
    label(f,505,119,164,"GameFontNormalSmall"):SetText("Modern accent")
    local accent = button(f,503,135,163,"Auto",function()
        style.cycleAccent(options)
        applyOptions()
    end)
    local preview = label(f, 25, 172, 640)
    local function setting(i, title, help)
        local y = 211 + (i-1)*49
        local heading = label(f, 38, y+4, 365)
        local hint = label(f, 38, y+23, 365, "GameFontHighlightSmall")
        if i > 1 then
            local rule = f:CreateTexture(nil, "BACKGROUND")
            rule:SetPoint("TOPLEFT", 35, -y+5)
            rule:SetSize(620, 1)
            style.line(rule)
        end
        return function()
            ink(heading, title)
            ink(hint, help, true)
        end, y+7
    end
    local scaleText, y = setting(1, "Window size", "Drag the lower-right corner or adjust by 5%.")
    local function resize(delta)
        options.scale = math.min(maxScale(), math.max(50, math.floor(win:GetScale()*100+0.5)+delta))
        placeWindow()
        f:refresh()
    end
    local smaller = button(f, 430, y, 50, "-", function() resize(-5) end)
    local scaleValue = label(f, 484, y+6, 108)
    scaleValue:SetJustifyH("CENTER")
    local larger = button(f, 596, y, 50, "+", function() resize(5) end)
    local entries = {}
    local function option(i, title, help, value, update)
        local draw, top = setting(i, title, help)
        local control = button(f, 430, top, 216, "", function()
            update()
            applyOptions()
        end)
        entries[i] = function() draw(); style.caption(control,value()) end
    end
    option(2, "Queue and history spacing", "Use six taller rows or eight compact rows.",
        function() return options.roomy and "Roomy (6)" or "Compact (8)" end,
        function() options.roomy = not options.roomy end)
    option(3, "Portraits and icons", "Show portraits, class badges and service icons.",
        function() return options.noIcons and "Icons hidden" or "Icons shown" end,
        function() options.noIcons = not options.noIcons end)
    option(4, "Preferred order", "Exact ties are always shuffled.",
        function() return options.fastest and "Shortest queue first" or "Lowest price first" end,
        function() options.fastest = not options.fastest end)
    option(5, "Window position", "Drag the board to move it, then lock it in place.",
        function() return options.locked and "Locked" or "Movable" end,
        function() options.locked = not options.locked end)
    option(6, "Minimap button", "Right-click the button to offer a service.",
        function() return WyftDB.hideMinimap and "Button hidden" or "Button shown" end,
        function() WyftDB.hideMinimap = not WyftDB.hideMinimap end)
    local alertText, alertY = setting(7,"New customer sound","Click to change the sound or mute it.")
    local sound = button(f,430,alertY,131,"",function()
        W.customerAlert(true)
        f:refresh()
    end)
    local test = button(f,566,alertY,80,"Test",function() W.customerAlert(false,true) end)
    button(f, 23, 563, 158, "Listing appearance", function() design:open() end)
    local invites
    if W.orders then
        invites=button(f,186,563,172,"",function()
            options.manualOrders=not options.manualOrders
            f:refresh()
        end)
    end
    button(f, 363, 563, 145, "Center window", function()
        options.x, options.y = nil, nil
        placeWindow()
    end)
    button(f, 516, 563, 145, "Reset minimap", function()
        if launcher then launcher("reset"); reset() end
    end)
    function f:refresh()
        if invites then style.caption(invites,options.manualOrders and "Orders: invite manually" or "Orders: auto invite") end
        for id,b in pairs(themes) do b:SetEnabled(id ~= (options.theme or "town")) end
        style.caption(family, style.fontName(options.font))
        local delta = options.fontDelta or 0
        down:SetEnabled(delta > -1)
        up:SetEnabled(delta < 2)
        fontSize:SetText(delta == 0 and "Base" or string.format("%+d", delta))
        style.caption(outline, options.outline and "Outline" or "Plain")
        style.caption(accent, options.accent or "Auto")
        accent:SetEnabled(style.flat)
        preview:SetText(style.flat and color(style.accent, "Preview") .. "   Stormwind Portal   /   2g 50s   /   3 waiting"
            or "Settings apply immediately to this character. Choose a typeface to preview installed fonts.")
        scaleText()
        alertText()
        local name, audible = W.customerAlert()
        style.caption(sound,name)
        test:SetEnabled(audible)
        smaller:SetEnabled(win:GetScale() > 0.5)
        larger:SetEnabled(win:GetScale() < maxScale()/100)
        ink(scaleValue, math.floor(win:GetScale()*100+0.5) .. "%")
        for _,draw in pairs(entries) do draw() end
    end
    return f
end

local function input(x, width, title, length, value, changed, parent)
    parent = parent or win
    local hint = label(parent, x, 119, width, "GameFontNormalSmall")
    hint:SetText(title)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    style.field(box)
    box:SetSize(width - 10, 26)
    box:SetPoint("TOPLEFT", x + 5, -135)
    box:SetMaxLetters(length)
    box:SetAutoFocus(false)
    box:SetText(value)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    if changed then box:SetScript("OnTextChanged", changed) end
    box.hint = hint
    return box
end

local function makeDesign()
    local f = CreateFrame("Frame",nil,win)
    f:SetAllPoints()
    f:Hide()
    local path = "Interface\\AddOns\\Wyft\\Artwork\\Background.tga"
    local legacyPath = "Interface\\WyftMedia\\Background.tga"
    local draft, loaded
    label(f,22,84,465,"GameFontNormalLarge"):SetText("Listing appearance")
    local message = label(f,22,173,650,"GameFontHighlightSmall")
    local sample = label(f,48,259,590,"GameFontNormalLarge")
    local sub = label(f,48,290,590)
    local text = input(22,170,"Text hex or blank",7,"",nil,f)
    local function load(file)
        local ok,result = pcall(picture.SetTexture,picture,file)
        if ok and result ~= false and (not picture.GetTexture or picture:GetTexture() ~= nil) then return file end
    end
    local function paint(prefs,visible)
        if prefs.art and visible and loaded == nil then
            loaded = load(path) or load(legacyPath) or false
        end
        local active = visible and prefs.art and loaded or false
        picture:SetShown(active)
        shade:SetShown(active)
        shade:SetColorTexture(0,0,0,(prefs.dim or 50)/100)
        listingColor = prefs.listingColor or (active and "ffffff" or nil)
        return active
    end
    function f:apply()
        return paint(options,panel=="Ride")
    end
    local preview
    local art = button(f,204,135,156,"",function()
        draft.art = not draft.art
        preview()
    end)
    local dim = button(f,369,135,136,"",function()
        draft.dim = ((draft.dim or 50)+10)%100
        preview()
    end)
    local function update()
        local value = text:GetText():gsub("^#","")
        if value~="" and not value:match("^%x%x%x%x%x%x$") then
            message:SetText("Enter six hex digits, e.g. FFE6A3, or leave blank for automatic text.")
            return false
        end
        draft.listingColor = value~="" and value or nil
        local active = paint(draft,true)
        style.caption(art,draft.art and "Remove image" or "Use image")
        style.caption(dim,"Shade: "..(draft.dim or 50).."%")
        dim:SetEnabled(active)
        listingInk(sample,"Player name   /   lvl 36")
        listingInk(sub,"Engineering 145    /    Ironforge    /    1g 50s    /    2 waiting",true)
        if draft.art and not active then
            message:SetText("Cannot load "..path..". Check the file and restart WoW.")
            return false
        end
        message:SetText("Image: "..(loaded or path).."   /   Hover ? for setup.")
        return true
    end
    preview = function() text:ClearFocus(); return update() end
    text:SetScript("OnEnterPressed",preview)
    button(f,514,135,151,"Preview",preview)
    local function close()
        text:ClearFocus()
        f:Hide()
        reset()
    end
    button(f,511,79,155,"Cancel",close)
    local help = button(f,463,79,40,"?",function() end)
    local function instructions(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Custom listing artwork")
        GameTooltip:AddLine("1. Open Interface\\AddOns\\Wyft\\Artwork in your WoW folder.",1,1,1,true)
        GameTooltip:AddLine("2. Open backdrop.html in a browser. Choose your image, crop it and save Background.tga in that folder.",1,1,1,true)
        GameTooltip:AddLine("3. Restart WoW. Select Use image, set shade and text (#RRGGBB), then Preview and Save appearance.",1,1,1,true)
        GameTooltip:AddLine("Keep a backup before updating. Reset appearance restores the theme.",1,0.8,0.4,true)
        GameTooltip:Show()
    end
    help:SetScript("OnEnter",instructions)
    help:SetScript("OnClick",instructions)
    help:SetScript("OnLeave",function() GameTooltip:Hide() end)
    button(f,22,562,170,"Reset appearance",function()
        options.art,options.dim,options.listingColor = nil,nil,nil
        close()
    end)
    button(f,510,562,155,"Save appearance",function()
        if not preview() then return end
        options.art,options.dim,options.listingColor = draft.art,draft.dim,draft.listingColor
        close()
    end)
    function f:open()
        settings:Hide()
        self:Show()
        draft = {art=options.art,dim=options.dim}
        text:SetText(options.listingColor or "")
        loaded = nil
        preview()
    end
    return f
end

local function makeLocationMenu()
    local menu = CreateFrame("Frame",nil,win)
    menu:SetSize(658,350)
    menu:SetPoint("TOPLEFT",16,-204)
    menu:SetFrameLevel(win:GetFrameLevel()+15)
    menu:EnableMouse(true)
    fill(menu,0.055,0.065,0.075,0.99)
    menu:Hide()
    local heading = label(menu,14,14,535,"GameFontNormal")
    local custom = input(40,410,"Custom landmark",48,"",nil,menu)
    local choices = {}
    local continent, zone, stage
    local function close()
        custom:ClearFocus()
        menu:Hide()
    end
    button(menu,553,7,94,"Close",close)
    local function selectPlace(value)
        close()
        if panel == "Ride" then
            localZone = not zone and value==""
            browseZone = zone or GetRealZoneText()
            browseSpot = value ~= "" and value or nil
        else
            meetingZone, landmark = zone or (value ~= "" and GetRealZoneText() or nil), value
        end
        reset()
    end
    local function submit()
        local text = custom:GetText():match("^%s*(.-)%s*$")
        if text == "" or #text > 48 or text:find("[%c|]") then
            heading:SetText("Enter a landmark (1-48 bytes, without | or control characters).")
            return
        end
        selectPlace(text)
    end
    local apply = button(menu,466,135,150,"Use landmark",submit)
    custom:SetScript("OnEnterPressed",submit)
    custom:SetScript("OnEscapePressed",close)
    menu:SetScript("OnHide",function() custom:ClearFocus() end)
    local draw
    local function chooseEntry(self)
        local value = self.value
        if stage == 1 then
            if value==W.anywhere then
                zone=W.anywhere
                return selectPlace("")
            end
            if value == "Clear location" then
                localZone,browseZone,browseSpot = nil,nil,nil
                close()
                reset()
                return
            end
            if value == "My zone" then selectPlace(""); return end
            if value ~= "Current zone" then
                continent = value
                draw(2)
                return
            end
            local current = GetRealZoneText()
            for name,zones in pairs(W.locations) do
                if zones[current] then continent = name end
            end
        elseif stage == 2 then
            zone = value
        elseif value == "Other" then
            draw(4)
            return
        else
            selectPlace(value == "Zone only" and "" or value)
            return
        end
        draw(3)
    end
    local back = button(menu,12,315,100,"Back",function()
        draw(stage == 3 and not zone and 1 or stage-1)
    end)
    for i=1,27 do
        choices[i] = button(menu,10+((i-1)%3)*214,45+math.floor((i-1)/3)*29,210,"",chooseEntry)
    end
    draw = function(step)
        stage = step
        local values = {}
        local place = zone or GetRealZoneText() or ""
        if step == 1 then
            zone, continent = nil, nil
            heading:SetText("1. Choose a continent or use your current zone")
            values = {"Eastern Kingdoms","Kalimdor","Current zone"}
            if panel == "Ride" then
                values[4],values[5] = "My zone","Clear location"
            else
                heading:SetText("Choose a meeting point or Anywhere if you can travel")
                values[4]=W.anywhere
            end
        elseif step == 2 then
            zone = nil
            heading:SetText("2. " .. continent .. "  /  Choose a zone")
            for name in pairs(W.locations[continent]) do table.insert(values,name) end
            table.sort(values)
        elseif step == 3 then
            heading:SetText("3. " .. place .. "  /  Choose a dungeon, raid or landmark")
            values = {"Zone only","Other"}
            for _,name in ipairs(continent and W.locations[continent][place] or {}) do
                table.insert(values,name)
            end
        else
            heading:SetText(place .. "  /  Enter your own meeting point")
            custom:SetText("")
        end
        back:SetShown(step > 1)
        custom:ClearFocus()
        custom:SetShown(step == 4)
        custom.hint:SetShown(step == 4)
        apply:SetShown(step == 4)
        for i,b in ipairs(choices) do
            b.value = values[i]
            b:SetShown(b.value ~= nil)
            if b.value then style.caption(b,b.value) end
        end
    end
    function menu:open()
        if self:IsShown() then close(); return end
        search:ClearFocus()
        if craftSkill then craftSkill:ClearFocus() end
        spec:ClearFocus()
        price:ClearFocus()
        draw(1)
        self:Show()
    end
    return menu
end

local function makePicker()
    local f = CreateFrame("Frame",nil,win)
    f:SetAllPoints()
    f:Hide()
    local choices, index = {}, 1
    local query
    local heading = label(f,24,84,440,"GameFontNormalLarge")
    heading:SetText("Choose a typeface")
    local function back()
        query:ClearFocus()
        f:Hide()
        settings:Show()
        applyOptions()
    end
    button(f,511,79,155,"Back to options",back)
    local info = label(f,24,171,635)
    local count = label(f,282,569,126)
    count:SetJustifyH("CENTER")
    local prev = button(f,152,562,116,"Previous",function() index=index-1; f:update() end)
    local nextPage = button(f,422,562,116,"Next",function() index=index+1; f:update() end)
    query = input(24,410,"Search installed fonts",64,"",function()
        index=1
        f:update()
    end,f)
    button(f,451,135,214,"Use automatic font",function()
        options.font = nil
        back()
    end)
    for i=1,6 do
        local top = 217+(i-1)*55
        local choice = {name=label(f,38,top,445),sample=label(f,38,top+20,445)}
        choice.button = button(f,494,top+6,149,"Select",function()
            options.font = choice.entry.id
            back()
        end)
        choice.button.wyftSelected = true
        choices[i]=choice
    end
    function f:update()
        local found = style.fonts(query:GetText())
        local pages = math.max(1, math.ceil(#found/6))
        index = math.min(index,pages)
        count:SetText(index.." / "..pages)
        prev:SetEnabled(index>1)
        nextPage:SetEnabled(index<pages)
        info:SetText(#found==0 and "No matching fonts. Clear your search to see all fonts."
            or "Includes fonts registered by enabled addons through LibSharedMedia.")
        for i,c in ipairs(choices) do
            local entry = found[(index-1)*6+i]
            c.entry = entry
            c.name:SetShown(entry~=nil)
            c.sample:SetShown(entry~=nil)
            c.button:SetShown(entry~=nil)
            if entry then
                ink(c.name,entry.name,true)
                style.preview(c.sample,entry.path)
                ink(c.sample,"Summon to Booty Bay   /   1g 25s   /   8 waiting")
                local selected = options.font==entry.id
                style.caption(c.button,selected and "Selected" or "Select")
                c.button:SetEnabled(not selected)
            end
        end
    end
    function f:open()
        style.scan()
        settings:Hide()
        self:Show()
        index=1
        query:SetText("")
        self:update()
    end
    return f
end

function W.showProfession(item,code)
    W.cancelTradeLink()
    if not W.liveCraft(item,code) then return W.notice("This crafter's listing changed. Choose again.") end
    GameTooltip:Hide()
    W.viewer:Hide()
    W.requestBook(item,code)
end

local function makeServiceMenu()
    local menu = CreateFrame("Frame",nil,win)
    menu:SetPoint("TOPLEFT",209,-162)
    menu:SetFrameLevel(win:GetFrameLevel()+15)
    menu:EnableMouse(true)
    fill(menu,0.045,0.065,0.08,1)
    menu:Hide()
    local function selectService(id,city)
        menu:Hide()
        serviceFilter,destination = id,city
        reset()
    end
    local all = button(menu,5,5,144,"All services",function() selectService(nil) end)
    local cities = {}
    for i=1,3 do
        cities[i] = button(menu,5,110+(i-1)*28,144,"",function(self)
            if panel == "Drive" then
                menu:Hide()
                spec:SetText(self.city)
                reset()
            else
                selectService("portal",self.city)
            end
        end)
    end
    local choices = {}
    for i=1,3 do
        choices[i] = button(menu,5,5+i*28,144,"",function(self) selectService(self.service) end)
    end
    function menu:open()
        if self:IsShown() then self:Hide(); return end
        locationMenu:Hide()
        local provider = panel == "Drive"
        local travel = provider or filter == "travel"
        all:SetShown(not provider)
        style.caption(all,travel and "All cities" or "All services")
        local entries = W.portalCities()
        for i,b in ipairs(cities) do
            local entry = entries[i]
            b:SetShown(travel and entry ~= nil)
            if travel and entry then
                b.city = entry[1]
                style.caption(b,b.city)
                b:SetEnabled(not provider or W.canPortal(b.city))
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",5,-(provider and 5 or 33)-(i-1)*28)
            end
        end
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT",provider and 174 or 209,-162)
        local n = 0
        for _,id in ipairs(W.categories) do
            if not travel and W.services[id].category == filter then
                n = n+1
                choices[n].service = id
                style.caption(choices[n],W.services[id].name)
            end
        end
        for i,b in ipairs(choices) do b:SetShown(i <= n) end
        self:SetSize(154,(provider and 7 or 35)+(travel and #entries or n)*28)
        self:Show()
    end
    return menu
end

local function makeProfessionMenu()
    local menu = CreateFrame("Frame",nil,win)
    menu:SetPoint("TOPLEFT",16,-204)
    menu:SetSize(658,205)
    menu:SetFrameLevel(win:GetFrameLevel()+15)
    menu:EnableMouse(true)
    fill(menu,0.045,0.065,0.08,1)
    menu:Hide()
    local title = label(menu,14,14,520,"GameFontNormalLarge")
    local choices = {}
    local seller
    local function selectCode(code)
        menu:Hide()
        if seller then W.showProfession(seller,code)
        else profession=code; reset() end
    end
    local all = button(menu,14,164,204,"Show all professions",function() selectCode(nil) end)
    button(menu,537,7,105,"Close",function() menu:Hide() end)
    for i=1,#W.professionOrder do
        local code = W.professionOrder:sub(i,i)
        choices[code] = button(menu,14+((i-1)%3)*211,48+math.floor((i-1)/3)*36,205,
            W.professions[code],function() selectCode(code) end)
    end
    function menu:open(item)
        locationMenu:Hide()
        seller = item
        title:SetText(item and ("View " .. item.name .. "'s profession") or "Filter crafters by profession")
        all:SetShown(not item)
        for code,b in pairs(choices) do b:SetShown(not item or item.spec:find(code,1,true) ~= nil) end
        self:Show()
    end
    return menu
end

local function makeCraftSetup()
    local f = CreateFrame("Frame",nil,win)
    f:SetSize(640,328)
    f:SetPoint("TOPLEFT",25,-212)
    local title = label(f,14,22,614,"GameFontNormalLarge")
    local instructions = label(f,14,55,614)
    local help = label(f,14,249,614,"GameFontHighlightSmall")
    local legend = label(f,14,274,614,"GameFontHighlightSmall")
    local prompt=CreateFrame("Frame",nil,f)
    prompt:SetSize(570,150)
    prompt:SetPoint("CENTER")
    prompt:SetFrameLevel(f:GetFrameLevel()+10)
    prompt:EnableMouse(true)
    fill(prompt,0.045,0.065,0.08)
    local heading=label(prompt,18,15,535,"GameFontNormalLarge")
    local step=label(prompt,18,49,535)
    local nextStep=label(prompt,18,76,535)
    local dismiss=button(prompt,368,111,184,"Choose professions",function() prompt:Hide() end)
    prompt:Hide()
    local target,lastSave
    local retry=button(prompt,18,111,155,"Check again",function()
        local code=W.captureRecipes()
        if not code or (target and target~=code) then
            step:SetText("No matching recipes yet. Open your own profession and let it load.")
            nextStep:SetText("Keep it open, then click Check again.")
        end
    end)
    function f:prompt(code)
        target,lastSave=code,nil
        heading:SetText("Open "..(W.professions[code] or "your profession").." in WoW")
        step:SetText("Leave it open until Wyft confirms your learned recipes are saved.")
        nextStep:SetText("Repeat for each profession, then select the ones you want to list.")
        style.caption(dismiss,"Choose professions")
        retry:Show()
        prompt:Show()
    end
    function W.professionSaved(code,count)
        if not win:IsShown() or not f:IsShown() or (target and code~=target) then return end
        local text="Saved "..W.professions[code]..": "..count..(count==1 and " recipe" or " recipes")
        if lastSave==text then return end
        target,lastSave=nil,text
        heading:SetText(text)
        step:SetText("You can close the profession window or open another profession.")
        nextStep:SetText("Select your saved professions, set your fee, then click Post Crafting.")
        style.caption(dismiss,"Continue")
        retry:Hide()
        prompt:Show()
        W.notice(text)
    end
    local choices = {}
    for i=1,#W.professionOrder do
        local code = W.professionOrder:sub(i,i)
        choices[code] = button(f,14+((i-1)%3)*206,94+math.floor((i-1)/3)*47,200,"",function()
            local book = WyftDB.books[code]
            if W.activeOffers.craft or W.ride then return end
            if W.savedCount(book,code)==0 then return f:prompt(code) end
            book.listed = not book.listed
            reset()
        end)
    end
    function f:update()
        ink(title,"Select professions to list")
        ink(instructions,"Open each profession in WoW and wait for Wyft to confirm your recipe count.")
        ink(help,"Select one or more professions, set your fee above, then click Post Crafting.",true)
        ink(legend,"Missing recipes? Reopen the profession after learning new recipes or type /wyft link while open.",true)
        for code,b in pairs(choices) do
            local book = WyftDB.books[code]
            local count=W.savedCount(book,code)
            local available=count>0
            local state = available and ("Saved: "..count) or "Open first"
            style.caption(b,(available and book.listed and "[x] " or "") .. W.professions[code] .. " - " .. state)
        end
    end
    return f
end

local function makeProviderMenu()
    local f = CreateFrame("Frame",nil,win)
    f:SetPoint("TOPLEFT",66,-103)
    f:SetSize(558,438)
    f:SetFrameLevel(win:GetFrameLevel()+22)
    f:EnableMouse(true)
    fill(f,0.045,0.065,0.08,1)
    f:Hide()
    local title = label(f,16,15,410,"GameFontNormalLarge")
    local hint = label(f,16,49,528,"GameFontHighlightSmall")
    local name,role,entry,score,reason
    local R=W.reviews
    local function fieldFor(field)
        if role=="buyer" and field=="rating" then return "buyerRating" end
        return field
    end
    local function change(field,value)
        W.setPreference(name,fieldFor(field),value)
        f:update()
        reset()
    end
    button(f,446,11,96,"Close",function() f:Hide() end)
    local bookmark = button(f,16,78,246,"Bookmark",function()
        local record = W.preference(name)
        change("bookmark",not (record and record.bookmark))
    end)
    local avoid = button(f,274,78,268,"Avoid",function()
        local record = W.preference(name)
        change("avoid",not (record and record.avoid))
    end)
    local rating = label(f,16,120,530)
    local scores = {}
    for i=1,5 do
        scores[i] = button(f,16+(i-1)*70,150,64,i.."/5",function() change("rating",i) end)
        scores[i].wyftSelected = true
    end
    button(f,366,150,176,"Clear rating",function() change("rating",nil) end)
    local note=input(16,390,"Private note",90,"",nil,f)
    note.hint:ClearAllPoints()
    note.hint:SetPoint("TOPLEFT",16,-186)
    note:ClearAllPoints()
    note:SetPoint("TOPLEFT",21,-205)
    button(f,410,204,132,"Save note",function()
        local text=note:GetText():gsub("[|%c]","")
        change("note",text~="" and text or nil)
        note:ClearFocus()
        W.notice("Private note saved.")
    end)
    local flag=button(f,16,239,257,"",function()
        local pref=W.preference(name) or {}
        local field=role.."Flag"
        local value=(pref[field] or 1)%#R.outcomes[role]+1
        change(field,value~=1 and value or nil)
    end)
    local finish=button(f,283,239,259,"Done + unpaid (private)",function()
        for _,q in ipairs(W.queue) do
            if q==entry then
                W.setPreference(name,"buyerFlag",3)
                W.resolve(q,true)
                f:Hide()
                reset()
                return
            end
        end
        f:Hide()
    end)
    local public=label(f,16,282,390)
    local status=label(f,16,407,528,"GameFontHighlightSmall")
    button(f,410,275,132,"Check online",function()
        status:SetText(R.query and R.query(name,role) and "Asked online reviewers. Only direct replies count." or "Wait 10 seconds or check the channel.")
    end)
    label(f,16,313,530,"GameFontHighlightSmall"):SetText("Public travel review • Both names, score and outcome shared for up to 30 days.")
    local stars=button(f,16,337,168,"",function() score=score%5+1;f:update() end)
    local outcome=button(f,191,337,180,"",function() reason=reason%#R.outcomes[role]+1;f:update() end)
    local function publish(value)
        local ok,msg=R.publish(name,role,value,reason)
        status:SetText(msg or "Review unavailable.")
        if ok then score,reason=0,1;f:update();reset() end
    end
    local post=button(f,378,337,164,"Publish review",function() publish(score) end)
    local mine=label(f,16,375,350)
    local withdraw=button(f,378,370,164,"Withdraw review",function() publish(0) end)
    function R.refresh()
        if not f:IsShown() or not name or not R.summary then return end
        local text,issues=R.summary(name,role)
        public:SetText("Public: "..text.."   /   "..issues..(role=="buyer" and " unpaid reports" or " not delivered"))
    end
    function f:update()
        local record = W.preference(name) or {}
        title:SetText(name.."  /  "..(role=="buyer" and "Customer" or "Provider"))
        hint:SetText("Private on this character. Avoid hides listings and declines new requests.")
        style.caption(bookmark,record.bookmark and "Remove bookmark" or "Bookmark")
        style.caption(avoid,record.avoid and "Remove avoid" or "Avoid")
        local value=record[fieldFor("rating")]
        rating:SetText("Private rating: "..(value and value.."/5" or "Not rated"))
        for i,b in ipairs(scores) do b:SetEnabled(value~=i) end
        style.caption(flag,"Private: "..R.outcomes[role][record[role.."Flag"] or 1])
        finish:SetShown(role=="buyer" and entry.row~=nil and entry.row.fare>0)
        style.caption(stars,score==0 and "Choose score" or "Public: "..score.."/5")
        style.caption(outcome,R.outcomes[role][reason])
        post:SetEnabled(score>0 and R.eligible and R.eligible(name,role) or false)
        local v=R.mine and R.mine(name,role)
        local active=v and v.stars>0
        withdraw:SetEnabled(not not active)
        mine:SetText(active and ("Published: "..v.stars.."/5  /  "..R.outcomes[role][v.reason]) or "No public review by you")
        R.refresh()
    end
    function f:open(item)
        GameTooltip:Hide()
        locationMenu:Hide()
        serviceMenu:Hide()
        if professionMenu then professionMenu:Hide() end
        name,entry,score,reason=item.name,item,0,1
        role=(item.row or item.role=="Provider") and "buyer" or "seller"
        note:SetText((W.preference(name) or {}).note or "")
        status:SetText(R.eligible and R.eligible(name,role) and "Player reports only. Wyft cannot verify payment." or "Publishing requires an invited, completed trip within 30 days.")
        self:Show()
        self:update()
    end
    return f
end

local function show(tab)
    providerMenu:Hide()
    W.cancelTradeLink()
    serviceMenu:Hide()
    if professionMenu then professionMenu:Hide() end
    locationMenu:Hide()
    picker:Hide()
    design:Hide()
    if tab == "Settings" or (options.theme == "match" and not win:IsShown()) then
        style.scan()
        style.apply(options)
    end
    if tab == "Ride" and not win:IsShown() then
        filter,serviceFilter,destination = nil,nil,nil
    end
    panel = tab
    local browsing = panel=="Ride" or panel=="Orders"
    win:SetClampRectInsets(browsing and -sidebarWidth or 0,0,0,0)
    win:Show()
    for name, b in pairs(tabs) do b:SetEnabled(name ~= panel and not (name=="Ride" and browsing)) end
    for name, group in pairs(controls) do
        for _, widget in ipairs(group) do
            widget:SetShown(name == panel)
            if widget.hint then
                widget.hint:SetShown(name == panel)
                widget:ClearFocus()
            end
        end
    end
    sidebar:SetShown(browsing)
    if panel=="Orders" then orders:open() elseif orders then orders:Hide() end
    reset()
    if panel ~= "Settings" then W.connect() end
end

local function drawList(offset,scrollOnly)
    local last = math.max(0,#results-10)
    offset = math.max(0,math.min(last,offset))
    if scrollOnly and offset==listOffset then return end
    listOffset = offset
    if #results>0 then
        listings:draw(results,offset+1,options,filter=="craft" and profession or nil,
            listings.hasArt,filter=="craft" and tonumber(craftSkill:GetText()),scrollOnly)
    else listings:Hide() end
    counter:SetText(#results==0 and "0" or (offset+1).."-"..math.min(#results,offset+10).." / "..#results)
    previous:SetEnabled(offset>0)
    following:SetEnabled(offset<last)
end

local function scrollList(delta)
    if panel~="Ride" or not options.listView or providerMenu:IsShown() or locationMenu:IsShown()
       or serviceMenu:IsShown() or (professionMenu and professionMenu:IsShown()) then return end
    GameTooltip:Hide()
    drawList(listOffset+delta,true)
end

local function changePage(delta)
    if panel=="Ride" and options.listView then return scrollList(delta*10) end
    page = page + delta
    W.dirty = true
    W.refresh(true)
end

local function action(row, n)
    local item = row.item
    local pressed = row.pressed
    row.pressed = nil
    if pressed and pressed ~= item then
        return W.notice("The list changed. Check the row and click again.")
    end
    if not item then return end
    if n==4 then return providerMenu:open(item) end
    if panel == "Ride" then
        if n==3 then return providerMenu:open(item) end
        if item.service == "craft" then
            local code = filter == "craft" and profession or nil
            W.cancelTradeLink()
            if n == 2 then
                W.whisperCrafter(item.name)
            elseif code or #item.spec == 1 then W.showProfession(item,code or item.spec)
            else professionMenu:open(item) end
        elseif n==1 then W.whisperPlayer(item.name)
        else W.book(item) end
    elseif panel == "Drive" then
        if n == 1 then W.invite(item) else W.resolve(item, n == 2) end
    end
    W.refresh()
end

local function makeRow()
    ---@class WyftHistoryRow : Frame
    ---@field item table?
    ---@field place string
    local r = CreateFrame("Frame", nil, win)
    r.stripe = fill(r, 0.2, 0.09, 0.02, 0)
    r.icon = artwork(r, 10, 5, 30)
    r.title = label(r, 48, 5, 340)
    r.sub = label(r, 48, 23, 340, "GameFontHighlightSmall")
    r.fare = label(r, 392, 13, 92)
    r.invite = button(r, 486, 8, 62, "Invite", function() action(r, 1) end)
    r.done = button(r, 548, 8, 60, "Done", function() action(r, 2) end)
    r.drop = button(r, 608, 8, 38, "X", function() action(r, 3) end)
    r.review = button(r, 502, 8, 128, "Review", function() action(r,4) end)
    local function remember() r.pressed = r.item end
    for _, b in ipairs({r.invite, r.done, r.drop,r.review}) do
        b:SetScript("OnMouseDown", remember)
    end
    r:EnableMouse(true)
    r:SetScript("OnMouseDown",function(_,mouse) if mouse=="RightButton" then action(r,4) end end)
    r:SetScript("OnEnter", function()
        if not r.item then return end
        GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
        GameTooltip:SetText(r.item.name)
        GameTooltip:AddLine(r.place, 1, 1, 1, true)
        W.reviewTooltip(r.item.name,(r.item.row or r.item.role=="Provider") and "buyer" or "seller")
        GameTooltip:AddLine("Right-click for notes, reviews and Avoid.",0.5,0.9,1)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

layoutRow = function(r, i)
    local pitch = options.roomy and 56 or 42
    local inset = options.roomy and 7 or 0
    local x = options.noIcons and 10 or 48
    r:SetSize(642, pitch-1)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 24, -211-(i-1)*pitch)
    if style.flat then
        r.stripe:SetColorTexture(0.65,0.75,0.85,i%2 == 0 and 0.09 or 0.035)
    else
        r.stripe:SetColorTexture(options.theme == "classic" and 0.9 or 0.2, 0.22, 0.04, i%2 == 0 and 0.10 or 0)
    end
    local function move(widget, left, top)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", left, -top-inset)
    end
    move(r.icon, 10, 5)
    r.icon:SetShown(not options.noIcons)
    move(r.title, x, 5)
    move(r.sub, x, 23)
    r.title:SetWidth(386-x)
    r.sub:SetWidth(386-x)
    move(r.fare, 390, 13)
    move(r.invite, 476, 8)
    move(r.done, 538, 8)
    move(r.drop, 598, 8)
    move(r.review,502,8)
end

local function drawRow(r, item, index)
    r.item = item
    r:SetShown(item ~= nil)
    if not item then return end
    local drive = panel == "Drive"
    r.invite:SetShown(drive)
    r.done:SetShown(drive)
    r.drop:SetShown(drive)
    r.review:SetShown(not drive)
    local title, sub, fare
    if drive then
        r.place = W.location(item.row)
        title = "#" .. index .. "   " .. item.name .. "  /  " .. W.services[item.row.service].name
        local group = W.services[item.row.service].group
        style.caption(r.invite,group and "Invite" or "Ready")
        local status = group and "Invite requested" or "Ready to trade"
        sub = (item.accepted and status or "Waiting") .. (item.manual and " (manual)" or "") .. "   /   " .. r.place
        local pref=W.preference(item.name)
        local score,issues,reviews=W.reviews.summary(item.name,"buyer")
        if reviews>0 then title=title.."   "..score end
        if pref and pref.buyerFlag==3 then sub="! Previously unpaid (your note)  /  "..sub
        elseif issues>0 then sub="! "..issues.." unpaid report(s)  /  "..sub end
        fare = item.row.fare
        r.invite:SetEnabled(index == 1)
    else
        r.place = item.place
        title = item.place
        sub = date("%d %b %H:%M", item.at) .. "   /   " .. item.role .. "   /   " .. item.name
        fare = item.fare
    end
    local service = drive and item.row.service or item.service
    r.icon:SetTexture("Interface\\Icons\\" .. (icons[service] or "INV_Scroll_03"))
    ink(r.title, title)
    ink(r.sub, sub, true)
    ink(r.fare, W.money(fare))
    if style.flat then r.fare:SetText(color(style.accent, W.money(fare))) end
end

local function refreshOffer(d, ride)
    local info = W.services[offering]
    local editable = not d and not ride
    local accent = style.flat and style.accent or gold
    local crafting = offering == "craft"
    local published = crafting and W.publishedBooks()
    local count = 0
    for _ in pairs(W.activeOffers) do count = count+1 end
    offerLabel:SetText(count > 0 and (count .. " listed") or "Service:")
    offerLabel:Show()
    for id,b in pairs(offerButtons) do
        b.wyftSelected = id == offering
        b:SetEnabled((not ride or W.activeOffers[id]~=nil) and id ~= offering)
        b.live:SetShown(W.activeOffers[id] ~= nil)
    end
    local caption = info and "Post " .. info.name or "Choose service"
    style.caption(toggle,d and "Close listing" or caption)
    local portal = offering == "portal"
    local needsCity = portal and not W.canPortal(spec:GetText())
    toggle:SetEnabled(d ~= nil or (editable and info ~= nil and published ~= "" and not needsCity))
    portalButton:SetShown(portal)
    portalLabel:SetShown(portal)
    portalButton:SetEnabled(editable)
    style.caption(portalButton,portal and spec:GetText() ~= "" and spec:GetText() or "Choose city")
    price.hint:SetText(crafting and "Fee per craft (gold)" or "Total gold (0 = free)")
    meeting:SetShown(info ~= nil)
    meeting.title:SetShown(info ~= nil)
    meeting:SetEnabled(editable)
    style.caption(meeting,meetingZone==W.anywhere and W.anywhere or "Location...")
    if not editable then locationMenu:Hide(); serviceMenu:Hide() end
    for _,box in ipairs({spec, price}) do
        local visible = info ~= nil and (box ~= spec or info.hint ~= nil)
        box:SetShown(visible)
        box.hint:SetShown(visible)
        box:SetEnabled(editable and visible)
    end
    if d then
        summary:SetText(color(accent, "Listed: " .. W.location(d) .. "   /   " .. W.money(d.fare)))
        detail:SetText(d.zone==W.anywhere and "Anywhere stays listed across zones. Whisper to agree on a meeting point."
            or ride and "Summon booked. Changing zones closes fixed-location listings."
            or "Select another service to list it too. Close listing removes only this service.")
    elseif not editable then
        summary:SetText("You have an active booking.")
        detail:SetText("Finish or cancel your booking on Browse first.")
    elseif not info then
        summary:SetText("Choose a service above to create a listing.")
        detail:SetText(next(offerButtons) and "Choose a service to set your meeting point and price." or "Only Warlocks and Mages can offer transportation.")
    elseif crafting and published == "" then
        summary:SetText("Select a profession below to enable Post Crafting.")
        detail:SetText("Open your own profession and wait for the saved recipe count.")
    elseif needsCity then
        summary:SetText("Choose a portal destination. Unlearned spells are grayed out.")
        detail:SetText("Meeting point is where you cast the portal. Destination is where it takes the customer.")
    else
        local draft = {service=offering, spec=published or spec:GetText(), zone=meetingZone or GetRealZoneText() or "", spot=landmark}
        local fare = W.price(price:GetText())
        if W.validSpec(offering, draft.spec) and fare then
            summary:SetText(color(accent,"Preview: " .. W.location(draft) .. "   /   " .. W.money(fare)))
        else
            summary:SetText(color(accent, "Selected: " .. info.name) .. "   /   " .. draft.zone ..
                (landmark == "" and "" or " - " .. landmark))
        end
        detail:SetText(meetingZone==W.anywhere and "Anywhere stays listed across zones and appears in every location filter."
            or crafting and "One fee per craft across all listed professions. Customers supply materials."
            or offering == "lock" and "Enter your lockpicking skill and the price for opening one lock."
            or "Check the service and total price before posting. Enter 0 for a free service.")
    end
end

function W.refresh(paging)
    if not win or not win:IsShown() then return end
    if panel=="Orders" then orders:refresh() end
    if panel=="Ride" and localZone and browseZone~=GetRealZoneText() then
        browseZone,browseSpot,page,listOffset,W.dirty = GetRealZoneText(),nil,1,0,true
    end
    network:SetText(panel == "Settings" and "Character settings" or
        W.scopeMissing and color(gold,"Scope unavailable") or
        W.channelID and not W.adFailed and color("a8e47a", "Channel joined") or
        color(gold, W.adFailed and "Send failed" or "Joining channel..."))
    if not W.dirty then
        if not W.profileDirty then return end
        paging = not (panel=="Ride" and filter=="craft" and craftSkill:GetText()~="")
    end
    W.dirty,W.profileDirty = false,false
    local ride, d = W.ride, W.activeOffers[panel == "Ride" and "craft" or offering]
    local browsingCrafts = panel == "Ride" and filter == "craft"
    local grouped = panel == "Ride" and (filter == "travel" or filter == "supplies")
    refine:SetShown(browsingCrafts or grouped)
    refineLabel:SetShown(browsingCrafts or grouped)
    refineLabel:SetText(browsingCrafts and "Profession" or filter == "travel" and "Portal to" or "Service")
    style.caption(refine,browsingCrafts and (W.professions[profession] or "All professions")
        or destination or filter == "travel" and "All cities" or (serviceFilter and W.services[serviceFilter].name or "Any service"))
    if listCraft then
        listCraft:SetShown(browsingCrafts and not ride)
        style.caption(listCraft,d and "Manage listing" or "List professions")
    end
    style.caption(locationFilter,browseZone and ((localZone and "My zone: " or "") .. (browseSpot or browseZone)) or "Any location")
    local preparing = panel == "Drive" and offering == "craft" and not d and not ride
    local settingUp = preparing and (#W.queue == 0 or not showQueue)
    if craftSetup then
        queueToggle:SetShown(preparing and #W.queue > 0)
        style.caption(queueToggle,settingUp and ("Queue (" .. #W.queue .. ")") or "Professions")
        craftSetup:SetShown(settingUp)
    end
    if settingUp then craftSetup:update() end
    if panel == "Ride" or panel=="Orders" then
        local selected = panel=="Orders" and "orders" or filter or "all"
        categoryTitle:SetText(selected == "all" and "All services" or selected == "travel" and "Mage portals" or categories[selected]:GetText())
        for id,b in pairs(categories) do
            b:SetEnabled(id ~= selected)
            b:paint()
        end
    end
    skill:SetShown(panel == "Ride" and filter == "lock")
    skill.hint:SetShown(panel == "Ride" and filter == "lock")
    if craftSkill then
        craftSkill:SetShown(browsingCrafts)
        craftSkill.hint:SetShown(browsingCrafts)
    end
    cancel:SetShown(panel == "Ride" and ride ~= nil)
    local configuring = panel == "Settings"
    viewToggle:SetShown(panel == "Ride")
    style.caption(viewToggle,options.listView and "Card view" or "List view")
    if panel ~= "Ride" then listings:Hide() end
    local editing = design:IsShown()
    local customArt = not editing and design:apply()
    listings.hasArt = customArt
    settings:SetShown(configuring and not picker:IsShown() and not editing)
    for _,widget in ipairs({summary,detail,previous,counter,following,feedback}) do
        widget:SetShown(not configuring and panel~="Orders")
    end
    if configuring or panel=="Orders" then
        for _,r in ipairs(rows) do r:Hide() end
        empty:Hide()
        if settings:IsShown() then settings:refresh() end
        return
    end
    if panel == "Ride" then
        local cap = maximum:GetText()
        local limit = cap == "" and math.huge or W.price(cap)
        local minimum = filter == "lock" and skill:GetText() or browsingCrafts and craftSkill:GetText() or ""
        local validSkill = minimum == "" or minimum:match("^%d+$")
        if not paging then results = W.search(search:GetText(), validSkill and limit or -1, options.fastest, serviceFilter or filter, tonumber(minimum), profession, destination,browseZone,browseSpot,providerMode) end
        local message = #results .. (#results==1 and " available service" or " available services")
        if not validSkill then message = "Enter a numeric minimum skill."
        elseif not limit then message = "Enter a valid maximum, e.g. 1.50."
        elseif #results == 0 then message = "No matches yet. New listings appear automatically." end
        summary:SetText(ride and color(style.flat and style.accent or gold, ride.status .. "   /   " .. ride.row.name .. "   /   " .. W.money(ride.row.fare)) or message)
        detail:SetText(ride and W.location(ride.row) or not browsingCrafts and W.bookingBlock()
            or not browsingCrafts and next(W.activeOffers) and "You can book summons while listed. Close listings to book other services."
            or browsingCrafts and d and
            ("Your active listing: " .. W.location(d)) or filter == "craft" and
            "View opens the profession. Whisper the crafter to arrange items and materials."
            or filter == "travel" and "Choose a portal destination. Location filters where you meet the Mage."
            or filter == "summon" and "Search or pick the location where you want a Warlock to summon you."
            or filter == "supplies" and "Choose food, water or both. The price covers the entire bundle."
            or "Whisper to ask a question, or book a place in the queue. Pay the provider in game.")
    elseif panel == "Drive" then
        results = settingUp and {} or W.queue
        refreshOffer(d,ride)
    else
        results = WyftDB.history
        summary:SetText("Provider: " .. WyftDB.completed .. " completed   /   " .. W.money(WyftDB.total) .. " quoted")
        detail:SetText("Review completed trips or save private notes. Prices are not verified payments.")
    end
    empty:SetShown(#results == 0 and not settingUp)
    if #results == 0 then
        local heading, hint = "No notices posted", "New services appear here as players post them."
        if panel == "History" then
            heading, hint = "Your ledger is empty", "Completed bookings will be recorded here."
        elseif panel == "Drive" then
            heading = next(W.activeOffers) and "No customers waiting" or "No active listing"
            hint = next(W.activeOffers) and "Requests for all your services appear here in arrival order." or
                (offering and "Review your details and click Post " .. W.services[offering].name .. "."
                or "Choose your service at the top of the board.")
        elseif providerMode then
            heading,hint = "No matching providers","Only active offers are shown. Cycle the provider filter to All providers."
        elseif browsingCrafts then
            heading = "No matching crafters"
            hint = d and "Your own listing is managed under Offer." or "Choose another profession or click List professions above."
        elseif filter or search:GetText() ~= "" or maximum:GetText() ~= "" then
            heading, hint = "No matching notices", "Try another service, location or price."
        end
        local drawText = panel=="Ride" and listingInk or ink
        drawText(empty.heading, heading)
        drawText(empty.hint, hint, true)
        empty.icon:SetShown(not options.noIcons)
    end
    local count = panel == "Ride" and (options.listView and 10 or 6) or (options.roomy and 6 or 8)
    local pages = math.max(1, math.ceil(#results / count))
    page = math.min(page, pages)
    if panel == "Ride" then
        for _,r in ipairs(rows) do r:Hide() end
        if options.listView then drawList(listOffset)
        elseif #results == 0 then listings:Hide()
        else listings:draw(results,(page-1)*count+1,options,filter=="craft" and profession or nil,customArt,browsingCrafts and tonumber(craftSkill:GetText())) end
    else
        for i, r in ipairs(rows) do
            local index = (page-1)*count + i
            if i <= count then drawRow(r, results[index], index) else r:Hide() end
        end
    end
    if panel~="Ride" or not options.listView then
        counter:SetText(page .. " / " .. pages)
        previous:SetEnabled(page > 1)
        following:SetEnabled(page < pages)
    end
    feedback:SetText(color(style.flat and style.muted or muted, W.message or "Customize in Options"))
end

local function choose(id)
    W.cancelTradeLink()
    if id=="orders" then return show("Orders") end
    providerMenu:Hide()
    serviceMenu:Hide()
    if professionMenu then professionMenu:Hide() end
    locationMenu:Hide()
    filter,serviceFilter,destination = id,nil,nil
    skill:ClearFocus()
    if craftSkill then craftSkill:ClearFocus() end
    if panel=="Orders" then return show("Ride") end
    reset()
end

local function chooseOffer(id)
    if not W.canOffer(id) or (W.ride and not W.activeOffers[id]) then return end
    locationMenu:Hide()
    showQueue = false
    serviceMenu:Hide()
    offering = id
    spec:ClearFocus()
    spec.hint:SetText(W.services[id].hint or "")
    local d = W.activeOffers[id]
    local saved=WyftDB.lastOffers[id]
    if d then meetingZone,landmark = d.zone,d.spot
    elseif saved and (saved.zone==W.anywhere or saved.origin==GetRealZoneText()) then meetingZone,landmark=saved.zone,saved.spot
    else meetingZone,landmark=nil,"" end
    spec:SetText(d and d.spec or (id~="craft" and saved and saved.spec) or W.services[id].preset or "")
    price:SetText(WyftDB.prices[id] or "1")
    reset()
    if id=="craft" and not d then
        craftSetup:prompt()
        W.captureRecipes()
    end
end

local function minimapButton()
    local b = CreateFrame("Button", nil, Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture("Interface\\AddOns\\Wyft\\Icon")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local function position()
        local angle = WyftDB.minimapAngle or math.rad(225)
        local x, y = math.cos(angle), math.sin(angle)
        local shape = _G.GetMinimapShape -- optional minimap skin integration
        if type(shape)=="function" and shape() == "SQUARE" then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", x * (Minimap:GetWidth()/2 + 5), y * (Minimap:GetHeight()/2 + 5))
    end
    local function drag()
        local x, y = GetCursorPosition()
        local cx, cy = Minimap:GetCenter()
        if not cx or not cy then return end
        local scale = Minimap:GetEffectiveScale()
        WyftDB.minimapAngle = math.atan2(y/scale - cy, x/scale - cx)
        position()
    end
    b:SetScript("OnDragStart", function()
        GameTooltip:Hide()
        b:SetScript("OnUpdate", drag)
    end)
    b:SetScript("OnDragStop", function() b:SetScript("OnUpdate", nil) end)
    b:SetScript("OnHide", function() b:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, mouse)
        GameTooltip:Hide()
        if mouse == "RightButton" then show("Drive")
        elseif win:IsShown() then win:Hide()
        else show("Ride") end
    end)
    b:SetScript("OnEnter", function()
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("Wyft")
        GameTooltip:AddLine("Left-click: Browse / close")
        GameTooltip:AddLine("Right-click: Offer services")
        GameTooltip:AddLine("Drag to move around the minimap")
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return function(command)
        if command == "reset" then WyftDB.minimapAngle = nil end
        if command == "hide" then WyftDB.hideMinimap = true
        elseif command == "show" or command == "reset" then WyftDB.hideMinimap = nil end
        position()
        b:SetShown(not WyftDB.hideMinimap)
    end
end

local function makeWindow()
    WyftDB.display = WyftDB.display or {theme="modern"}
    options = WyftDB.display
    if options.classic then options.theme = "classic" end
    options.classic = nil
    style.scan()
    win = CreateFrame("Frame", "WyftWindow", UIParent)
    win:SetSize(690, 601)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    local moving
    win:SetScript("OnDragStart", function()
        if not options.locked then win:StartMoving(); moving = true end
    end)
    local function stop()
        if moving then rememberWindow(); moving = nil end
    end
    win:SetScript("OnDragStop", stop)
    win:SetScript("OnHide", function() stop(); W.cancelTradeLink() end)
    win:Hide()
    tinsert(UISpecialFrames, "WyftWindow")
    style.background(win)
    board = win:CreateTexture(nil, "BORDER")
    board:SetAllPoints()
    board:SetTexture("Interface\\AddOns\\Wyft\\Board")
    picture = win:CreateTexture(nil,"ARTWORK",nil,1)
    picture:SetPoint("TOPLEFT",18,-209)
    picture:SetSize(654,345)
    shade = win:CreateTexture(nil,"ARTWORK",nil,2)
    shade:SetAllPoints(picture)
    picture:Hide()
    shade:Hide()
    classic = CreateFrame("Frame", nil, win, "BackdropTemplate")
    classic:SetAllPoints()
    classic:SetFrameLevel(win:GetFrameLevel())
    style.classicBackdrop = {
        bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",
        tile=true, tileSize=32, edgeSize=28,
        insets={left=7, right=7, top=7, bottom=7},
    }
    classic:SetBackdrop(style.classicBackdrop)
    local title = label(win, 238, 14, 214, "GameFontNormalLarge")
    title:SetJustifyH("CENTER")
    title:SetText(#W.sections==3 and "Wyft Travel" or "Wyft Service Board")
    network = label(win, 490, 52, 170)
    network:SetJustifyH("RIGHT")
    nativeClose = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    nativeClose:SetPoint("TOPRIGHT", -8, -6)
    flatClose = button(win,650,7,30,"X",function() win:Hide() end)
    for i, name in ipairs({"Ride", "Drive", "History", "Settings"}) do
        local titleText = ({Ride="Browse", Drive="Offer", Settings="Options"})[name] or name
        tabs[name] = button(win, 18 + (i-1)*115, 46, 111, titleText, function() show(name) end)
        tabs[name].wyftSelected = true
    end
end

local function makeSidebar()
    local sections = W.sections
    sidebar = CreateFrame("Frame",nil,win,"BackdropTemplate")
    sidebar:SetPoint("TOPRIGHT",win,"TOPLEFT",0,-46)
    style.sidebar(sidebar,sidebarWidth,#sections)
    local heading = label(sidebar,21,17,145,"GameFontNormalSmall")
    heading:SetText(#sections==3 and "TRANSPORTATION" or "SERVICES")
    for i,tab in ipairs(sections) do
        local id = tab[1]
        local value = id ~= "all" and id or nil
        local b = CreateFrame("Button",nil,sidebar)
        categories[id] = b
        b:SetPoint("TOPLEFT",10,-40-(i-1)*46)
        b:SetSize(sidebarWidth-20,46)
        local bg = fill(b,0,0,0,0)
        local marker = artwork(b,0,0,4)
        marker:SetSize(4,46)
        local icon = artwork(b,9,10,26)
        icon:SetTexture("Interface\\Icons\\"..tab[3])
        icon:SetTexCoord(0.07,0.93,0.07,0.93)
        local text = b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        text:SetWidth(111)
        text:SetWordWrap(false)
        text:SetJustifyH("LEFT")
        style.label(text,"button")
        b:SetFontString(text)
        b:SetText(tab[2])
        function b:paint()
            local active = not self:IsEnabled()
            local tint = style.flat and style.accent or gold
            local r,g,blue = style.rgb(tint)
            marker:SetColorTexture(r,g,blue)
            marker:SetShown(active)
            bg:SetColorTexture(r,g,blue,active and 0.20 or self:IsMouseOver() and 0.10 or 0)
            text:SetTextColor(style.rgb(active and tint or style.fg))
            icon:SetShown(not options.noIcons)
            text:ClearAllPoints()
            text:SetPoint("LEFT",options.noIcons and 10 or 42,0)
        end
        b:SetScript("OnEnter",b.paint)
        b:SetScript("OnLeave",b.paint)
        b:SetScript("OnClick",function() choose(value) end)
    end
    categoryTitle = label(win,22,84,179,"GameFontNormalLarge")
end

local function makeControls()
    makeSidebar()
    offerLabel = label(win,22,85,135,"GameFontNormal")
    local offerX = 160
    for _, id in ipairs(W.categories) do
        local info = W.services[id]
        if W.canOffer(id) then
            offerButtons[id] = button(win, offerX, 79, 99, info.name, function() chooseOffer(id) end)
            local live = artwork(offerButtons[id],4,-2,1)
            live:SetSize(91,2)
            live:SetColorTexture(0.49,0.91,0.39)
            offerButtons[id].live = live
            offerX = offerX + 103
        end
    end
    local function openLocation()
        providerMenu:Hide()
        serviceMenu:Hide()
        if professionMenu then professionMenu:Hide() end
        locationMenu:open()
    end
    local modes = {["All providers"]="Bookmarks",Bookmarks="Rated 4+",["Rated 4+"]="Avoided"}
    providerFilter = button(win,202,79,149,"All providers",function(self)
        providerMenu:Hide()
        providerMode = modes[providerMode or "All providers"]
        style.caption(self,providerMode or "All providers")
        reset()
    end)
    providerFilter:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Private provider filters")
        GameTooltip:AddLine("Click to cycle: all, bookmarks, rated 4+, avoided.",1,1,1,true)
        GameTooltip:AddLine("Right-click a listing to change your preferences.",1,1,1,true)
        GameTooltip:Show()
    end)
    providerFilter:HookScript("OnLeave",function() GameTooltip:Hide() end)
    search = input(22, 164, "Search listings", 160, "", reset)
    locationFilter = button(win,357,79,197,"Any location",openLocation)
    refineLabel = label(win,194,119,130,"GameFontNormalSmall")
    refine = button(win,192,135,132,"Any service",function()
        providerMenu:Hide()
        if filter == "craft" then professionMenu:open() else serviceMenu:open() end
    end)
    if W.services.craft then
        listCraft = button(win,518,162,152,"List professions",function()
            show("Drive")
            chooseOffer("craft")
        end)
        craftSkill = input(330,68,"Min. skill",3,"",reset)
        queueToggle = button(win,178,135,145,"Queue",function() showQueue = not showQueue; reset() end)
    end
    skill = input(220, 100, "Min. skill", 3, "", reset)
    maximum = input(401,77,"Max gold",8,"",reset)
    order = button(win, 482, 135, 188, "Lowest price first", function(self)
        options.fastest = not options.fastest
        style.caption(self,options.fastest and "Shortest queue first" or "Lowest price first")
        reset()
    end)
    local function preview()
        if panel == "Drive" then refreshOffer(W.activeOffers[offering],W.ride) end
    end
    meeting = button(win,22,135,148,"Location...",openLocation)
    meeting.title = label(win,22,119,148,"GameFontNormalSmall")
    meeting.title:SetText("Meeting point")
    spec = input(178, 145, "", 48, "", preview)
    portalLabel = label(win,178,119,145,"GameFontNormalSmall")
    portalLabel:SetText("Destination city")
    portalButton = button(win,178,135,145,"Choose city",function() serviceMenu:open() end)
    price = input(332, 134, "Total gold (0 = free)", 8, "", preview)
    toggle = button(win, 482, 135, 188, "Choose service", function()
        if locationMenu:IsShown() then return W.notice("Choose a location or cancel the picker first.") end
        if W.activeOffers[offering] then W.stop(offering) else W.start(landmark, price:GetText(), offering, spec:GetText(), meetingZone) end
        W.refresh()
    end)
    toggle.wyftPrimary=true
    controls = {Ride={sidebar,categoryTitle,providerFilter,search,locationFilter,maximum,order,skill,craftSkill}, Drive={meeting,meeting.title,price,toggle,spec,offerLabel,portalButton,portalLabel}}
    for _,b in pairs(offerButtons) do table.insert(controls.Drive,b) end
end

local function makePanels()
    if W.makeViewer then W.viewer=W.makeViewer(win,label,button,input,ink,fill) end
    settings = makeSettings()
    orders = W.makeOrders and W.makeOrders(win,label,button,input,ink,fill,function(r)
        profession,providerMode = r.prof,nil
        style.caption(providerFilter,"All providers")
        search:SetText("")
        maximum:SetText("")
        craftSkill:SetText(tostring(r.skill))
        choose("craft")
    end)
    design = makeDesign()
    picker = makePicker()
    locationMenu = makeLocationMenu()
    serviceMenu = makeServiceMenu()
    if W.services.craft then professionMenu = makeProfessionMenu() end
    providerMenu = makeProviderMenu()
    if W.services.craft then craftSetup = makeCraftSetup() end
end

function W.init()
    makeWindow()
    makeControls()
    summary = label(win, 22, 166, 535)
    detail = label(win, 22, 186, 650, "GameFontHighlightSmall")
    cancel = button(win, 566, 162, 104, "Cancel", function() W.cancel(); W.refresh() end)
    for i = 1, 8 do rows[i] = makeRow() end
    listings = W.makeListings(win,label,button,listingInk,action,icons,function() locationFilter:Click() end,scrollList)
    viewToggle = button(win,560,79,110,"List view",function()
        local offset = options.listView and listOffset or (page-1)*6
        options.listView = not options.listView
        listOffset = offset
        page = math.floor(offset/6)+1
        W.dirty = true
        W.refresh(true)
    end)
    empty = CreateFrame("Frame", nil, win)
    empty:SetAllPoints()
    empty.icon = artwork(empty, 321, 312, 48)
    empty.icon:SetTexture("Interface\\Icons\\INV_Scroll_03")
    empty.heading = label(empty, 45, 377, 600, "GameFontNormalLarge")
    empty.hint = label(empty, 45, 406, 600)
    empty.heading:SetJustifyH("CENTER")
    empty.hint:SetJustifyH("CENTER")
    label(win,20,568,68,"GameFontNormalSmall"):SetText("v"..W.version)
    feedback = label(win, 90, 568, 325, "GameFontHighlightSmall")
    previous = button(win, 422, 561, 46, "<", function() changePage(-1) end)
    counter = label(win, 471, 568, 148,"GameFontHighlightSmall")
    counter:SetJustifyH("CENTER")
    following = button(win, 622, 561, 46, ">", function() changePage(1) end)
    SLASH_WYFT1 = "/wyft"
    makePanels()
    makeGrip()
    SlashCmdList.WYFT = function(text)
        local cmd, arg = text:match("^%s*(%S*)%s*(.-)%s*$")
        cmd = cmd:lower()
        if cmd == "minimap" then
            if launcher then launcher(arg == "" and "show" or arg:lower()); reset() end
        elseif cmd == "config" or cmd == "options" then show("Settings")
        elseif not orders and (cmd=="orders" or cmd=="link" or cmd=="craft") then
            W.notice("This command requires Wyft - Crafting & Work Orders.")
        elseif cmd == "orders" then show("Orders")
        elseif cmd == "link" then
            if arg~="" then W.captureLink(arg) end
            local code,count=W.captureRecipes()
            if not code then W.notice("Open your own profession, let it load, then type /wyft link.")
            elseif not win:IsShown() or not craftSetup:IsShown() then W.notice("Saved "..W.professions[code]..": "..count.." recipes.") end
            W.refresh()
        elseif cmd == "craft" then
            show("Drive")
            chooseOffer("craft")
        elseif cmd=="buyer" or cmd=="seller" then
            if #arg>100 or not arg:match("^[%a\128-\255][%a\128-\255%-%s]*$") or arg:find("%c") then
                return W.notice("Use /wyft "..cmd.." Name")
            end
            show("History")
            providerMenu:open({name=arg,role=cmd=="buyer" and "Provider" or "Customer"})
        elseif cmd == "unavoid" then
            if W.avoided(arg) then
                W.setPreference(arg,"avoid",nil)
                providerMenu:Hide()
                W.notice("Avoid removed.")
                reset()
            else W.notice("No matching avoid. Use /wyft unavoid Name or Name-Realm.") end
        elseif cmd == "add" then W.add(arg,offering); show("Drive")
        elseif cmd == "drive" or cmd == "offer" then show("Drive")
        elseif cmd == "history" then show("History")
        elseif cmd == "cancel" then W.cancel()
        elseif cmd == "stop" then W.stop()
        elseif cmd == "" and win:IsShown() then win:Hide()
        else show("Ride") end
    end
    if Minimap then
        launcher = minimapButton()
    end
    applyOptions()
    print(color(gold, "Wyft") .. "   /wyft to browse, /wyft offer to list, /wyft config for options.")
end
