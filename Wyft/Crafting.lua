local _, W = ...

-- Stable, one-byte profession keys keep public advertisements small.
W.professionOrder = "abcefglmt"
W.professions = {
    a="Alchemy", b="Blacksmithing", c="Cooking", e="Enchanting", f="First Aid",
    g="Engineering", l="Leatherworking", m="Mining", t="Tailoring",
}
local skillLines = {
    [171]="a", [164]="b", [185]="c", [333]="e", [129]="f", [202]="g",
    [165]="l", [186]="m", [197]="t",
}

-- Only share ranks for the professions included in this listing.
function W.skillSummary(row)
    if row.service ~= "craft" or not GetProfessions or not GetProfessionInfo then return "-" end
    local entries = {}
    for _,slot in pairs({GetProfessions()}) do
        local _,_,rank,cap,_,_,line = GetProfessionInfo(slot)
        local code = skillLines[line]
        if code and row.spec:find(code,1,true) and rank and cap and cap > 0 then
            entries[#entries+1] = code .. rank .. "/" .. cap
        end
    end
    return #entries > 0 and table.concat(entries,",") or "-"
end

-- Forever chat links use trade:Player-<realm>-<id>:<spell>:<skill line>.
-- Keep the payload only. Never pass received chat markup to SetItemRef.
function W.tradeCode(payload, owner)
    if type(payload) ~= "string" or #payload > 64 then return end
    local guid,spell,line = payload:match("^trade:(Player%-%d+%-%x+):(%d+):(%d+)$")
    if not guid or (owner and owner:lower() ~= guid:lower()) or #spell > 8 or tonumber(spell)==0 then return end
    return skillLines[tonumber(line)]
end

function W.openTrade(row,code)
    local payload = row.links and row.links[code]
    if not payload or W.tradeCode(payload) ~= code then return false end
    local link = "|cffffd000|H" .. payload .. "|h[" .. W.professions[code] .. "]|h|r"
    -- Also give the user a normal chat hyperlink if the game needs another click.
    print("|cff51e1c1Wyft:|r " .. row.name .. " " .. link)
    if not SetItemRef then return false end
    local ok = pcall(SetItemRef,payload,link,"LeftButton",DEFAULT_CHAT_FRAME)
    return ok
end

local function ownBook(api)
    return api and not (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
        and not (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
        and not (api.IsTradeSkillGuildMember and api.IsTradeSkillGuildMember())
        and not (api.IsNPCCrafting and api.IsNPCCrafting())
        and not (api.IsTradeSkillNPC and api.IsTradeSkillNPC())
        and (not api.IsTradeSkillReady or api.IsTradeSkillReady())
end

local function currentLink()
    local api = C_TradeSkillUI
    if not ownBook(api) or not api.GetTradeSkillListLink then return end
    if api.CanTradeSkillListLink and not api.CanTradeSkillListLink() then return end
    return api.GetTradeSkillListLink()
end

function W.captureLink(link)
    if not WyftDB or not WyftDB.books then return end
    if not link then
        local ok,value = pcall(currentLink)
        if not ok then return end
        link = value
    end
    if type(link) ~= "string" then return end
    local payload = link:match("|H(trade:[^|]+)|h") or link
    local guid = UnitGUID("player")
    local code = guid and W.tradeCode(payload,guid)
    if not code then return end
    local book = WyftDB.books[code] or {recipes={},listed=false}
    if book.link ~= payload then
        book.link = payload
        WyftDB.books[code] = book
        W.dirty = true
        if W.driver and W.driver.service == "craft" and W.driver.spec:find(code,1,true) then
            W.sendTradeLink(code)
        end
    end
    return code
end

function W.hasBook(book)
    return book and (book.link or next(book.recipes)) ~= nil
end

function W.tradePackets(spec)
    local links = {}
    for code in spec:gmatch(".") do
        local book = WyftDB.books[code]
        if book and book.link and W.tradeCode(book.link,UnitGUID("player")) == code then
            links[#links+1] = book.link
        end
    end
    return links
end

function W.validProfessions(spec)
    if #spec == 0 or #spec > #W.professionOrder then return false end
    local seen = {}
    for code in spec:gmatch(".") do
        if not W.professions[code] or seen[code] then return false end
        seen[code] = true
    end
    return true
end

function W.professionNames(spec)
    local names = {}
    for code in spec:gmatch(".") do names[#names+1] = W.professions[code] end
    return table.concat(names,", ")
end

function W.publishedBooks()
    local spec = ""
    for code in W.professionOrder:gmatch(".") do
        local book = WyftDB.books[code]
        if W.hasBook(book) and book.listed then spec = spec .. code end
    end
    return spec
end

function W.recipeName(text)
    return type(text) == "string" and #text <= 70 and text:find("%S") ~= nil
        and not text:find("[%c|]")
end

function W.editRecipe(code, name, remove)
    if W.driver or not W.professions[code] or not W.recipeName(name) then return false end
    local book = WyftDB.books[code] or {recipes={},listed=true}
    WyftDB.books[code] = book
    if remove then book.recipes[name] = nil else book.recipes[name] = true end
    return true
end

local function readProfession()
    local api = C_TradeSkillUI
    if not ownBook(api) then return end
    local info = api.GetBaseProfessionInfo()
    local code = info and skillLines[info.professionID]
    if not code then return end
    local recipes, count = {}, 0
    for _,id in ipairs(api.GetAllRecipeIDs() or {}) do
        local recipe = api.GetRecipeInfo(id)
        if not recipe then return end -- still loading; don't replace a saved book
        if recipe.learned and W.recipeName(recipe.name) and not recipes[recipe.name] then
            recipes[recipe.name], count = true, count+1
        end
    end
    if count > 0 then return code, recipes, count end
end

function W.importProfession()
    if W.driver then return nil,"Close your listing before importing recipes." end
    local linked = W.captureLink()
    local ok, code, recipes, count = pcall(readProfession)
    if linked and (not ok or not code) then
        WyftDB.books[linked].listed = true
        return linked,"Saved " .. W.professions[linked] .. " profession link."
    end
    if not ok or not code then return nil,"Open your own profession window first, or add a recipe manually." end
    local old = WyftDB.books[code]
    WyftDB.books[code] = {recipes=recipes, listed=true, link=old and old.link}
    return code, "Imported " .. count .. " learned recipes for " .. W.professions[code] .. "."
end

-- Three results fit in a single addon whisper even with 70-byte names.
function W.recipePage(code, query, page)
    local book = WyftDB.books[code]
    local results = {}
    query = query:lower()
    for name in pairs(book and book.recipes or {}) do
        if name:lower():find(query,1,true) then results[#results+1] = name end
    end
    table.sort(results)
    local pages = math.max(1,math.ceil(#results/3))
    local first = (math.min(page,pages)-1)*3+1
    local names = {}
    for i=first, math.min(first+2,#results) do names[#names+1]=results[i] end
    return names,pages
end

function W.craftOrder(row,code,name)
    if not W.professions[code] or not row.spec:find(code,1,true) or not W.recipeName(name) then return end
    local order = {}
    for k,v in pairs(row) do order[k]=v end
    order.profession,order.recipe = code,name
    return order
end
