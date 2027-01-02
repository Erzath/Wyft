local _,module=...
local W=module.core
if not W then return end
local style=W.style

-- Resolve links locally. No chat markup or recipe names come from the provider.
local function hyperlink(r)
    if r.item>0 then
        local get=C_Item and C_Item.GetItemInfo or GetItemInfo
        if get then
            local _,link=get(r.item)
            if link then return link end
        end
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(r.item) end
    else
        local get=C_Spell and C_Spell.GetSpellLink or GetSpellLink
        if get then return get(r.id) end
    end
end

function W.makeViewer(board,label,button,input,ink,fill)
    local f=CreateFrame("Frame","WyftProfessionViewer",UIParent)
    f:Hide()
    f:SetSize(680,456)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    tinsert(UISpecialFrames,"WyftProfessionViewer")
    local bg=fill(f,0,0,0)
    -- Keep the metal corners at their native size. Skip the main board's
    -- ornate title strip so long profession names have the full width.
    local town=CreateFrame("Frame",nil,f)
    town:SetAllPoints()
    town:SetFrameLevel(f:GetFrameLevel())
    local function slice(y,h,source,height)
        local t=town:CreateTexture(nil,"BORDER")
        t:SetPoint("TOPLEFT",0,-y)
        t:SetSize(680,h)
        t:SetTexture("Interface\\AddOns\\Wyft\\Board")
        t:SetTexCoord(0,1,source/601,(source+height)/601)
    end
    slice(0,18,601,-18)
    slice(18,420,201,355)
    slice(438,18,583,18)
    local title=label(f,18,16,575,"GameFontNormalLarge")
    local close=button(f,600,10,65,"Close",function() f:Hide() end)
    local status=label(f,26,411,628)
    local count=label(f,344,84,310,"GameFontNormalSmall")
    local heading=label(f,344,105,315,"GameFontNormal")
    local detail=label(f,344,128,315)
    local materials={}
    for i=1,8 do materials[i]=label(f,344,139+i*24,315) end
    local owner,code,known,selected,category,query
    local rows,categories,matches,offset={},{},{},0
    local hint="Shift-click a recipe to link it in chat. Link to Crafter prepares a whisper."
    local function share(r,whisper)
        if not r then return end
        local link=hyperlink(r)
        if not link then return ink(status,"Link unavailable. Hover the recipe and try again.") end
        if whisper then
            if not W.liveCraft(owner,code) then return ink(status,"Listing changed. Check the board before contacting this crafter.") end
            if ChatFrameUtil and ChatFrameUtil.SendTellWithMessage then
                ChatFrameUtil.SendTellWithMessage(owner.name,link.." ")
                return
            end
            W.whisperCrafter(owner.name)
        end
        local insert=ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
        if not insert or not insert(link) then ink(status,"Open chat first, then Shift-click a recipe.") end
    end
    local send=button(f,344,375,190,"Link to Crafter",function() share(selected,true) end)
    button(f,540,375,120,"Whisper",function() W.whisperCrafter(owner.name) end)
    local function selectRecipe(r)
        selected=r
        send:SetEnabled(r~=nil)
        ink(heading,r and r.name or "No matching recipes")
        ink(detail,r and ("One craft  /  Makes "..r.makes.."  /  Need (in bags)") or "Try clearing a filter.",true)
        local mats=r and W.materials(r,1) or {}
        for i,text in ipairs(materials) do
            local m=mats[i]
            ink(text,m and (m.need.." ("..(m.owned or "?")..")   "..m.name) or "")
        end
        ink(status,hint,true)
    end
    local function draw(n)
        offset=math.max(0,math.min(n,#matches-#rows))
        ink(count,#matches==0 and "0 recipes" or
            (offset+1).."-"..math.min(offset+#rows,#matches).." of "..#matches.."  /  Scroll for more",true)
        for i,b in ipairs(rows) do
            local r=matches[offset+i]
            b.recipe=r
            b:SetShown(r~=nil)
            if r then
                style.caption(b,r.name)
                W.setRecipeIcon(b.icon,r)
            end
        end
    end
    local function search()
        matches={}
        for _,r in ipairs(W.findRecipes(query:GetText(),{prof=code})) do
            if known[r.id] and (category==1 or (r.slot or r.kind)==categories[category]) then
                matches[#matches+1]=r
            end
        end
        draw(0)
        selectRecipe(matches[1])
    end
    query=input(18,310,"Search learned recipes",64,"",search,f)
    query.hint:Hide()
    query:ClearAllPoints()
    query:SetPoint("TOPLEFT",23,-52)
    local filter=button(f,344,52,316,"All categories",function(self)
        category=category%#categories+1
        style.caption(self,categories[category])
        search()
    end)
    for i=1,11 do
        local b=button(f,45,94+(i-1)*28,283,"",function(self)
            selectRecipe(self.recipe)
            if IsShiftKeyDown() then share(self.recipe) end
        end)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetPoint("RIGHT",b,"LEFT",-3,0)
        b.icon:SetSize(23,23)
        b:HookScript("OnEnter",function(self) W.recipeTooltip(self,self.recipe) end)
        b:HookScript("OnLeave",function() GameTooltip:Hide() end)
        rows[i]=b
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta)
        draw(offset-delta*3)
        for _,b in ipairs(rows) do
            if b.recipe and b:IsMouseOver() then W.recipeTooltip(b,b.recipe) end
        end
    end)
    function f:paint()
        local theme=WyftDB.display.theme
        local wood=not style.flat and theme~="classic"
        town:SetShown(wood)
        title:ClearAllPoints()
        title:SetPoint("TOPLEFT",24,wood and -27 or -16)
        close:ClearAllPoints()
        close:SetPoint("TOPLEFT",600,wood and -23 or -10)
        style.viewerBackground(bg,theme)
        if self:IsShown() then
            ink(title,self.titleText)
            draw(offset)
            selectRecipe(selected)
        end
    end
    function f:open(row,prof,learned)
        owner,code,known=row,prof,learned
        local rank=row.profile and row.profile.skills[prof]
        self.titleText=row.name.." - "..W.professions[prof]..(rank and " ("..rank..")" or "").."   /   Last shared recipes"
        ink(title,self.titleText)
        local seen={}
        categories,category={},1
        for id in pairs(known) do
            local r=W.recipes[id]
            local group=r.slot or r.kind
            if not seen[group] then categories[#categories+1]=group;seen[group]=true end
        end
        table.sort(categories)
        table.insert(categories,1,"All categories")
        style.caption(filter,categories[1])
        query:SetText("")
        search()
        self:SetScale(board:GetScale())
        self:ClearAllPoints()
        local right=board:GetRight()
        local width=UIParent:GetWidth()/board:GetScale()
        if right and right+688>width and board:GetLeft()>=688+174 then
            self:SetPoint("TOPRIGHT",board,"TOPLEFT",-182,0)
        else
            self:SetPoint("TOPLEFT",board,"TOPRIGHT",8,0)
        end
        self:Show()
        if self.Raise then self:Raise() end
    end
    return f
end
