# LastCost

LastCost remembers what it last cost you to craft or buy an item in WoW Forever 1.60.1. Enter a buyout and quantity to see how much you would earn or lose after the auction fee.

## Setup

Copy the `LastCost` folder into `_forever_\Interface\AddOns` and restart WoW.

LastCost works on its own for gold-only vendor purchases and instant auction buyouts. You can check saved costs in item tooltips and try different prices on Blizzard's **Sell** tab.

Enable **Auctionator** or **TradeSkillMaster** to record crafting costs and estimate profit at market prices. Under **Options > AddOns > LastCost**, choose a **Preferred price source**. LastCost checks Auctionator first by default and tries the other addon if a price is missing. TradeSkillMaster needs AuctionDB data for your market to estimate auction prices. Changing sources leaves saved costs intact.

## Item tooltips

![Compact item tooltip](docs/images/tooltip.png) ![Expanded item tooltip with Shift held](docs/images/tooltip-shift.png)

The cost line shows how you got the item, which character recorded it, how many days ago and the cost per item. Hold **Shift** to see the full name, local date and time, and totals for matching copies in your bags. Equipped items, bank storage and mail are excluded.

With a market price, **Shift** also shows estimated profit. The percentage is for one item. The arrow follows the bag total when shown. Gear variants share a saved cost, but their market prices and bag counts can differ.

## Selling at auction

![Blizzard Sell tab](docs/images/blizzard-sell.png)

![Auctionator Selling tab](docs/images/auctionator-selling.png)

Blizzard **Sell** and Auctionator **Selling** show the saved unit cost and the profit for your entire sale. The percentage compares that profit with the cost of the selected quantity. Clear the buyout or quantity to see just the unit cost. If you use TradeSkillMaster, switch to **WoW UI** for the sale calculation.

A green up-arrow means profit, a red down-arrow means loss and a gray `=` means you break even. Auctionator's **Selling** bag markers follow the market price even while you edit your buyout. On **Cancelling**, an undercut scan uses the lowest buyout found for each checked auction. Starting another scan or closing the auction house clears those results. Public listings stay unmarked.

## How LastCost saves costs

Characters on the same account and market share one cost per item. A new purchase or craft replaces it only when LastCost can determine the price.

- **Crafting** includes materials you already own. For each reagent, LastCost takes the cheaper available vendor or auction price from the first addon with a price. It divides the total by the midpoint of the recipe's output range and rounds up to whole copper. Bonus items do not change the cost. If the craft fails, you cancel it or a reagent price is missing, the previous cost, source and date stay in place.
- **Vendor purchases** count when the items arrive in your bags. A bundle of four for 101c costs 26c each after rounding up. Free items, buybacks, barter and purchases that require another currency leave the record unchanged.
- **Auction buyouts** use the price of one item even when the listing groups several offers. For commodities bought at different prices, LastCost divides the confirmed total by the quantity and rounds up. One piece of ore at 9c and two at 15c cost 13c each on average. Bids below buyout do not count.

## Auction fees

LastCost rounds the 5% fee up to whole copper once per sale, then subtracts the fee and the cost of all items sold. Deposits and postage are excluded. If Bronze Bars cost 2s 48c each, you break even at 2s 62c for one. At 3s 14c each, selling one earns 50c and selling 14 together earns **7s 4c**.

**Neutral auction houses charge 15%.** LastCost always assumes 5%. If an item costs 90s and sells for 1g, the estimate shows a 5s profit even though you lose 5s.

LastCost follows your client language. It supports English, Russian, German, French, Italian, Spanish for Spain and Mexico, Brazilian Portuguese, Korean, Simplified Chinese and Traditional Chinese. European Portuguese uses Brazilian Portuguese. Other locales use English.
