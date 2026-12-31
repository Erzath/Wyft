local _, W = ...
local catalog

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
