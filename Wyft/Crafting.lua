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

local viewing
function W.cancelView()
    viewing=nil
end

local function linkedTo(row,code)
    local api=C_TradeSkillUI
    if not api or not api.IsTradeSkillLinked then return false end
    local linked,name=api.IsTradeSkillLinked()
    if not linked then return false end
    if name and name~="" and name:match("^[^-]*"):lower()~=row.name:match("^[^-]*"):lower() then return false end
    local info=api.GetBaseProfessionInfo and api.GetBaseProfessionInfo()
    return not info or not skillLines[info.professionID] or skillLines[info.professionID]==code
end

local function viewOpened(row,code)
    local ok,linked=pcall(linkedTo,row,code)
    if not ok or not linked then return false end
    if ProfessionsFrame and not ProfessionsFrame:IsShown() and ShowProfessionsFrame then
        pcall(ShowProfessionsFrame)
    end
    if not ProfessionsFrame or not ProfessionsFrame:IsShown() then return false end
    W.followProfessionFrame()
    return true
end

local function clickTrade(payload,link)
    local chat=DEFAULT_CHAT_FRAME
    local click=chat and (chat.OnHyperlinkClick or (ChatFrameMixin and ChatFrameMixin.OnHyperlinkClick))
    if click and pcall(click,chat,payload,link,"LeftButton") then return end
    if SetItemRef then pcall(SetItemRef,payload,link,"LeftButton",chat) end
end

function W.whisperCrafter(name)
    local tell=ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell
    if not tell or not pcall(tell,name) then
        W.notice("Whisper with /w "..name.." followed by your message.")
    end
end

function W.openTrade(row,code)
    local payload = row.links and row.links[code]
    if not payload or W.tradeCode(payload) ~= code then return false end
    if InCombatLockdown and InCombatLockdown() then
        W.notice("Try View again after combat.")
        return true
    end
    if IsModifiedClick and IsModifiedClick() then
        W.notice("Click View without modifiers. Shift-click the item after the profession opens.")
        return true
    end
    local link = "|cffffd000|H" .. payload .. "|h[" .. W.professions[code] .. "]|h|r"
    -- Load the native event listeners before dispatching the chat click.
    if not ProfessionsFrame and ProfessionsFrame_LoadUI then pcall(ProfessionsFrame_LoadUI) end
    W.followProfessionFrame()
    if payload:match("^trade:([^:]+)") == UnitGUID("player") then
        clickTrade(payload,link)
        return true
    end
    local request={}
    viewing=request
    local function attempt(retry)
        if viewing~=request or not W.liveCraft(row,code) then return end
        if viewOpened(row,code) then viewing=nil;return end
        if (InCombatLockdown and InCombatLockdown()) or (IsModifiedClick and IsModifiedClick()) then
            viewing=nil
            return
        end
        -- Forever can select the player's own book when opening a closed
        -- professions panel. On retry, route the link into an open panel.
        if retry and ProfessionsFrame and not ProfessionsFrame:IsShown() and ShowProfessionsFrame then
            pcall(ShowProfessionsFrame)
            request.openedPanel=ProfessionsFrame:IsShown()
        end
        clickTrade(payload,link)
        if viewOpened(row,code) then viewing=nil;return end
        C_Timer.After(retry and 1 or 0.75,function()
            if viewing~=request or not W.liveCraft(row,code) then return end
            if viewOpened(row,code) then viewing=nil;return end
            if not retry then return attempt(true) end
            viewing=nil
            -- Never leave the generic book we opened as the apparent result.
            local api=C_TradeSkillUI
            if request.openedPanel and HideUIPanel and ProfessionsFrame:IsShown() and not InCombatLockdown()
                and api and api.IsTradeSkillLinked and not api.IsTradeSkillLinked()
                and not (api.IsDataSourceChanging and api.IsDataSourceChanging()) then
                HideUIPanel(ProfessionsFrame)
            end
            W.requestBook(row,code)
        end)
    end
    attempt(false)
    return true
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
        book.known=nil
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

-- Never snapshot another player's, guild or NPC recipes. Filters on the
-- native panel must not determine which learned recipes are shared.
local function snapshot(code)
    local api=C_TradeSkillUI
    if not ownBook(api) or not api.IsTradeSkillLinked or not api.GetRecipeInfo
        or (api.IsDataSourceChanging and api.IsDataSourceChanging()) then return end
    local base=api.GetBaseProfessionInfo and api.GetBaseProfessionInfo()
    if base and skillLines[base.professionID]~=code then return end
    local ids=api.GetAllRecipeIDs and api.GetAllRecipeIDs()
    if not ids or not next(ids) then
        ids={}
        for _,r in ipairs(W.findRecipes("",{prof=code})) do ids[#ids+1]=r.id end
    end
    local known={}
    for _,id in ipairs(ids) do
        local info=api.GetRecipeInfo(id)
        if info and info.learned and info.recipeID==id then known[id]=true end
    end
    if next(known) then WyftDB.books[code].known=known end
end

function W.captureRecipes()
    local code=W.captureLink()
    if code then pcall(snapshot,code) end
end

-- One private packet. Match the sorted spell-ID catalog before decoding bits.
local indexes={}
local function index(code)
    if not indexes[code] then
        W.loadRecipes()
        local ids={}
        for id,r in pairs(W.recipes) do
            if r.prof==code then ids[#ids+1]=id end
        end
        table.sort(ids)
        local check=0
        for _,id in ipairs(ids) do check=(check*31+id)%2147483647 end
        indexes[code]={ids=ids,header=tostring(check)..":"}
    end
    return indexes[code]
end

function W.bookPacket(code)
    local book=WyftDB.books[code]
    if not W.hasBook(book,code) or not book.known then return "-" end
    local data=index(code)
    local parts={data.header}
    for i=1,#data.ids,4 do
        local value=0
        for j=0,3 do
            if book.known[data.ids[i+j]] then value=value+2^j end
        end
        parts[#parts+1]=string.format("%x",value)
    end
    return table.concat(parts)
end

function W.readBook(code,packet)
    if not packet or packet=="-" then return end
    local data=index(code)
    local bits=packet:sub(#data.header+1)
    if packet:sub(1,#data.header)~=data.header or #bits~=math.ceil(#data.ids/4) or not bits:match("^%x+$") then return end
    local known={}
    for i=1,#bits do
        local value=tonumber(bits:sub(i,i),16)
        for j=0,3 do
            local id=data.ids[4*(i-1)+j+1]
            if id and value%2==1 then known[id]=true end
            value=math.floor(value/2)
        end
    end
    if next(known) then return known end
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
