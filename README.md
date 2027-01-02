# <img src="docs/images/icon.png" width="32" height="32" align="absmiddle" alt=""> LastCost

Auction addons price recipes from today's market and undercut current listings even when prices drop below what you paid. LastCost remembers what each item actually cost you or your alts to craft or buy in WoW Forever 1.60.1 - with no groups or setup - so you see your real profit or loss after the 5% auction cut before you post.

![Auctionator Selling tab](docs/images/auctionator-selling.png)

![Item tooltip](docs/images/tooltip.png) ![Item tooltip with Shift held](docs/images/tooltip-shift.png)

![Blizzard Sell tab](docs/images/blizzard-sell.png)

Works standalone for gold-only vendor purchases, auction buyouts, saved costs in item tooltips, and profit on Blizzard's Sell tab.

With Auctionator or TradeSkillMaster, it also records crafting costs, shows estimated market profit in item tooltips, and marks bag items in Auctionator Selling with green up arrows for profit, red down arrows for loss, or `=` at break-even using current market prices. TradeSkillMaster needs AuctionDB price data, and its custom window stays untouched - switch to WoW UI when posting to see the sale form estimate.

If both pricing addons are enabled, Options > AddOns > LastCost sets which one is checked first before falling back to the other.

## Notes

- Characters on the same faction market share one cost per base item. Gear variants share that cost while using their own market price.
- Hold Shift on an item tooltip for stack totals.
- Crafting uses the cheaper of auction or vendor price per reagent (including owned materials), divides by the midpoint of the recipe's output range, and rounds up to whole copper. Vendor bundles and multi-tier commodity buyouts also save the average copper paid per item, rounded up.
- Free, currency, or barter items, buybacks, bids below buyout, cancelled crafts, and crafts missing a reagent price do not overwrite a saved cost.
- Profit subtracts item cost and the 5% faction auction fee (rounded up once per sale), excluding deposits and postage. Neutral auction houses charge 15%, while LastCost always assumes 5%.

![Addon CPU and memory usage](docs/images/performance.png)

Install via CurseForge or copy `LastCost` into `_forever_\Interface\AddOns`. Uses your WoW client language (English, Russian, German, French, Italian, Spanish, Portuguese, Korean, Simplified and Traditional Chinese).
