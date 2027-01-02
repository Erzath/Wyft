local _,module=...
local W
W=WyftModules and WyftModules.register(1,"crafting",{
    order=20,
    sections={{"craft","Crafting","Trade_BlackSmithing"},{"orders","Work Orders","INV_Scroll_05"}},
    services={{id="craft",name="Crafting",
        validate=function(spec) return W.validProfessions(spec) end,
        describe=function(row) return W.professionNames(row.spec) end}},
    init=function()
        WyftDB.books=WyftDB.books or {}
        WyftDB.orderHistory=WyftDB.orderHistory or {}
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
