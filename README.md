# <img src="docs/images/icon.png" width="32" height="32" align="absmiddle" alt=""> LastCost

LastCost remembers what each item last cost you to craft or buy on your market in WoW Forever 1.60.1 and shows your net profit after the 5% auction fee in item tooltips and auction sale forms.

## Setup

Copy the `LastCost` folder into `_forever_\Interface\AddOns` and restart WoW.

- **Standalone:** records gold-only vendor purchases and instant auction buyouts, shows saved costs in item tooltips and calculates profit at your entered buyout on Blizzard's **Sell** tab.
- **With Auctionator or TradeSkillMaster:** also records crafting costs, estimates market profit while holding **Shift** on an item tooltip and marks profitable items in **Auctionator** (**Selling** and **Cancelling**; if you post from TradeSkillMaster, switch to **WoW UI** for the sale form calculation).

In **Options > AddOns > LastCost**, **Preferred price source** selects which pricing addon is queried first (**Auctionator** by default, falling back to the other per item or reagent without altering saved costs; TradeSkillMaster requires AuctionDB data for auction prices). Hover over the dropdown to check price source status.

## Tooltips and selling

![Compact item tooltip](docs/images/tooltip.png) ![Expanded item tooltip with Shift held](docs/images/tooltip-shift.png)

Compact tooltips show how the item was last obtained (`Crafted`, `Vendor` or `Auction`), the character's class-colored first name, age in days and unit cost. Hold **Shift** to see the full character name, local date and time, total cost for matching copies in your bags (excluding equipped items, bank storage and mail) and estimated market profit with unit return `%` and a trailing marker that follows the bag total when shown. Gear variants share the base item's saved cost while using variant-specific market prices and bag counts.

![Blizzard Sell tab](docs/images/blizzard-sell.png)

![Auctionator Selling tab](docs/images/auctionator-selling.png)

Both **Blizzard Sell** and **Auctionator Selling** show saved unit cost and total profit with return `%` for the entered buyout and quantity (hiding profit when either field is empty). Bag items in **Auctionator Selling** (independent of buyout edits) and checked auctions in **Auctionator Cancelling** (updated from undercut scans until the next scan or closing the auction house) display a green up-arrow for profit, red down-arrow for loss or gray `=` for break-even. Public listings stay unmarked.

## How costs and profit are calculated

Characters on the same account and market share one saved cost per base item, and each confirmed craft, vendor purchase or auction buyout replaces the previous record:

- **Crafting** sums current reagent prices (the cheaper of auction or vendor in the first addon that has a price, including materials you already own), divides by the midpoint of the recipe output range and rounds up to whole copper (bonus output does not change the cost).
- **Vendor purchases** paid entirely in gold divide the bundle price by the bundle size and round up to whole copper once the items arrive in your bags (4 items for 101c save 26c each).
- **Auction buyouts** save the single-item buyout on individual or grouped listings, or divide the confirmed server total by quantity and round up to whole copper on multi-tier commodity purchases (1 ore at 9c and 2 at 15c save 13c each).
- Free items, currency or barter purchases, buybacks, bids below buyout, failed or cancelled crafts and crafts with missing reagent prices leave the saved cost, source and date unchanged.
- **Profit** rounds the 5% faction auction fee up to whole copper once per sale, then subtracts the fee and the cost of all items sold (excluding deposits and postage). If Bronze Bars cost 2s 48c each (break-even 2s 62c for one), selling 1 at 3s 14c earns 50c while selling 14 together earns **7s 4c**. **Neutral auction houses charge 15%** while LastCost always assumes 5%, so an item bought for 90s and listed at 1g shows a 5s profit even though a neutral sale loses 5s.

Follows your client language across 11 locales (`enUS`, `ruRU`, `deDE`, `frFR`, `itIT`, `esES`, `esMX`, `ptBR`/`ptPT`, `koKR`, `zhCN`, `zhTW`), falling back to English.
