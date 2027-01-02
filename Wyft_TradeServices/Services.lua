local function supplies(id,name)
    return {id=id,name=name,class="MAGE",category="supplies",preset="20",
        hint=id=="combo" and "Quantity of each" or "Quantity (e.g. 20)",
        describe=function(row) return name.." x"..row.spec..(id=="combo" and " each" or "") end}
end

local registry=_G.WyftModules
if not registry or not registry.register(1,"trades",{
    order=10,
    sections={{"supplies","Food & Water","INV_Misc_Food_01"},{"lock","Lockpicking","Spell_Nature_MoonKey"}},
    services={
        supplies("food","Food"),supplies("water","Water"),supplies("combo","Food + water"),
        {id="lock",name="Lockpicking",class="ROGUE",hint="Your skill (per lock)",
            describe=function(row) return "Lockpicking (skill "..row.spec..", 1 lock)" end},
    },
}) then print("Wyft - Trade Services: update Wyft and Trade Services together.") end
