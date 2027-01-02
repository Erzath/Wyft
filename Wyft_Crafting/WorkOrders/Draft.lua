local _,module=...
local W=module.core
if not W then return end
local caption = W.style.caption
local durations = {15,30,60}
local supplies = {"Buyer supplies","Crafter supplies","Discuss materials"}
W.materialOptions=supplies

function W.materials(recipe,crafts)
    local result = {}
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for i=1,#recipe.mats,2 do
        local id=recipe.mats[i]
        local ok,amount=false,nil
        if count then ok,amount=pcall(count,id,false) end
        result[#result+1]={id=id,name=W.reagents[id],need=recipe.mats[i+1]*crafts,owned=ok and amount or nil}
    end
    return result
end

local function clean(text)
    return text:match("^%s*(.-)%s*$")
end

function W.makeDraft(parent,label,button,input,ink,back)
    local f = CreateFrame("Frame",nil,parent)
    f:SetAllPoints()
    f:Hide()
    local recipe,mode,expiry,loading
    local title = label(f,22,84,488,"GameFontNormalLarge")
    local message = label(f,22,173,648,"GameFontHighlightSmall")
    local summary = label(f,34,216,624,"GameFontNormal")
    local lines = {}
    for i=1,8 do
        local line = {name=label(f,37,245+(i-1)*23,324),need=label(f,370,245+(i-1)*23,122),
            bags=label(f,492,245+(i-1)*23,162)}
        lines[i]=line
    end
    local quantity,fee,meeting,notes,materials,duration,save
    local function render()
        if loading or not recipe then return end
        local count = tonumber(quantity:GetText())
        if not quantity:GetText():match("^%d+$") or count<1 then count=nil end
        local rows=count and W.materials(recipe,count) or {}
        local output=count and count*recipe.makes or 0
        ink(summary,count and ("Materials for "..count.." crafts   /   "..output..(recipe.item==0 and " applications" or " expected items"))
            or "Enter 1 to 99 crafts.")
        for i,line in ipairs(lines) do
            local row=rows[i]
            ink(line.name,row and row.name or "")
            ink(line.need,row and "Need: "..row.need or "",true)
            ink(line.bags,row and ("Bags: "..(row.owned or "?")..(row.owned and row.owned<row.need and "  (-"..(row.need-row.owned)..")" or "")) or "")
        end
        caption(materials,supplies[mode])
        caption(duration,durations[expiry].." minutes")
        message:SetText(W.professions[recipe.prof].." "..recipe.skill.."   /   Confirm tradability and materials before paying.")
    end
    quantity=input(22,92,"Crafts",2,"1",render,f)
    fee=input(124,149,"Total tip (gold)",8,"0",nil,f)
    label(f,284,119,180,"GameFontNormalSmall"):SetText("Materials")
    materials=button(f,282,135,196,"",function() mode=mode%#supplies+1;render() end)
    label(f,492,119,160,"GameFontNormalSmall"):SetText("Order lifetime")
    duration=button(f,490,135,177,"",function() expiry=expiry%#durations+1;render() end)
    local function field(x,y,w,name,max)
        local box=input(x,w,name,max,"",nil,f)
        box.hint:Hide()
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT",x+5,-y)
        local hint=label(f,x,y-17,w,"GameFontHighlightSmall")
        return box,hint
    end
    local locationHint,noteHint
    meeting,locationHint=field(32,459,622,"Meeting point",48)
    notes,noteHint=field(32,510,622,"Order notes",64)
    function f:read()
        local crafts,price=quantity:GetText(),W.price(fee:GetText())
        local place,note=clean(meeting:GetText()),clean(notes:GetText())
        if not crafts:match("^%d%d?$") or tonumber(crafts)<1 then return nil,"Enter 1 to 99 crafts." end
        if not price then return nil,"Enter a total tip in gold, e.g. 2.50 or 0." end
        if #place==0 or #place>48 or #note>64 or (place..note):find("[|%c]") then
            return nil,"Enter a meeting point (48 bytes) and optional notes (64 bytes), without links."
        end
        return {spell=recipe.id,crafts=tonumber(crafts),fee=price,place=place,note=note,mode=mode,minutes=durations[expiry]}
    end
    button(f,524,79,144,"Back to recipes",back)
    button(f,22,562,130,"Check bags",render)
    button(f,171,562,187,"Post work order",function()
        if W.scopeMissing then message:SetText("Marketplace offline: cannot verify faction, ruleset or realm.");return end
        local draft,err=f:read()
        if not draft then message:SetText(err);return end
        local ok,reason=W.orders.post(draft)
        if not ok then message:SetText(reason);return end
        parent:switch("My Orders")
    end)
    save=button(f,480,562,186,"Save draft",function()
        local draft,err=f:read()
        if not draft then message:SetText(err);return end
        WyftDB.orderDraft=draft
        message:SetText("Draft saved on this character. Reopen with Resume draft.")
    end)
    function f:open(r,draft)
        loading=true
        recipe=r
        mode=draft and draft.mode or 1
        expiry=2
        for i,m in ipairs(durations) do if draft and draft.minutes==m then expiry=i end end
        title:SetText(recipe.name)
        quantity:SetText(tostring(draft and draft.crafts or 1))
        fee:SetText(draft and string.format("%.2f",draft.fee/100) or "0")
        meeting:SetText(draft and draft.place or GetRealZoneText() or "")
        notes:SetText(draft and draft.note or "")
        ink(locationHint,"Meeting point",true)
        ink(noteHint,"Notes (optional, public when posted)",true)
        loading=false
        self:Show()
        render()
    end
    f:SetScript("OnHide",function()
        for _,box in ipairs({quantity,fee,meeting,notes}) do box:ClearFocus() end
    end)
    return f
end
