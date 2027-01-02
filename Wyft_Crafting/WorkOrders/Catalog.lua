local _,module=...
local W=module.core
if not W then return end
local catalog

-- Representative Forever file IDs. A zero DB2 icon is truthy in Lua.
local slots={
    Head=133071,Shoulders=135036,Chest=132624,Wrist=132602,Hands=132938,
    Waist=132491,Legs=134583,Feet=132535,Back=133763,Neck=133282,
    Shield=7956963,Held=1769010,["Main-hand"]=135361,["One-hand"]=133476,
    ["Two-hand"]=135322,Ranged=135645,Thrown=133057,Shirt=135030,Trinket=134334,
}
local types={
    Armor=132624,Weapons=135361,Enchants=136244,Equipment=134333,Bags=134401,
    Devices=132761,Explosives=133714,Ammunition=132384,Scopes=134441,Food=133974,
    Potions=134850,Elixirs=134728,Flasks=134806,Bandages=133685,Smelting=133216,
    Materials=133217,Transmutes=133217,Consumables=134797,Enhancements=133596,
}
local function usable(id)
    return type(id)=="number" and id>0 and id~=134400
end

function W.setRecipeIcon(texture,r)
    local icon=r.icon
    if not usable(icon) then
        local item=r.item and r.item>0
        local get,id
        if item then
            get,id=(C_Item and (C_Item.GetItemIconByID or C_Item.GetItemIcon)) or GetItemIcon,r.item
        else
            get,id=(C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture,r.id
        end
        if get then
            local ok,value=pcall(get,id)
            if ok and usable(value) then icon=value;r.icon=value end
        end
    end
    if usable(icon) and texture:SetTexture(icon)~=false then return end
    -- Retry missing game data next time the row is drawn. Do not cache placeholders.
    local fallback=slots[r.slot] or types[r.kind]
    if not fallback or texture:SetTexture(fallback)==false then
        texture:SetTexture("Interface\\Icons\\INV_Scroll_03")
    end
end

-- Build once on first use. No game cache requests or network traffic in searches.
function W.findRecipes(query,filters)
    if not catalog then
        W.loadRecipes()
        catalog = {}
        for _,r in pairs(W.recipes) do
            local terms = {r.name,r.alias or "",W.professions[r.prof],r.kind,r.slot or "",r.material or "",r.id,r.item}
            for i=1,#r.mats,2 do terms[#terms+1]=W.reagents[r.mats[i]] end
            r.search = table.concat(terms,"\n"):lower()
            catalog[#catalog+1]=r
        end
        table.sort(catalog,function(a,b)
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end)
    end
    local matches = {}
    local term = query:lower()
    for _,r in ipairs(catalog) do
        if (not filters.prof or filters.prof==r.prof) and (not filters.kind or filters.kind==r.kind)
            and (not filters.slot or filters.slot==r.slot) and (not filters.material or filters.material==r.material)
            and (term=="" or r.search:find(term,1,true)) then
            matches[#matches+1]=r
        end
    end
    return matches
end

function W.recipeTooltip(owner,r,crafts)
    GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
    if r.item~=0 and GameTooltip.SetItemByID then GameTooltip:SetItemByID(r.item)
    elseif GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(r.id)
    else GameTooltip:SetText(r.name) end
    GameTooltip:AddLine(W.professions[r.prof].." "..r.skill.."  /  Spell "..r.id,1,0.82,0)
    for i=1,#r.mats,2 do
        GameTooltip:AddLine(r.mats[i+1]*(crafts or 1).." x "..W.reagents[r.mats[i]],1,1,1)
    end
    GameTooltip:Show()
end
