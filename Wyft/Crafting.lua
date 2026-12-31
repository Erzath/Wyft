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

local function learned(id)
    local api=C_TradeSkillUI
    if not ownBook(api) or not api.IsTradeSkillLinked or not api.GetRecipeInfo then return end
    local info=api.GetRecipeInfo(id)
    if info and info.recipeID==id and type(info.learned)=="boolean" then return info.learned end
end

function W.recipeKnown(id)
    local ok,result=pcall(learned,id)
    if ok then return result end
end

function W.myRanks()
    local ranks={}
    local ok,summary=pcall(W.skillSummary,{service="craft",spec=W.professionOrder})
    if ok then
        for code,rank in summary:gmatch("(%a)(%d+)/") do ranks[code]=tonumber(rank) end
    end
    return ranks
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
    local book = WyftDB.books[code] or {listed=false}
    if book.link ~= payload then
        book.link = payload
        WyftDB.books[code] = book
        W.dirty = true
        if W.activeOffers.craft and W.activeOffers.craft.spec:find(code,1,true) then
            W.sendTradeLink(code)
        end
    end
    return code
end

function W.hasBook(book,code)
    return book and book.link and W.tradeCode(book.link,UnitGUID("player")) == code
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
        if W.hasBook(book,code) and book.listed then spec = spec .. code end
    end
    return spec
end
