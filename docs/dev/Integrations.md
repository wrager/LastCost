# LastCost integrations on WoW Forever

The [TOC](../../LastCost/LastCost.toc) loads modules through game-type filters. Only WoW Forever loads `UI/Events.lua` under `camelot` and interface 16001. LastCost does not start scans, edit prices, post auctions or cancel them.

## Markets and records

[Market.lua](../../LastCost/Core/Forever/Market.lua) builds `<region>:<realm> <faction>` keys. With regional unique names and the rules API, the realm is the Auctionator ruleset. PvP takes precedence and becomes RPPvP on roleplaying realms. Otherwise the order is RP, HC and PvE. Without regional rules, the first connected realm in alphabetical order or the normalized realm name preserves legacy keys. Neutral auctions share the faction market.

[Store.lua](../../LastCost/Core/Store.lua) keeps one record at `LastCostDB[market][itemID]` in schema version 1. The record holds a positive whole-copper `cost`, a `source` of `craft`, `vendor` or `auction`, and optional `date`, `player` and `class` fields. Opening a market drops incomplete or corrupt costs, defaults unknown sources to craft and migrates legacy `crafter` and `crafterClass` fields. An invalid timestamp drops only the date. New writes go through `SaveRecord`.

## Recording costs

- [Crafts.lua](../../LastCost/Core/Mainline/Crafts.lua) captures the selected reagents and prices them at each successful player cast. Both failure events supply a fourth argument, `castBarID`. The handlers discard it so an immediate rejection cannot be mistaken for an interruption. A missing reagent price leaves the previous record intact.
- [Merchant.lua](../../LastCost/Core/Mainline/Merchant.lua) queues gold purchases by item against the bag count at `BuyMerchantItem`. Each expected increase on `BAG_UPDATE_DELAYED` advances the baseline. Entries expire after five seconds. `BuybackItem` clears the matching queue so returned items cannot confirm purchases.
- [Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua) keeps the item and quantity from `StartCommoditiesPurchase` for ten seconds. On `COMMODITY_PRICE_UPDATED` the unit cost is `ceil(total / quantity)`. A matching confirmation starts a fresh ten-second window for `COMMODITY_PURCHASE_SUCCEEDED`. The confirmation dialog cancels its quote as it closes, so that cancellation preserves the submitted order. Failure or auction house closure clears both states.
- Item search events supply an item key. Search results and bids index the unit buyout by `auctionID`. The `PlaceBid` hook falls back to `GetAuctionInfoByID` and queues only bids that reach buyout. A matching `AUCTION_HOUSE_PURCHASE_COMPLETED` or an `AuctionWon` notification confirms the purchase within ten seconds. A normal bid, an error or closing the auction house clears it.

## Prices and sale forms

[Prices.lua](../../LastCost/Core/Prices.lua) tries the preferred source for each item or reagent and falls back when it returns no usable price. Price API errors allow the same fallback. UI errors go to the game's Lua error handler.

### Blizzard

[Blizzard.lua](../../LastCost/UI/ModernAH/Blizzard.lua) reads `PriceInput:GetAmount()` because `GetTotalPrice()` can fall back to a bid. Hooking `UpdateTotalPrice` picks up the final commodity quantity. Combat lockdown defers creation of new anchors.

### Auctionator 361

[Auctionator.lua](../../LastCost/UI/ModernAH/Auctionator.lua) watches visible Selling and Cancelling frames. Selling uses the entered unit buyout and quantity. Bag markers use market prices. Database callbacks and `Database:SetPrice` catch delayed updates. On Cancelling, `UndercutStatus` overrides the market price for each `rowData.id` until the next scan or auction house closure. A scan with no buyout stores `false` to suppress a stale price.

The v1 API supplies `GetAuctionPriceByItemLink`, `GetAuctionPriceByItemID` and `GetVendorPriceByItemID`. For links with a missing or unsupported color prefix, the full item string preserves the variant. Loading sample item `10259` builds Auctionator's localized gear suffix index without a database callback. LastCost uses `ContinueOnItemLoad` for that sample and `ITEM_DATA_LOAD_RESULT` for saved items to refresh tooltips and markers. If the sample changes, update the [installed module check](../../tests/installed.lua).

### TradeSkillMaster 4.15.15

LastCost uses `TSM_API.ToItemString` for variants and `TSM_API.GetCustomPriceValue` for the current market's `DBMinBuyout` and reagent `vendorBuy` prices. Vendor data can still be available without AuctionDB. LastCost leaves TradeSkillMaster's auction window untouched.

[Verification and release checklist](CHECKS.md)

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High) and GPT 6.2 Sol
