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
        if book and book.listed and next(book.recipes) then spec = spec .. code end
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
    if not api or (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
        or (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
        or (api.IsTradeSkillNPC and api.IsTradeSkillNPC()) then return end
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
    local ok, code, recipes, count = pcall(readProfession)
    if not ok or not code then return nil,"Open your own profession window first, or add a recipe manually." end
    local old = WyftDB.books[code]
    WyftDB.books[code] = {recipes=recipes, listed=not old or old.listed}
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
