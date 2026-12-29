local _, W = ...
local win, panel, page, rows, results = nil, "Ride", 1, {}, {}
local tabs, controls = {}, {}
local search, maximum, order, spot, price, toggle
local categories, filter, offering, spec, skill = {}, nil, nil, nil, nil
local presets = {food="20", water="20", combo="20"}
local network, summary, detail, feedback, previous, following, counter, cancel
local fastest = false
local teal, gold, muted = "58e2c7", "ffce72", "a5b8c8"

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

local function reset()
    page, W.dirty = 1, true
    W.refresh()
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
    W.connect()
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

local function makeRow(i)
    local r = CreateFrame("Frame", nil, win)
    r:SetSize(654, 41)
    r:SetPoint("TOPLEFT", 18, -207 - (i-1)*43)
    fill(r, 0.075, 0.135, 0.18, i%2 == 0 and 0.65 or 1)
    r.title = label(r, 10, 5, 380)
    r.sub = label(r, 10, 23, 380, "GameFontHighlightSmall")
    r.fare = label(r, 396, 13, 98)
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
            GameTooltip:AddLine(fastest and "Queue first, then price. Ties shuffled." or "Price first, then queue. Ties shuffled.")
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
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
    r.title:SetText(color(teal, title))
    r.sub:SetText(color(muted, sub))
    r.fare:SetText(color(gold, W.money(fare)))
end

function W.refresh(paging)
    if not win or not win:IsShown() then return end
    network:SetText(W.channelID and not W.adFailed and color(teal, "Channel joined") or
        color(gold, W.adFailed and "Send failed" or "Joining channel..."))
    if not W.dirty then return end
    W.dirty = false
    local ride, d = W.ride, W.driver
    for id, b in pairs(categories) do
        local browse = panel == "Ride"
        local allowed = W.services[id] and W.services[id].class == W.class
        b:SetShown(browse or (panel == "Drive" and allowed == true))
        if browse then b:SetEnabled(id ~= (filter or "all"))
        else b:SetEnabled(not d and id ~= offering and #W.queue == 0) end
    end
    local needSpec = panel == "Drive" and offering ~= nil and offering ~= "summon"
    spec:SetShown(needSpec)
    spec.hint:SetShown(needSpec)
    skill:SetShown(panel == "Ride" and filter == "lock")
    skill.hint:SetShown(panel == "Ride" and filter == "lock")
    cancel:SetShown(panel == "Ride" and ride ~= nil)
    if panel == "Ride" then
        local cap = maximum:GetText()
        local limit = cap == "" and math.huge or W.price(cap)
        local minimum = filter == "lock" and skill:GetText() or ""
        local validSkill = minimum == "" or minimum:match("^%d+$")
        if not paging then results = W.search(search:GetText(), validSkill and limit or -1, fastest, filter, tonumber(minimum)) end
        local message = #results .. " matches   /   Exact ties shuffled"
        if not validSkill then message = "Enter the skill required for your lock."
        elseif not limit then message = "Enter a valid maximum, e.g. 1.50."
        elseif #results == 0 then message = "No matches yet. New listings appear automatically." end
        summary:SetText(ride and color(teal, ride.status .. "   /   " .. ride.row.name .. "   /   " .. W.money(ride.row.fare)) or message)
        detail:SetText(ride and W.location(ride.row) or "Price covers the listed service or bundle. Meet and pay the provider in game.")
    elseif panel == "Drive" then
        results = W.queue
        toggle:SetText(d and "Close listing" or "Go online")
        toggle:SetEnabled(offering ~= nil and (d ~= nil or (#results == 0 and not ride)))
        spec:SetEnabled(not d)
        spot:SetEnabled(not d)
        price:SetEnabled(not d)
        summary:SetText(d and color(teal, W.location(d) .. "   /   " .. W.money(d.fare)) or
            (offering and "Offline   /   " .. W.services[offering].name .. "   /   " .. (GetRealZoneText() or "") or "Warlocks, Mages and Rogues can list services."))
        detail:SetText("Serve in order. Done logs the quoted price; X declines. Add a customer with /wyft add Name.")
    else
        results = WyftDB.history
        summary:SetText("Provider: " .. WyftDB.completed .. " completed   /   " .. W.money(WyftDB.total) .. " quoted")
        detail:SetText("Last 100 completions on this character. Prices are not verified payments.")
    end
    local pages = math.max(1, math.ceil(#results / 8))
    page = math.min(page, pages)
    for i, r in ipairs(rows) do
        local index = (page-1)*8 + i
        drawRow(r, results[index], index)
    end
    counter:SetText(page .. " / " .. pages)
    previous:SetEnabled(page > 1)
    following:SetEnabled(page < pages)
    feedback:SetText(color(muted, W.message or "Wyft 0.2.2 alpha   /   Drag the header to move"))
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
    win = CreateFrame("Frame", "WyftWindow", UIParent)
    win:SetSize(690, 601)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:Hide()
    tinsert(UISpecialFrames, "WyftWindow")
    fill(win, 0.027, 0.061, 0.09, 0.98)
    local title = label(win, 20, 14, 400, "GameFontNormalLarge")
    title:SetText(color(teal, "WYFT") .. color(muted, "   /   Player services"))
    network = label(win, 500, 17, 150)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -4)
    for i, name in ipairs({"Ride", "Drive", "History"}) do
        local titleText = ({Ride="Browse", Drive="Offer"})[name] or name
        tabs[name] = button(win, 18 + (i-1)*124, 46, 120, titleText, function() show(name) end)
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
    order = button(win, 482, 102, 188, "Lowest price first", function(self)
        fastest = not fastest
        self:SetText(fastest and "Shortest queue first" or "Lowest price first")
        reset()
    end)
    spot = input(22, 148, "Landmark (optional)", 48, "", nil)
    spec = input(178, 145, offering and W.services[offering].hint or "", 48, presets[offering] or "", nil)
    price = input(332, 134, "Total gold (0 = free)", 8, WyftDB.prices[offering] or "1", nil)
    toggle = button(win, 482, 102, 188, "Go online", function()
        if W.driver then W.stop() else W.start(spot:GetText(), price:GetText(), offering, spec:GetText()) end
        W.refresh()
    end)
    controls = {Ride={search,maximum,order,skill}, Drive={spot,price,toggle,spec}}
    summary = label(win, 22, 166, 535)
    detail = label(win, 22, 186, 650, "GameFontHighlightSmall")
    cancel = button(win, 566, 162, 104, "Cancel", function() W.cancel(); W.refresh() end)
    for i = 1, 8 do rows[i] = makeRow(i) end
    feedback = label(win, 20, 568, 468, "GameFontHighlightSmall")
    previous = button(win, 495, 561, 46, "<", function() changePage(-1) end)
    counter = label(win, 557, 568, 62)
    following = button(win, 622, 561, 46, ">", function() changePage(1) end)
    SLASH_WYFT1 = "/wyft"
    local launcher
    SlashCmdList.WYFT = function(text)
        local cmd, arg = text:match("^%s*(%S*)%s*(.-)%s*$")
        cmd = cmd:lower()
        if cmd == "minimap" then
            if launcher then launcher(arg == "" and "show" or arg:lower()) end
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
        launcher()
    end
    print(color(teal, "Wyft") .. "   /wyft to browse or /wyft offer to list a service.")
end
