local _, W = ...

W.services = {
    summon = {name="Summon", class="WARLOCK", group=true},
    portal = {name="Portal", class="MAGE", category="travel", group=true},
    food = {name="Food", class="MAGE", category="supplies", hint="Quantity (e.g. 20)"},
    water = {name="Water", class="MAGE", category="supplies", hint="Quantity (e.g. 20)"},
    combo = {name="Food + water", class="MAGE", category="supplies", hint="Quantity of each"},
    lock = {name="Lockpicking", class="ROGUE", hint="Your skill (per lock)"},
    craft = {name="Crafting"},
}
W.categories = {"summon", "portal", "food", "water", "combo", "lock", "craft"}

local portals = {
    Alliance = {{"Stormwind",10059}, {"Ironforge",11416}, {"Darnassus",11419}},
    Horde = {{"Orgrimmar",11417}, {"Undercity",11418}, {"Thunder Bluff",11420}},
}

function W.portalCities()
    return portals[UnitFactionGroup("player")] or {}
end

function W.canPortal(city)
    for _,entry in ipairs(W.portalCities()) do
        if city == entry[1] then
            local known = C_SpellBook and C_SpellBook.IsSpellKnown or IsPlayerSpell or IsSpellKnown
            if not known then return true end
            local ok,learned = pcall(known,entry[2])
            return not ok or learned ~= false
        end
    end
    return false
end

function W.canOffer(service)
    local info = W.services[service]
    return info ~= nil and (service == "craft" or info.class == W.class)
end

function W.validSpec(service, spec)
    if not W.services[service] or type(spec) ~= "string" then return false end
    if service == "summon" then return spec == "" end
    if service == "craft" then return W.validProfessions(spec) end
    if service == "portal" then
        return #spec <= 48 and spec:find("%S") ~= nil and not spec:find("[%c|]")
    end
    return #spec <= 3 and spec:match("^[1-9]%d*$") ~= nil
end

function W.description(row)
    local name = W.services[row.service].name
    if row.service == "summon" then return name end
    if row.service == "craft" then
        return W.professionNames(row.spec)
    end
    if row.service == "portal" then return name .. " to " .. row.spec end
    if row.service == "lock" then return name .. " (skill " .. row.spec .. ", 1 lock)" end
    return name .. " x" .. row.spec .. (row.service == "combo" and " each" or "")
end

-- Rank only public service attributes. Shuffle before a stable insertion sort
-- so exact ties never depend on names, table iteration or message order.
function W.rank(rows, fastest, random)
    random = random or math.random
    for i = #rows, 2, -1 do
        local j = random(i)
        rows[i], rows[j] = rows[j], rows[i]
    end
    local first, second = "fare", "waiting"
    if fastest then first, second = second, first end
    for i = 2, #rows do
        local row, j = rows[i], i
        while j > 1 do
            local prev = rows[j - 1]
            if prev[first] < row[first] or
               (prev[first] == row[first] and prev[second] <= row[second]) then break end
            rows[j] = prev
            j = j - 1
        end
        rows[j] = row
    end
    return rows
end

function W.location(row)
    local place = row.zone .. (row.spot == "" and "" or " - " .. row.spot)
    return W.description(row) .. "  /  " .. place
end

function W.qualifiedProfession(row,profession,minimum)
    if not minimum or minimum == 0 then return profession or row.spec:sub(1,1) end
    local ranks = row.profile and row.profile.skills
    if not ranks then return end
    for code in (profession or row.spec):gmatch(".") do
        if (tonumber(ranks[code]) or -1) >= minimum then return code end
    end
end

local function includeProvider(name,mode)
    local pref = W.preference(name)
    if mode == "Avoided" then return pref and pref.avoid end
    if pref and pref.avoid then return false end
    if mode == "Bookmarks" then return pref and pref.bookmark end
    if mode == "Rated 4+" then return pref and (pref.rating or 0)>=4 end
    return true
end

function W.search(query, limit, fastest, category, minSkill, profession, destination, zone, spot, mode)
    local rows = {}
    local term = query:lower()
    for _, row in pairs(W.offers) do
        if (not category or category == row.service or category == W.services[row.service].category)
           and (not zone or row.zone == zone) and (not spot or row.spot == spot)
           and (category ~= "craft" or not profession or row.spec:find(profession,1,true))
           and (category ~= "craft" or W.qualifiedProfession(row,profession,minSkill))
           and (category ~= "portal" or not destination or row.spec:lower() == destination:lower()
                or (destination == "Stormwind" and row.spec:lower() == "stormwind city"))
           and (row.service ~= "lock" or tonumber(row.spec) >= (minSkill or 0))
           and row.expires > GetTime() and row.waiting < W.capacity and row.fare <= limit
           and includeProvider(row.name,mode)
           and (term == "" or W.location(row):lower():find(term, 1, true) or row.name:lower():find(term,1,true)) then
            rows[#rows + 1] = row
        end
    end
    return W.rank(rows, fastest)
end

function W.money(silver)
    if silver == 0 then return "Free" end
    local gold, rest = math.floor(silver / 100), silver % 100
    if gold == 0 then return rest .. "s" end
    return gold .. "g" .. (rest > 0 and " " .. rest .. "s" or "")
end

function W.price(text)
    local gold, fraction = text:match("^(%d+)%.?(%d*)$")
    if not gold or #gold > 5 or #fraction > 2 then return end
    return tonumber(gold) * 100 + tonumber((fraction .. "00"):sub(1, 2))
end
