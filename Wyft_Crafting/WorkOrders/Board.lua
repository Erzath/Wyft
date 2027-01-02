local _,module=...
local W=module.core
if not W then return end
local O,caption=W.orders,W.style.caption
local sorts={"Oldest first","Highest tip","Expiring soon"}
local skills={"All skills","My professions","Within rank","Known recipes"}

local function makeHistory(parent,label,button,ink)
    local f=CreateFrame("Frame",nil,parent)
    f:SetAllPoints()
    f:Hide()
    local rows,offset={},0
    local count=label(f,234,568,222)
    count:SetJustifyH("CENTER")
    label(f,22,135,640,"GameFontNormal"):SetText("Private order history   /   Last 50 events on this character")
    for i=1,7 do
        rows[i]={label(f,34,219+(i-1)*47,620,"GameFontNormal"),label(f,34,239+(i-1)*47,620,"GameFontHighlightSmall")}
    end
    local prev,nextPage
    function f:draw(start)
        local log=WyftDB.orderHistory
        offset=math.max(0,math.min(start,#log-7))
        prev:SetEnabled(offset>0)
        nextPage:SetEnabled(offset+7<#log)
        count:SetText(#log==0 and "No order history" or (offset+1).." - "..math.min(#log,offset+7).." / "..#log)
        for i,row in ipairs(rows) do
            local e=log[offset+i]
            local r=e and W.recipes[e.spell]
            ink(row[1],e and e.status.."   /   "..(r and r.name or "Spell "..e.spell).."   /   "..e.crafts.." crafts" or "")
            ink(row[2],e and date("%Y-%m-%d %H:%M",e.at).."   /   "..e.role.."   /   "..(e.peer or "No claim").."   /   Listed tip: "..W.money(e.fee) or "",true)
        end
    end
    prev=button(f,22,562,110,"Previous",function() f:draw(offset-7) end)
    nextPage=button(f,557,562,110,"Next",function() f:draw(offset+7) end)
    return f
end

function W.makeOrderBoard(parent,label,button,input,ink,fill)
    local f=CreateFrame("Frame",nil,parent)
    f:SetAllPoints()
    f:Hide()
    local available=CreateFrame("Frame",nil,f)
    available:SetAllPoints()
    local detail=CreateFrame("Frame",nil,f)
    detail:SetAllPoints()
    local message=label(f,22,173,646,"GameFontHighlightSmall")
    local history=makeHistory(f,label,button,ink)
    local skill,known,ranks=1,{},{}
    local query,sort,localOnly,materials
    local mode,selected,sorting,offset,results,rows="Available",nil,1,0,{},{}
    local count=label(available,235,568,210)
    count:SetJustifyH("CENTER")
    local prev,nextPage
    local function draw(start)
        offset=math.max(0,math.min(start,#results-7))
        prev:SetEnabled(offset>0)
        nextPage:SetEnabled(offset+7<#results)
        count:SetText(#results==0 and "No open orders" or (offset+1).."-"..math.min(#results,offset+7).." / "..#results)
        for i,line in ipairs(rows) do
            local row=results[offset+i]
            line.item=row
            line:SetShown(row~=nil)
            if row then
                local r=W.recipes[row.spell]
                ink(line.title,r.name.."  x"..row.crafts*r.makes)
                ink(line.info,row.owner.."   /   "..W.professions[r.prof].." "..r.skill.."   /   "..row.place,true)
                ink(line.tip,W.money(row.fee))
            end
        end
    end
    local function eligible(r)
        if skill==1 then return true end
        if skill==2 then return ranks[r.prof]~=nil end
        if skill==3 then return (ranks[r.prof] or 0)>=r.skill end
        if known[r.id]==nil then known[r.id]=W.recipeKnown(r.id)==true end
        return known[r.id]
    end
    local function search()
        local term=query:GetText():lower()
        results={}
        for _,row in pairs(O.available) do
            local r=W.recipes[row.spell]
            if row.expires>GetTime() and not W.avoided(row.owner)
                and (not localOnly.active or row.place:lower():find((GetRealZoneText() or ""):lower(),1,true))
                and (not materials.active or row.mode==1)
                and eligible(r)
                and (term=="" or r.search:find(term,1,true) or (row.owner.." "..row.place):lower():find(term,1,true)) then
                results[#results+1]=row
            end
        end
        table.sort(results,function(a,b)
            if sorting==2 and a.fee~=b.fee then return a.fee>b.fee end
            if sorting==3 and a.untilTime~=b.untilTime then return a.untilTime<b.untilTime end
            return a.seen<b.seen
        end)
        draw(offset)
    end
    local function reset() offset=0;search() end
    query=input(22,143,"Item or place",60,"",reset,available)
    sort=button(available,168,135,118,sorts[1],function()
        sorting=sorting%#sorts+1;caption(sort,sorts[sorting]);reset()
    end)
    localOnly=button(available,290,135,105,"All locations",function(self)
        self.active=not self.active;caption(self,self.active and "My zone" or "All locations");reset()
    end)
    materials=button(available,399,135,130,"All materials",function(self)
        self.active=not self.active;caption(self,self.active and "Buyer supplies" or "All materials");reset()
    end)
    button(available,533,135,137,skills[1],function(self)
        skill=skill%#skills+1
        caption(self,skills[skill])
        ranks,known=W.myRanks(),{}
        offset=0
        f:update()
    end)
    prev=button(available,22,562,110,"Previous",function() draw(offset-7) end)
    nextPage=button(available,557,562,110,"Next",function() draw(offset+7) end)
    available:EnableMouseWheel(true)
    available:SetScript("OnMouseWheel",function(_,delta) GameTooltip:Hide();draw(offset-delta) end)
    for i=1,7 do
        local line=CreateFrame("Frame",nil,available)
        rows[i]=line
        line:SetSize(644,47)
        line:SetPoint("TOPLEFT",23,-214-(i-1)*48)
        fill(line,0.4,0.35,0.28,i%2==0 and 0.13 or 0.03)
        line.title=label(line,9,5,406,"GameFontNormal")
        line.info=label(line,9,25,490,"GameFontHighlightSmall")
        line.tip=label(line,421,5,108)
        local view=button(line,533,10,104,"Details",function()
            if line.pressed and line.pressed~=line.item then line.pressed=nil;return end
            line.pressed=nil
            selected=line.item
            f:update()
        end)
        view:SetScript("OnMouseDown",function() line.pressed=line.item end)
        line:EnableMouse(true)
        line:SetScript("OnEnter",function() if line.item then W.recipeTooltip(line,W.recipes[line.item.spell],line.item.crafts) end end)
        line:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    local title=label(detail,22,127,630,"GameFontNormalLarge")
    local lines={}
    for i=1,9 do lines[i]=label(detail,36,222+(i-1)*34,614,i==1 and "GameFontNormalLarge" or nil) end
    local current
    local back=button(detail,22,562,118,"Back",function() selected=nil;f:update() end)
    local whisper=button(detail,145,562,112,"Whisper",function()
        local name=current and (current.peer or current.owner)
        if name and ChatFrame_SendTell then ChatFrame_SendTell(name) end
    end)
    local secondary=button(detail,269,562,177,"",function()
        if current==O.mine then O.cancel() elseif current==O.claimed then O.release() end
        f:update()
    end)
    local primary=button(detail,452,562,215,"",function()
        if not current then return end
        if selected then
            O.claim(selected)
            if O.claimed then parent:switch("Claimed");return end
        elseif current.state=="Paused" then O.reopen()
        else O.complete(current) end
        f:update()
    end)
    function f:update()
        O.dirty=false
        history:SetShown(mode=="Order log")
        if selected and not O.isAvailable(selected) then selected=nil end
        local list=mode=="Available" and not selected
        available:SetShown(list)
        detail:SetShown(not list and mode~="Order log")
        message:SetShown(mode~="Order log")
        if mode=="Order log" then history:draw(0);return end
        message:SetText(list and skill==4 and "Only verified recipes appear. Open your profession, then revisit Available to refresh."
            or O.message or "Orders are live while both players are online. Trades and payments are manual.")
        if list then search();return end
        local row=selected
        if mode=="My Orders" then row=O.mine elseif mode=="Claimed" then row=O.claimed end
        current=row
        local r=row and W.recipes[row.spell]
        title:SetText(r and r.name or mode)
        back:SetShown(selected~=nil)
        whisper:SetShown(row and (row.peer or row.owner)~=nil or false)
        secondary:SetShown(row~=nil and not selected)
        caption(secondary,mode=="My Orders" and "Cancel order" or "Release claim")
        primary:SetShown(row~=nil and (selected~=nil or row.state=="Claimed" or row.state=="Paused"))
        local learned
        if selected then learned=W.recipeKnown(row.spell) end
        primary:SetEnabled(row~=nil and not row.done and (not selected or (not O.claimed and learned~=false)))
        caption(primary,selected and "Claim order" or row and row.state=="Paused" and "Reopen order"
            or row and row.done and "Confirmed" or "Confirm completion")
        local values
        if row then
            local remaining=math.max(0,math.ceil((row.untilTime-GetTime())/60))
            values={
                (row.state or "Available").."   /   "..(row.peer or row.owner or "Your order"),
                W.professions[r.prof].." "..r.skill.."   /   "..row.crafts.." crafts   /   "..row.crafts*r.makes.." expected",
                "Total tip: "..W.money(row.fee).."   /   "..W.materialOptions[row.mode],
                "Meet: "..row.place,
                "Note: "..(row.note~="" and row.note or "None"),
                row.otherDone and "The other player has confirmed completion." or row.done and "Waiting for confirmation."
                    or (not row.state or row.state=="Open") and ("Expires in about "..remaining.." min") or "",
                "Hover here to see materials for the full order.",
                selected and (learned==true and "Recipe learned." or learned==false and "Recipe not learned." or "Recipe unverified. Check your profession before claiming.")
                    or "Verify the recipe, materials and fee before trading.",
                "Wyft never holds items or gold. Confirm only after the trade."
            }
        else values={mode=="Claimed" and "No active claim" or "No active order",
            mode=="Claimed" and "Choose Available to review public orders." or "Choose Place Order and select a recipe."} end
        for i,l in ipairs(lines) do ink(l,values[i] or "",i>=7) end
    end
    local hover=CreateFrame("Frame",nil,detail)
    hover:SetSize(610,32)
    hover:SetPoint("TOPLEFT",36,-420)
    hover:EnableMouse(true)
    hover:SetScript("OnEnter",function() if current then W.recipeTooltip(hover,W.recipes[current.spell],current.crafts) end end)
    hover:SetScript("OnLeave",function() GameTooltip:Hide() end)
    function f:open(tab)
        mode,selected=tab,nil
        if tab=="Available" then ranks,known=W.myRanks(),{} end
        query:ClearFocus()
        self:Show()
        self:update()
    end
    return f
end
