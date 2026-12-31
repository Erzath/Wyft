local _, W = ...
local caption = W.style.caption
local fields = {"prof","kind","slot","material"}
local defaults = {"All professions","All types","All slots","All materials"}

function W.makeOrders(win,label,button,input,ink,fill,find)
    local f = CreateFrame("Frame",nil,win)
    f:SetAllPoints()
    f:Hide()
    local browser = CreateFrame("Frame",nil,f)
    browser:SetAllPoints()
    local filters,buttons,rows,matches,offset = {},{},{},{},0
    local nav=CreateFrame("Frame",nil,f)
    nav:SetAllPoints()
    local tabs={}
    local board=W.makeOrderBoard(f,label,button,input,ink,fill)
    for i,name in ipairs({"Available","Place Order","My Orders","Claimed","Order log"}) do
        tabs[name]=button(nav,22+(i-1)*100,79,97,name,function() f:switch(name) end)
        tabs[name].wyftSelected=true
    end
    local draft = W.makeDraft(f,label,button,input,ink,function() f:open() end)
    local function edit(r,saved)
        nav:Hide()
        browser:Hide()
        GameTooltip:Hide()
        draft:open(r,saved)
    end
    local resume=button(browser,523,79,144,"Resume draft",function()
        local saved=WyftDB.orderDraft
        if saved and W.recipes[saved.spell] then edit(W.recipes[saved.spell],saved) end
    end)
    local info = label(browser,22,173,645,"GameFontHighlightSmall")
    local count = label(browser,234,568,220)
    count:SetJustifyH("CENTER")
    local prev,nextPage,query,catalogReady
    local shared
    local heading=CreateFrame("Frame",nil,browser)
    heading:SetAllPoints()
    heading:Hide()
    local owner=label(heading,22,84,398,"GameFontNormalLarge")
    button(heading,424,79,98,"Whisper",function()
        if shared and ChatFrame_SendTell then ChatFrame_SendTell(shared.row.name) end
    end)
    button(heading,525,79,144,"Back to crafting",function() shared.back() end)
    local function draw(start)
        offset=math.max(0,math.min(start,#matches-8))
        count:SetText(#matches==0 and "No matches" or (offset+1).." - "..math.min(offset+8,#matches).." / "..#matches)
        prev:SetEnabled(offset>0)
        nextPage:SetEnabled(offset+8<#matches)
        for i,row in ipairs(rows) do
            local r = matches[offset+i]
            row.recipe=r
            row:SetShown(r~=nil)
            if r then
                row.find:SetShown(not shared)
                row.select:SetShown(not shared)
                W.setRecipeIcon(row.icon,r)
                ink(row.title,r.name)
                ink(row.desc,W.professions[r.prof].." "..r.skill.."   /   "..r.kind..
                    (r.slot and "   /   "..r.slot or "")..(r.material and "   /   "..r.material or ""),true)
            end
        end
        info:SetText(#matches==0 and "No matching recipes. Try clearing a filter." or shared and
            "Last shared learned recipes only. Hover for materials. Confirm availability by whisper." or
            "Hover for materials. Skill alone does not guarantee the crafter knows this recipe.")
    end
    local function search()
        matches=W.findRecipes(query:GetText(),filters,shared and shared.known)
        for i,key in ipairs(fields) do
            caption(buttons[i],W.professions[filters[key]] or filters[key] or defaults[i])
        end
        draw(0)
    end
    local menu = CreateFrame("Frame",nil,browser)
    menu:SetPoint("TOPLEFT",20,-207)
    menu:SetFrameLevel(win:GetFrameLevel()+16)
    menu:EnableMouse(true)
    fill(menu,0.045,0.065,0.08,1)
    menu:Hide()
    local choices,field = {}
    for i=1,36 do
        choices[i]=button(menu,7+(i-1)%4*161,7+math.floor((i-1)/4)*35,155,"",function(self)
            filters[fields[field]]=self.value
            for j=field+1,#fields do filters[fields[j]]=nil end
            menu:Hide()
            search()
        end)
    end
    local function choose(i)
        if menu:IsShown() and field==i then menu:Hide();return end
        field=i
        local subset,seen,list = {},{},{}
        for j=1,i-1 do subset[fields[j]]=filters[fields[j]] end
        for _,r in ipairs(W.findRecipes("",subset,shared and shared.known)) do
            local v=r[fields[i]]
            if v and not seen[v] then seen[v]=true;list[#list+1]=v end
        end
        table.sort(list,function(a,b) return (W.professions[a] or a)<(W.professions[b] or b) end)
        for j,b in ipairs(choices) do
            b.value=list[j-1]
            b:SetShown(j==1 or b.value~=nil)
            caption(b,W.professions[b.value] or b.value or defaults[i])
        end
        menu:SetSize(654,12+math.ceil((#list+1)/4)*35)
        menu:Show()
    end
    query=input(22,162,"Item or reagent",60,"",function() menu:Hide();search() end,browser)
    for i,x in ipairs({187,320,442,547}) do
        local width=({129,118,101,124})[i]
        label(browser,x,119,width,"GameFontNormalSmall"):SetText(({"Profession","Type","Slot","Material / weapon"})[i])
        buttons[i]=button(browser,x,135,width,"",function() choose(i) end)
    end
    prev=button(browser,22,562,110,"Previous",function() draw(offset-8) end)
    nextPage=button(browser,557,562,110,"Next",function() draw(offset+8) end)
    browser:EnableMouseWheel(true)
    browser:SetScript("OnMouseWheel",function(_,delta)
        if not menu:IsShown() then GameTooltip:Hide();draw(offset-delta) end
    end)
    for i=1,8 do
        local row=CreateFrame("Frame",nil,browser)
        rows[i]=row
        row:SetPoint("TOPLEFT",23,-212-(i-1)*42)
        row:SetSize(644,41)
        fill(row,0.4,0.35,0.28,i%2==0 and 0.13 or 0.03)
        row.icon=row:CreateTexture(nil,"ARTWORK")
        row.icon:SetPoint("TOPLEFT",5,-4)
        row.icon:SetSize(32,32)
        row.title=label(row,46,4,359,"GameFontNormal")
        row.desc=label(row,46,22,359,"GameFontHighlightSmall")
        row:EnableMouse(true)
        row:SetScript("OnEnter",function() if row.recipe then W.recipeTooltip(row,row.recipe) end end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row.find=button(row,408,8,130,"Find crafters",function() find(row.recipe) end)
        row.select=button(row,543,8,98,"Select",function() edit(row.recipe) end)
    end
    function f:shared(row,code,known,back)
        shared={row=row,known=known,back=back,filters=filters,query=query:GetText(),offset=offset}
        filters={prof=code}
        buttons[1]:SetEnabled(false)
        nav:Hide()
        resume:Hide()
        heading:Show()
        owner:SetText(row.name.." - "..W.professions[code])
        query:SetText("")
        search()
    end
    function f:switch(tab)
        if shared then
            local last=shared
            shared=nil
            heading:Hide()
            resume:Show()
            buttons[1]:SetEnabled(true)
            filters=last.filters
            query:SetText(last.query)
            search()
            draw(last.offset)
        end
        draft:Hide()
        nav:Show()
        query:ClearFocus()
        for name,b in pairs(tabs) do b:SetEnabled(name~=tab) end
        self:Show()
        menu:Hide()
        if not catalogReady then search();catalogReady=true end
        browser:SetShown(tab=="Place Order")
        if tab=="Place Order" then board:Hide() else board:open(tab) end
        resume:SetEnabled(WyftDB.orderDraft~=nil and W.recipes[WyftDB.orderDraft.spell]~=nil)
    end
    function f:open() self:switch("Place Order") end
    function f:refresh()
        if board:IsShown() and W.orders.dirty then board:update() end
    end
    f:SetScript("OnHide",function() query:ClearFocus() end)
    return f
end
