# Technical notes and auction integrations

LastCost observes confirmed purchases and crafts, reads pricing APIs and renders cost and profit on sale forms without starting scans, editing inputs, posting or cancelling auctions. [LastCost.toc](../../LastCost/LastCost.toc) restricts loading to WoW Forever (`camelot`, interface 16001) and keeps per-module game-type tags on shared modules. Only external boundaries use `pcall`: Auctionator and TradeSkillMaster price reads plus `TSM_API.ToItemString` in [Prices.lua](../../LastCost/Core/Prices.lua), and `C_TradeSkillUI.GetRecipeSchematic` in [Crafts.lua](../../LastCost/Core/Mainline/Crafts.lua) and [Tooltips.lua](../../LastCost/UI/Mainline/Tooltips.lua). Secret-value checks are limited to item tooltips, bag slot IDs, spellcast/item-load payloads and player identity.

## Storage and market keys

[Store.lua](../../LastCost/Core/Store.lua) keeps one record at `LastCostDB[market][itemID]` (`version = 1`) with a positive whole-copper `cost`, `source` (`craft`, `vendor` or `auction`) and optional `date`, `player` and `class`, validating entries once on world entry.

[Market.lua](../../LastCost/Core/Forever/Market.lua) keys markets as `<region>:<realm> <faction>`. When `RegionalUniqueNamesEnabled()` is active, `C_GameRules.IsGameRuleActive` maps the server ruleset (`PvP`, `RPPvP`, `RP`, `HC` or `PvE`) in Auctionator's Forever precedence order; otherwise it selects the alphabetically first connected or normalized realm name. Neutral auction houses share the faction market key.

## Confirmation contracts

- **Crafts ([Crafts.lua](../../LastCost/Core/Mainline/Crafts.lua)):** `UNIT_SPELLCAST_*` events register for `"player"` only, and reagent choices are copied synchronously in `CraftRecipe` before TradeSkillMaster clears its tables. `UNIT_SPELLCAST_FAILED` and `UNIT_SPELLCAST_FAILED_QUIET` pass `castBarID` as their 4th argument, so handlers pass `interrupted = false` explicitly.
- **Vendors ([Merchant.lua](../../LastCost/Core/Mainline/Merchant.lua)):** `BuyMerchantItem` queues gold-only purchases against the bag count at click time (aborting if any slot ID is unreadable) and confirms arrivals on `BAG_UPDATE_DELAYED` within 5 seconds. `BuybackItem` clears that item's queue.
- **Auction event scope ([Events.lua](../../LastCost/UI/Events.lua), [Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua)):** purchase confirmation events, `AUCTION_HOUSE_AUCTION_CREATED` and `UI_ERROR_MESSAGE` register only while the auction house is open.
- **Commodities ([Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua)):** `StartCommoditiesPurchase` opens a 10-second quote window for `COMMODITY_PRICE_UPDATED` (`ceil(total / quantity)`), and a matching `ConfirmCommoditiesPurchase` opens a fresh 10-second window for `COMMODITY_PURCHASE_SUCCEEDED`. `CancelCommoditiesPurchase` clears only `quoteAttempt` because Blizzard's confirmation dialog cancels its quote on hide right after submitting the order.
- **Item buyouts ([Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua)):** search results and bids index `auctionID` buyouts (falling back to `GetAuctionInfoByID` inside `PlaceBid`), confirming bids with `bidAmount >= buyoutAmount` on `AUCTION_HOUSE_PURCHASE_COMPLETED` or `AuctionWon` within 10 seconds.

## Blizzard, Auctionator 361 and TradeSkillMaster 4.15.15

- **Tooltips and Blizzard Sell ([Tooltips.lua](../../LastCost/UI/Mainline/Tooltips.lua), [Blizzard.lua](../../LastCost/UI/ModernAH/Blizzard.lua)):** currency uses `GetMoneyString(..., true)` for thousand separators and colorblind mode. Tooltips shrink their leading spacer line to `6pt`, restoring the line font and rebinding the pooled `FontObject` on `OnTooltipCleared`, truncate player names over 4 UTF-8 characters with `...` (down to 3 characters) against the tooltip's natural width, and pre-reserve a hidden profit row per item block when a pricing addon is active so delayed prices and **Shift** stack toggles update in place across nested recipe tooltips. Blizzard **Sell** reads `PriceInput:GetAmount()` directly (avoiding `GetTotalPrice()`'s bid fallback), hooks `UpdateTotalPrice` for commodity stack updates and defers frame creation during combat lockdown.
- **Auctionator ([Auctionator.lua](../../LastCost/UI/ModernAH/Auctionator.lua), [Prices.lua](../../LastCost/Core/Prices.lua)):** strips non-alphanumeric `|cn...:` color prefixes before `GetAuctionPriceByItemLink`. On Forever, Auctionator builds its localized gear suffix index lazily when sample item `10259` loads without firing a database callback, so LastCost subscribes via `ContinueOnItemLoad` on `10259` and `ITEM_DATA_LOAD_RESULT` for saved items.
- **TradeSkillMaster ([Prices.lua](../../LastCost/Core/Prices.lua)):** converts variant links via `TSM_API.ToItemString` and queries `TSM_API.GetCustomPriceValue` for `DBMinBuyout` and reagent `vendorBuy`, leaving TradeSkillMaster's custom window untouched.

[Open tasks](tasks.md) | [Verification and release checks](CHECKS.md)

🤖 Generated with Gemini 4 Carbon (High)
