local _, ns = ...
local item = 2841
local prices = { [2840] = 220, [3576] = 275 }
ns.OpenMarket("3:Alpha Alliance")
rawset(_G, "UnitClass", function() return "Mage", "MAGE" end)
rawset(_G, "Auctionator", { API = { v1 = {
    GetAuctionPriceByItemID = function(_, id) return prices[id] end,
} } })
rawset(_G, "C_TradeSkillUI", { GetRecipeSchematic = function(recipe)
    assert(recipe == 2659)
    return { outputItemID = item, quantityMin = 2, quantityMax = 2, reagentSlotSchematics = {
        { quantityRequired = 1, reagents = { { itemID = 2840 } } },
        { quantityRequired = 1, reagents = { { itemID = 3576 } } },
    } }
end })
assert(ns.HasPrices() and ns.ReagentPrice(2840) == 220 and ns.ReagentPrice(3576) == 275)
ns.CraftEvents.TRADE_SKILL_CRAFT_BEGIN(2659)
ns.CraftEvents.UNIT_SPELLCAST_SUCCEEDED("player", "smelt", 2659)
local cost = ns.GetRecord(item).cost
assert(cost == 248)
local profit, mark = ns.SaleResult(314, cost, 14)
assert(profit == 704 and mark == "+")
prices[item] = 314
local quoteMark, quoteProfit, quotePrice = ns.GetQuote(item)
assert(quotePrice == 314 and quoteProfit == 50 and quoteMark == "+")
assert(ns.VariantKey(item, "item:2841") == "2841")
local batch = ns.GetRecord(item)
assert(ns.AgeBadge(batch.date) == "(" .. string.format(ns.Text.age, 0) .. ")")
assert(ns.SourceLabel(batch.source) == ns.Text.sourceCraft)
assert(ns.TooltipSource(batch.source) == ns.Text.tooltipCraft)
assert(ns.FormatProfitAmount(profit, mark, tostring) == "|cff3ce16f+704|r")
assert(ns.FormatProfitText(profit, cost * 14, mark, tostring)
    == "|cff3ce16f+704 (" .. ns.FormatPercent(704, cost * 14) .. ")|r")
