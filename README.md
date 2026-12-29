# <img src="docs/images/icon.png" width="32" height="32" align="absmiddle" alt=""> LastCost

LastCost remembers what each item last cost you to craft or buy on your market in WoW Forever 1.60.1 and shows your estimated profit after the 5% auction fee in item tooltips and auction sale forms.

## Setup

Copy the `LastCost` folder into `_forever_\Interface\AddOns` and restart WoW.

- **Standalone:** records gold-only vendor purchases and instant auction buyouts, shows saved costs in item tooltips and calculates profit for your entered buyout on Blizzard's **Sell** tab.
- **With Auctionator or TradeSkillMaster:** also records crafting costs, estimates market profit while holding **Shift** on an item tooltip and marks profitable items in **Auctionator** **Selling** and **Cancelling**. When posting from TradeSkillMaster, switch to **WoW UI** to see the sale form estimate.

Under **Options > AddOns > LastCost**, **Preferred price source** chooses whether **Auctionator** (default) or **TradeSkillMaster** is checked first. If the preferred addon has no price for an item or reagent, LastCost checks the other one without altering saved costs. TradeSkillMaster requires AuctionDB data for auction prices. Hover over the dropdown to check price source status.

## Tooltips and selling

![Compact item tooltip](docs/images/tooltip.png) ![Expanded item tooltip with Shift held](docs/images/tooltip-shift.png)

Item tooltips show `LastCost: crafted`, `LastCost: vendor` or `LastCost: auction` with the character's class-colored first name and age in days on the left and unit cost on the right. Hold **Shift** to see grouped cost and colored market profit (`%`) rows for one unit, the hovered stack (`Stack xN`) and all matching copies in your bags (`In bags xN`), collapsing a single stack in your bags into `In bags xN`. Bag totals exclude equipped items, bank storage and mail. Gear variants share the base item's saved cost while using variant-specific market prices and bag counts.

![Blizzard Sell tab](docs/images/blizzard-sell.png)

![Auctionator Selling tab](docs/images/auctionator-selling.png)

**Blizzard Sell** and **Auctionator Selling** show the `LastCost:` source label with saved unit cost and colored total profit with return `%` for your entered buyout and quantity. Bag items in **Auctionator Selling** use current market prices regardless of edits in the buyout box, and checked auctions in **Auctionator Cancelling** update from undercut scans until the next scan or closing the auction house. Public listings stay unmarked.

## Cost and profit rules

Characters on the same account and market share one saved cost per base item. Each confirmed craft, vendor purchase or auction buyout replaces the previous record:

- **Crafting** sums current reagent prices using the cheaper of auction or vendor in the first addon that has a price, including materials you already own, divides by the midpoint of the recipe output range and rounds up to whole copper. Bonus output does not change the saved cost.
- **Vendor purchases** paid entirely in gold divide the bundle price by the bundle size and round up to whole copper once the items reach your bags: 4 items for 101c save 26c each.
- **Auction buyouts** save the single-item buyout on individual or grouped listings, or divide the confirmed server total by quantity and round up to whole copper on multi-tier commodity purchases: 1 ore at 9c and 2 at 15c save 13c each.
- Free items, currency or barter purchases, buybacks, bids below buyout, failed or cancelled crafts and crafts with missing reagent prices leave the saved record unchanged.
- **Profit** rounds the 5% faction auction fee up to whole copper once per sale and subtracts both the fee and total item cost, excluding deposits and postage. At 2s 48c per Bronze Bar (break-even 2s 62c for one), selling 1 at 3s 14c earns 50c while selling 14 together earns **7s 4c**. **Neutral auction houses charge 15%**, while LastCost always assumes 5%: an item bought for 90s and listed at 1g shows a 5s profit even though a neutral sale loses 5s.

Follows your WoW client language across English, Russian, German, French, Italian, Spanish (Spain and Latin America), Portuguese, Korean, Simplified Chinese and Traditional Chinese, falling back to English.
