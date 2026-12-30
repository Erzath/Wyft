local _, W = ...
local style = {}
W.style = style

local labels, buttons, fields, lines = {}, {}, {}, {}
local fonts, chosen, size, flat, match, accent, profile, uiFont, headingFont
local accents = { "Auto", "Class", "Teal", "Blue", "Amber", "Violet" }
local colors = { Teal="59e2c4", Blue="46baff", Amber="ffbe52", Violet="c0a0ff" }

local function rgb(hex)
    return tonumber(hex:sub(1,2),16)/255, tonumber(hex:sub(3,4),16)/255, tonumber(hex:sub(5,6),16)/255
end

local function hex(c, fallback)
    if type(c) ~= "table" then return fallback end
    for _,k in ipairs({"r","g","b"}) do
        if type(c[k]) ~= "number" or not (c[k]>=0 and c[k]<=1) then return fallback end
    end
    return string.format("%02x%02x%02x", math.floor(c.r*255+0.5), math.floor(c.g*255+0.5), math.floor(c.b*255+0.5))
end

local function classColor()
    return hex((CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS or {})[W.class], colors.Blue)
end

-- Optional integration: query the running UI, without reading its saved
-- variables. Older versions may not expose both font accessors.
local function readFont(getter)
    if type(getter) == "function" then
        local ok, path = pcall(getter)
        if ok and type(path) == "string" and path ~= "" then return path end
    end
end

-- Read registered fonts by name. Never store media paths in saved variables
-- or modify the shared font objects used by other addons.
function style.scan()
    fonts = {}
    local media = LibStub and LibStub:GetLibrary("LibSharedMedia-3.0", true)
    if media then
        for _, name in ipairs(media:List("font")) do
            local path = media:Fetch("font", name, true)
            if type(path) == "string" and path ~= "" then fonts[name] = path end
        end
    end
end

local function fontPath(id)
    if id == "ui" then return GameFontNormal:GetFont() end
    if id == "standard" then return STANDARD_TEXT_FONT end
    if id == "narrow" then return "Fonts\\ARIALN.TTF" end
    if id then return fonts[id:sub(5)] end
    if match then return uiFont or fonts.Naowh or GameFontNormal:GetFont() end
    if flat then return fonts["PT Sans"] or "Fonts\\ARIALN.TTF" end
end

function style.fonts(query)
    local list = {}
    local function add(id, name)
        if name:lower():find(query:lower(), 1, true) then
            list[#list+1] = {id=id, name=name, path=fontPath(id)}
        end
    end
    add(nil, "Automatic")
    add("ui", "Game UI")
    add("standard", "Standard game font")
    add("narrow", "Arial Narrow")
    local names = {}
    for name in pairs(fonts) do names[#names+1] = name end
    table.sort(names)
    for _, name in ipairs(names) do add("lsm:"..name, name) end
    return list
end

function style.fontName(id)
    if not id then
        if match and uiFont then return "Auto: NaowhForever" end
        if match then return fonts.Naowh and "Auto: Naowh" or "Auto: Game UI" end
        if flat then return fonts["PT Sans"] and "Auto: PT Sans" or "Auto: Arial Narrow" end
        return "Automatic"
    end
    if id == "ui" then return "Game UI" end
    if id == "standard" then return "Standard game font" end
    if id == "narrow" then return "Arial Narrow" end
    return fontPath(id) and id:sub(5) or "Unavailable - Game UI"
end

local function setFont(text, path, height, flags)
    if path then
        local ok, loaded = pcall(text.SetFont, text, path, height, flags or "")
        if ok and loaded then return end
    end
    text:SetFont(GameFontNormal:GetFont(), height, "")
end

function style.preview(text, path)
    setFont(text, path or GameFontNormal:GetFont(), size, "")
end

function style.label(text, role)
    local path, height, flags = text:GetFont()
    local r,g,b = text:GetTextColor()
    labels[#labels+1] = {text=text, path=path, height=height or 12, flags=flags, role=role, r=r, g=g, b=b}
end

local function slab(parent, layer, inset)
    local t = parent:CreateTexture(nil, layer)
    t:SetPoint("TOPLEFT", inset, -inset)
    t:SetPoint("BOTTOMRIGHT", -inset, inset)
    return t
end

function style.background(win)
    style.base = slab(win, "BACKGROUND", 0)
    style.surface = slab(win, "BORDER", 1)
    style.header = win:CreateTexture(nil, "ARTWORK")
    style.header:SetPoint("TOPLEFT", 1, -1)
    style.header:SetSize(688, 38)
    style.rule = win:CreateTexture(nil, "ARTWORK")
    style.rule:SetPoint("TOPLEFT", 1, -39)
    style.rule:SetSize(688, 2)
end

function style.line(t)
    lines[#lines+1] = t
end

-- Draw flat controls above the native skins. The original buttons still
-- own focus, input and click handling when switching themes.
local function paint(b)
    local face = b.wyftFace
    local enabled = b:IsEnabled()
    local active = b.wyftSelected and not enabled
    local hover = enabled and b:IsMouseOver()
    if active or hover then
        local r,g,blue = rgb(accent)
        face.edge:SetColorTexture(r,g,blue)
        local tint = active and 0.26 or 0.16
        face.bg:SetColorTexture(0.06+r*tint,0.07+g*tint,0.08+blue*tint)
    else
        face.edge:SetColorTexture(0.035,0.04,0.05)
        if match then face.bg:SetColorTexture(rgb(hex(profile.line,"29292b")))
        else face.bg:SetColorTexture(0.14,0.20,0.27) end
    end
    if active or hover then face.text:SetTextColor(rgb(accent))
    elseif enabled then face.text:SetTextColor(rgb(style.fg))
    else face.text:SetTextColor(0.58,0.62,0.66) end
end

function style.button(b, width)
    local f = CreateFrame("Frame", nil, b)
    f:SetAllPoints()
    f:EnableMouse(false)
    f.edge = slab(f, "BACKGROUND", 0)
    f.bg = slab(f, "BORDER", 1)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("CENTER")
    f.text:SetWidth(width-6)
    f.text:SetWordWrap(false)
    b.wyftFace = f
    buttons[#buttons+1] = b
    local function update()
        if flat then paint(b) end
    end
    for _, event in ipairs({"OnEnable","OnDisable","OnEnter","OnLeave","OnShow"}) do
        b:HookScript(event, update)
    end
    local caption = b:GetFontString()
    if caption then style.label(caption, "button") end
end

function style.caption(b, value)
    b:SetText(value)
    b.wyftFace.text:SetText(value)
end

function style.field(box)
    style.label(box, "input")
    local textures = {}
    for _,r in ipairs({box:GetRegions()}) do
        if r:IsObjectType("Texture") then textures[r] = r:GetAlpha() end
    end
    local bg = slab(box,"BACKGROUND",-2)
    bg:SetColorTexture(0.035,0.045,0.055)
    fields[box] = {textures=textures, bg=bg}
end

function style.cycleAccent(options)
    for i,name in ipairs(accents) do
        if name == (options.accent or "Auto") then
            options.accent = accents[i % #accents+1]
            return
        end
    end
end

function style.apply(options)
    match = options.theme == "match"
    flat = match or options.theme == "modern"
    local ui = match and type(NaowhForever) == "table" and NaowhForever or {}
    profile = type(ui.THEME) == "table" and ui.THEME or {}
    uiFont, headingFont = readFont(ui.UIFontPath), readFont(ui.HeadingFontPath)
    size = 13 + (options.fontDelta or 0)
    chosen = fontPath(options.font)
    accent = colors[options.accent] or (options.accent == "Class" and classColor())
        or (match and hex(profile.accent,fonts.Naowh and colors.Blue or classColor())) or colors.Teal
    style.accent = accent
    style.flat = flat
    style.fg = hex(profile.fg,"f1f5fc")
    style.muted = hex(profile.muted,"b5c2ce")
    style.base:SetColorTexture(0.035,0.04,0.05)
    style.surface:SetShown(flat)
    style.rule:SetShown(flat)
    style.header:SetShown(flat)
    style.rule:SetColorTexture(rgb(accent))
    if match then
        style.surface:SetColorTexture(rgb(hex(profile.bg,"161617")))
        style.header:SetColorTexture(rgb(hex(profile.panel,"212124")))
    else
        style.surface:SetColorTexture(0.065,0.09,0.13)
        style.header:SetColorTexture(0.095,0.14,0.19)
    end
    for _,e in ipairs(labels) do
        local height, path = size, chosen or e.path
        if e.role:find("Large") then
            height = size+4
            if not options.font then path = headingFont or path end
        elseif e.role:find("Small") then height = size-2
        elseif e.role == "button" then height = math.min(size,13) end
        if not flat and not options.font and not options.fontDelta then height = e.height end
        setFont(e.text, path, height, options.outline and "OUTLINE" or (not flat and e.flags or ""))
        if e.role ~= "button" and e.role ~= "input" then
            if flat and e.role:find("Normal") then e.text:SetTextColor(rgb(accent))
            elseif flat then e.text:SetTextColor(rgb(style.fg))
            else e.text:SetTextColor(e.r,e.g,e.b) end
        end
    end
    for _,b in ipairs(buttons) do
        local f = b.wyftFace
        f:SetShown(flat)
        if flat then
            setFont(f.text, chosen or GameFontNormal:GetFont(), math.min(size,13), options.outline and "OUTLINE" or "")
            paint(b)
        end
    end
    for _,field in pairs(fields) do
        field.bg:SetShown(flat)
        for t,alpha in pairs(field.textures) do t:SetAlpha(flat and 0 or alpha) end
    end
    for _,t in ipairs(lines) do
        if flat then t:SetColorTexture(rgb(hex(profile.line,"343f4c")))
        else t:SetColorTexture(0.48,0.30,0.12,0.55) end
    end
end
