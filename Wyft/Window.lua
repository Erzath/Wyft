local _, W = ...
local win, panel, page, rows, results = nil, "Ride", 1, {}, {}
local tabs, controls = {}, {}
local search, maximum, order, spot, price, toggle
local categories, filter, offering, spec, skill = {}, nil, nil, nil, nil
local presets = {food="20", water="20", combo="20"}
local network, summary, detail, feedback, previous, following, counter, cancel
local options, settings, launcher, board, classic, empty, layoutRow
local categoryOrder = {"all", unpack(W.categories)}
local gold, muted = "ffcf57", "f5deb1"
local icons = {
    summon="Spell_Shadow_Twilight", portal="Spell_Arcane_PortalStormWind",
    food="INV_Misc_Food_73CinnamonRoll", water="INV_Drink_18",
    combo="INV_Misc_Food_01", lock="Spell_Nature_MoonKey",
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
    local shade = options.classic and (secondary and "ebd7ad" or gold)
        or (secondary and "4f2b13" or "301707")
    text:SetShadowOffset(0, options.classic and -1 or 0)
    text:SetText(color(shade, value))
end

local function placeWindow()
    local scale = options.scale or 100
    -- Keep the bottom controls reachable even on a small UI canvas.
    local fit = math.min(UIParent:GetWidth()/690, UIParent:GetHeight()/601)
    win:SetScale(math.min(fit, scale/100))
    win:ClearAllPoints()
    win:SetPoint("CENTER", UIParent, "CENTER", options.x or 0, options.y or 0)
end

local function rememberWindow()
    win:StopMovingOrSizing()
    local x,y = win:GetCenter()
    if not x then return end
    options.x = x - UIParent:GetWidth() / (2 * win:GetScale())
    options.y = y - UIParent:GetHeight() / (2 * win:GetScale())
end

local function reset()
    page, W.dirty = 1, true
    W.refresh()
end

local function applyOptions()
    board:SetShown(not options.classic)
    classic:SetShown(options.classic == true)
    placeWindow()
    for i,r in ipairs(rows) do layoutRow(r, i) end
    if launcher then launcher() end
    order:SetText(options.fastest and "Shortest queue first" or "Lowest price first")
    reset()
end

local function makeSettings()
    local f = CreateFrame("Frame", nil, win)
    f:SetAllPoints()
    f:Hide()
    local town = button(f, 22, 79, 156, "Town board", function()
        options.classic = false
        applyOptions()
    end)
    local dark = button(f, 184, 79, 156, "Classic", function()
        options.classic = true
        applyOptions()
    end)
    button(f, 511, 79, 155, "Restore defaults", function()
        options = {}
        WyftDB.display = options
        WyftDB.hideMinimap, WyftDB.minimapAngle = nil, nil
        applyOptions()
    end)
    local preview = label(f, 25, 130, 630, "GameFontNormalLarge")
    label(f, 25, 165, 630):SetText("Changes apply immediately and are saved for this character.")
    label(f, 25, 184, 630, "GameFontHighlightSmall"):SetText("Restoring defaults keeps your service prices, bookings and history.")
    local function setting(i, title, help)
        local y = 216 + (i-1)*55
        local heading = label(f, 38, y+4, 365)
        local hint = label(f, 38, y+23, 365, "GameFontHighlightSmall")
        if i > 1 then
            local rule = f:CreateTexture(nil, "BACKGROUND")
            rule:SetPoint("TOPLEFT", 35, -y+5)
            rule:SetSize(620, 1)
            rule:SetColorTexture(0.48, 0.30, 0.12, 0.55)
        end
        return function()
            ink(heading, title)
            ink(hint, help, true)
        end, y+7
    end
    local scaleText, y = setting(1, "Window size", "Adjust the board in steps of 5%.")
    local function resize(delta)
        options.scale = math.min(120, math.max(75, (options.scale or 100)+delta))
        applyOptions()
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
        entries[i] = function() draw(); control:SetText(value()) end
    end
    option(2, "Listing spacing", "Use six taller rows or eight compact rows.",
        function() return options.roomy and "Roomy (6)" or "Compact (8)" end,
        function() options.roomy = not options.roomy end)
    option(3, "Service icons", "Show a spell or item next to each listing.",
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
    button(f, 363, 563, 145, "Center window", function()
        options.x, options.y = nil, nil
        placeWindow()
    end)
    button(f, 516, 563, 145, "Reset minimap", function()
        if launcher then launcher("reset"); reset() end
    end)
    function f:refresh()
        town:SetEnabled(options.classic == true)
        dark:SetEnabled(not options.classic)
        preview:SetText(options.classic and "Classic  -  Dark dialog and gold lettering" or "Town board  -  Oak frame and parchment")
        scaleText()
        smaller:SetEnabled((options.scale or 100) > 75)
        larger:SetEnabled((options.scale or 100) < 120 and win:GetScale() >= (options.scale or 100)/100 - 0.001)
        ink(scaleValue, math.floor(win:GetScale()*100+0.5) .. "%")
        for _,draw in pairs(entries) do draw() end
    end
    return f
end

local function input(x, width, title, length, value, changed)
    local hint = label(win, x, 119, width, "GameFontNormalSmall")
    hint:SetText(title)
    local box = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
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

local function show(tab)
    panel = tab
    win:Show()
    for name, b in pairs(tabs) do b:SetEnabled(name ~= panel) end
    for name, group in pairs(controls) do
        for _, widget in ipairs(group) do
            widget:SetShown(name == panel)
            if widget.hint then
                widget.hint:SetShown(name == panel)
                widget:ClearFocus()
            end
        end
    end
    reset()
    if panel ~= "Settings" then W.connect() end
end

local function changePage(delta)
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
    if panel == "Ride" then W.book(item)
    elseif panel == "Drive" then
        if n == 1 then W.invite(item) else W.resolve(item, n == 2) end
    end
    W.refresh()
end

local function makeRow()
    local r = CreateFrame("Frame", nil, win)
    r.stripe = fill(r, 0.2, 0.09, 0.02, 0)
    r.icon = artwork(r, 10, 5, 30)
    r.title = label(r, 48, 5, 340)
    r.sub = label(r, 48, 23, 340, "GameFontHighlightSmall")
    r.fare = label(r, 392, 13, 92)
    r.invite = button(r, 486, 8, 62, "Invite", function() action(r, 1) end)
    r.done = button(r, 548, 8, 60, "Done", function() action(r, 2) end)
    r.drop = button(r, 608, 8, 38, "X", function() action(r, 3) end)
    r.book = button(r, 548, 8, 98, "Book", function() action(r, 1) end)
    local function remember() r.pressed = r.item end
    for _, b in ipairs({r.invite, r.done, r.drop, r.book}) do
        b:SetScript("OnMouseDown", remember)
    end
    r:EnableMouse(true)
    r:SetScript("OnEnter", function()
        if not r.item then return end
        GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
        GameTooltip:SetText(r.item.name)
        GameTooltip:AddLine(r.place, 1, 1, 1, true)
        if panel == "Ride" then
            GameTooltip:AddLine(options.fastest and "Queue first, then price. Ties shuffled." or "Price first, then queue. Ties shuffled.")
        end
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
    r.stripe:SetColorTexture(options.classic and 0.9 or 0.2, 0.22, 0.04, i%2 == 0 and 0.10 or 0)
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
    move(r.book, 538, 8)
end

local function drawRow(r, item, index)
    r.item = item
    r:SetShown(item ~= nil)
    if not item then return end
    local drive = panel == "Drive"
    r.invite:SetShown(drive)
    r.done:SetShown(drive)
    r.drop:SetShown(drive)
    r.book:SetShown(panel == "Ride")
    local title, sub, fare
    if drive then
        r.place = W.location(item.row)
        title = "#" .. index .. "   " .. item.name
        local group = W.services[item.row.service].group
        r.invite:SetText(group and "Invite" or "Ready")
        local status = group and "Invite requested" or "Ready to trade"
        sub = (item.accepted and status or "Waiting") .. (item.manual and " (manual)" or "") .. "   /   " .. r.place
        fare = item.row.fare
        r.invite:SetEnabled(index == 1)
    elseif panel == "Ride" then
        r.place = W.location(item)
        title = r.place
        sub = item.name .. "   /   " .. (item.waiting == 0 and "No queue" or item.waiting .. " waiting")
        fare = item.fare
        r.book:SetEnabled(not W.ride and not W.driver and #W.queue == 0)
    else
        r.place = item.place
        title = item.service and item.place or "Summon  /  " .. item.place
        sub = date("%d %b %H:%M", item.at) .. "   /   " .. item.role .. "   /   " .. item.name
        fare = item.fare
    end
    local service = drive and item.row.service or item.service
    r.icon:SetTexture("Interface\\Icons\\" .. icons[service or "summon"])
    ink(r.title, title)
    ink(r.sub, sub, true)
    ink(r.fare, W.money(fare))
end

function W.refresh(paging)
    if not win or not win:IsShown() then return end
    network:SetText(panel == "Settings" and "Character settings" or
        W.channelID and not W.adFailed and color("a8e47a", "Channel joined") or
        color(gold, W.adFailed and "Send failed" or "Joining channel..."))
    if not W.dirty then return end
    W.dirty = false
    local ride, d = W.ride, W.driver
    local nextX = 18
    for _,id in ipairs(categoryOrder) do
        local b = categories[id]
        local browse = panel == "Ride"
        local allowed = W.services[id] and W.services[id].class == W.class
        local visible = browse or (panel == "Drive" and allowed == true)
        b:SetShown(visible)
        if visible then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", nextX, -79)
            nextX = nextX + (id == "all" and 61 or 99)
        end
        if browse then b:SetEnabled(id ~= (filter or "all"))
        else b:SetEnabled(not d and id ~= offering and #W.queue == 0) end
    end
    local needSpec = panel == "Drive" and offering ~= nil and offering ~= "summon"
    spec:SetShown(needSpec)
    spec.hint:SetShown(needSpec)
    skill:SetShown(panel == "Ride" and filter == "lock")
    skill.hint:SetShown(panel == "Ride" and filter == "lock")
    cancel:SetShown(panel == "Ride" and ride ~= nil)
    local configuring = panel == "Settings"
    settings:SetShown(configuring)
    for _,widget in ipairs({summary,detail,previous,counter,following,feedback}) do
        widget:SetShown(not configuring)
    end
    if configuring then
        for _,r in ipairs(rows) do r:Hide() end
        empty:Hide()
        settings:refresh()
        return
    end
    if panel == "Ride" then
        local cap = maximum:GetText()
        local limit = cap == "" and math.huge or W.price(cap)
        local minimum = filter == "lock" and skill:GetText() or ""
        local validSkill = minimum == "" or minimum:match("^%d+$")
        if not paging then results = W.search(search:GetText(), validSkill and limit or -1, options.fastest, filter, tonumber(minimum)) end
        local message = #results .. " matches   /   Exact ties shuffled"
        if not validSkill then message = "Enter the skill required for your lock."
        elseif not limit then message = "Enter a valid maximum, e.g. 1.50."
        elseif #results == 0 then message = "No matches yet. New listings appear automatically." end
        summary:SetText(ride and color(gold, ride.status .. "   /   " .. ride.row.name .. "   /   " .. W.money(ride.row.fare)) or message)
        detail:SetText(ride and W.location(ride.row) or "Price covers the listed service or bundle. Meet and pay the provider in game.")
    elseif panel == "Drive" then
        results = W.queue
        toggle:SetText(d and "Close listing" or "Go online")
        toggle:SetEnabled(offering ~= nil and (d ~= nil or (#results == 0 and not ride)))
        spec:SetEnabled(not d)
        spot:SetEnabled(not d)
        price:SetEnabled(not d)
        summary:SetText(d and color(gold, W.location(d) .. "   /   " .. W.money(d.fare)) or
            (offering and "Offline   /   " .. W.services[offering].name .. "   /   " .. (GetRealZoneText() or "") or "Warlocks, Mages and Rogues can list services."))
        detail:SetText("Serve in order. Done logs the quoted price; X declines. Add a customer with /wyft add Name.")
    else
        results = WyftDB.history
        summary:SetText("Provider: " .. WyftDB.completed .. " completed   /   " .. W.money(WyftDB.total) .. " quoted")
        detail:SetText("Last 100 completions on this character. Prices are not verified payments.")
    end
    empty:SetShown(#results == 0)
    if #results == 0 then
        local heading, hint = "No notices posted", "New services appear here as players post them."
        if panel == "History" then
            heading, hint = "Your ledger is empty", "Completed bookings will be recorded here."
        elseif panel == "Drive" then
            heading = "No customers waiting"
            hint = d and "New requests will appear here." or
                (offering and "Choose a service and go online to post a notice." or "Visit Browse to find a service.")
        elseif filter or search:GetText() ~= "" or maximum:GetText() ~= "" then
            heading, hint = "No matching notices", "Try another service, location or price."
        end
        ink(empty.heading, heading)
        ink(empty.hint, hint, true)
        empty.icon:SetShown(not options.noIcons)
    end
    local count = options.roomy and 6 or 8
    local pages = math.max(1, math.ceil(#results / count))
    page = math.min(page, pages)
    for i, r in ipairs(rows) do
        local index = (page-1)*count + i
        if i <= count then drawRow(r, results[index], index) else r:Hide() end
    end
    counter:SetText(page .. " / " .. pages)
    previous:SetEnabled(page > 1)
    following:SetEnabled(page < pages)
    feedback:SetText(color(muted, W.message or "Wyft 0.3.0 alpha   /   Customize your board in Options"))
end

local function choose(id)
    if panel == "Ride" then
        filter = id
        if id == "all" then filter = nil end
        skill:ClearFocus()
    else
        offering = id
        spec:ClearFocus()
        spec.hint:SetText(W.services[id].hint or "")
        spec:SetText(presets[id] or "")
        price:SetText(WyftDB.prices[id] or "1")
    end
    reset()
end

local function minimapButton()
    local b = CreateFrame("Button", "WyftMinimapButton", Minimap)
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
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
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

function W.init()
    WyftDB.display = WyftDB.display or {}
    options = WyftDB.display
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
    win:SetScript("OnHide", stop)
    win:Hide()
    tinsert(UISpecialFrames, "WyftWindow")
    fill(win, 0.12, 0.075, 0.035)
    board = win:CreateTexture(nil, "BORDER")
    board:SetAllPoints()
    board:SetTexture("Interface\\AddOns\\Wyft\\Board")
    classic = CreateFrame("Frame", nil, win, "BackdropTemplate")
    classic:SetAllPoints()
    classic:SetFrameLevel(win:GetFrameLevel())
    classic:SetBackdrop({
        bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",
        tile=true, tileSize=32, edgeSize=28,
        insets={left=7, right=7, top=7, bottom=7},
    })
    local title = label(win, 225, 14, 240, "GameFontNormalLarge")
    title:SetJustifyH("CENTER")
    title:SetText("Wyft Service Board")
    network = label(win, 490, 52, 170)
    network:SetJustifyH("RIGHT")
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -8, -6)
    for i, name in ipairs({"Ride", "Drive", "History", "Settings"}) do
        local titleText = ({Ride="Browse", Drive="Offer", Settings="Options"})[name] or name
        tabs[name] = button(win, 18 + (i-1)*115, 46, 111, titleText, function() show(name) end)
    end
    categories.all = button(win, 18, 79, 60, "All", function() choose("all") end)
    for i, id in ipairs(W.categories) do
        local info = W.services[id]
        if not offering and info.class == W.class then offering = id end
        categories[id] = button(win, 79 + (i-1)*99, 79, 98, info.name, function() choose(id) end)
    end
    search = input(22, 190, "Service, city or landmark", 80, "", reset)
    skill = input(220, 100, "Min. skill", 3, "", reset)
    maximum = input(332, 134, "Max gold (optional)", 8, "", reset)
    order = button(win, 482, 135, 188, "Lowest price first", function(self)
        options.fastest = not options.fastest
        self:SetText(options.fastest and "Shortest queue first" or "Lowest price first")
        reset()
    end)
    spot = input(22, 148, "Landmark (optional)", 48, "", nil)
    spec = input(178, 145, offering and W.services[offering].hint or "", 48, presets[offering] or "", nil)
    price = input(332, 134, "Total gold (0 = free)", 8, WyftDB.prices[offering] or "1", nil)
    toggle = button(win, 482, 135, 188, "Go online", function()
        if W.driver then W.stop() else W.start(spot:GetText(), price:GetText(), offering, spec:GetText()) end
        W.refresh()
    end)
    controls = {Ride={search,maximum,order,skill}, Drive={spot,price,toggle,spec}}
    summary = label(win, 22, 166, 535)
    detail = label(win, 22, 186, 650, "GameFontHighlightSmall")
    cancel = button(win, 566, 162, 104, "Cancel", function() W.cancel(); W.refresh() end)
    for i = 1, 8 do rows[i] = makeRow() end
    empty = CreateFrame("Frame", nil, win)
    empty:SetAllPoints()
    empty.icon = artwork(empty, 321, 312, 48)
    empty.icon:SetTexture("Interface\\Icons\\INV_Scroll_03")
    empty.heading = label(empty, 45, 377, 600, "GameFontNormalLarge")
    empty.hint = label(empty, 45, 406, 600)
    empty.heading:SetJustifyH("CENTER")
    empty.hint:SetJustifyH("CENTER")
    feedback = label(win, 20, 568, 468, "GameFontHighlightSmall")
    previous = button(win, 495, 561, 46, "<", function() changePage(-1) end)
    counter = label(win, 557, 568, 62)
    following = button(win, 622, 561, 46, ">", function() changePage(1) end)
    SLASH_WYFT1 = "/wyft"
    settings = makeSettings()
    SlashCmdList.WYFT = function(text)
        local cmd, arg = text:match("^%s*(%S*)%s*(.-)%s*$")
        cmd = cmd:lower()
        if cmd == "minimap" then
            if launcher then launcher(arg == "" and "show" or arg:lower()); reset() end
        elseif cmd == "config" or cmd == "options" then show("Settings")
        elseif cmd == "add" then W.add(arg); show("Drive")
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
