local _,module=...
local W
local registry=_G.WyftModules
W=registry and registry.register(1,"crafting",{
    order=20,
    sections={{"craft","Crafting","Trade_BlackSmithing"},{"orders","Work Orders","INV_Scroll_05"}},
    services={{id="craft",name="Crafting",
        validate=function(spec) return W.validProfessions(spec) end,
        describe=function(row) return W.professionNames(row.spec) end}},
    init=function()
        -- Core owns the per-character save and initializes it before module init.
        module.db=_G.WyftDB
        module.db.books=module.db.books or {}
        module.db.orderHistory=module.db.orderHistory or {}
        W.events:RegisterEvent("TRADE_SKILL_SHOW")
        W.events:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
        W.events:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    end,
})
if not W then
    print("Wyft - Crafting: update Wyft and Crafting together.")
    return
end
module.core=W
