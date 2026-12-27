# Technical notes and auction integrations

LastCost observes confirmed purchases and crafts, reads pricing APIs and renders cost and profit on sale forms without starting scans, editing inputs, posting or cancelling auctions. The [TOC](../../LastCost/LastCost.toc) loads modules through client game-type filters and starts [Events.lua](../../LastCost/UI/Events.lua) only on WoW Forever (`camelot`, interface 16001). External addon and client calls are isolated with `pcall`, while LastCost's own UI errors pass directly to WoW's Lua error handler.

## Storage and market keys

[Store.lua](../../LastCost/Core/Store.lua) keeps one record at `LastCostDB[market][itemID]` (`version = 1`) with a positive whole-copper `cost`, `source` (`craft`, `vendor` or `auction`) and optional `date`, `player` and `class`. `OpenMarket` validates records once on world entry, drops incomplete or corrupt entries, clears invalid timestamps without discarding the cost and migrates legacy `0.2.0` `crafter` and `crafterClass` fields while removing `complete`.

[Market.lua](../../LastCost/Core/Forever/Market.lua) keys markets as `<region>:<realm> <faction>`. When `RegionalUniqueNamesEnabled()` is active, `C_GameRules.IsGameRuleActive` maps the server ruleset (`PvP`, `RPPvP`, `RP`, `HC` or `PvE`) in the same precedence order as Auctionator's Forever database; otherwise it uses the alphabetically first connected realm or normalized realm name so legacy keys still resolve standalone. Neutral auction houses share the faction market key.

## Purchase and craft confirmation contracts

- **Crafts ([Crafts.lua](../../LastCost/Core/Mainline/Crafts.lua)):** `UNIT_SPELLCAST_*` events are registered for `"player"` only, and reagent choices are copied synchronously before TradeSkillMaster clears its tables. Because `UNIT_SPELLCAST_FAILED` and `UNIT_SPELLCAST_FAILED_QUIET` pass `(unit, castGUID, spellID, castBarID)`, their handlers explicitly forward `interrupted = false` instead of `castBarID`. Crafts without a valid reagent total leave existing records untouched.
- **Vendors ([Merchant.lua](../../LastCost/Core/Mainline/Merchant.lua)):** `BuyMerchantItem` queues gold-only purchases against the bag count at click time (filtering slots via `GetContainerItemID` before allocating `GetContainerItemInfo`) and confirms each arrival on `BAG_UPDATE_DELAYED` within 5 seconds. `BuybackItem` clears that item's queue so buybacks cannot confirm a purchase.
- **Commodities ([Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua)):** `StartCommoditiesPurchase` tracks the item and quantity for 10 seconds, `COMMODITY_PRICE_UPDATED` computes `ceil(total / quantity)` and a matching `ConfirmCommoditiesPurchase` opens a fresh 10-second window for `COMMODITY_PURCHASE_SUCCEEDED`. `CancelCommoditiesPurchase` clears only `quoteAttempt` because Blizzard's confirmation dialog cancels its quote on hide right after submitting the order.
- **Item buyouts ([Purchases.lua](../../LastCost/Core/ModernAH/Purchases.lua)):** search results and bids index `auctionID` to unit `buyoutAmount` (falling back to `GetAuctionInfoByID` inside `PlaceBid`), queueing bids where `bidAmount >= buyoutAmount` and confirming on a matching `AUCTION_HOUSE_PURCHASE_COMPLETED` or `AuctionWon` notification within 10 seconds.

## Blizzard, Auctionator 361 and TradeSkillMaster 4.15.15

- **Blizzard ([Blizzard.lua](../../LastCost/UI/ModernAH/Blizzard.lua)):** reads `PriceInput:GetAmount()` directly on `ItemSellFrame` and `CommoditiesSellFrame` (since `GetTotalPrice()` falls back to bid when buyout is empty), hooks `UpdateTotalPrice` so commodity stack counts settle first and defers frame creation during combat lockdown.
- **Auctionator ([Auctionator.lua](../../LastCost/UI/ModernAH/Auctionator.lua), [Prices.lua](../../LastCost/Core/Prices.lua)):** queries `GetAuctionPriceByItemLink`, `GetAuctionPriceByItemID` and (for reagents) `GetVendorPriceByItemID`, stripping non-alphanumeric `|cn...:` color prefixes while preserving full `item:...` variant strings. On Forever, Auctionator builds its localized gear suffix index lazily when sample item `10259` loads without firing a database callback, so LastCost subscribes via `ContinueOnItemLoad` on `10259` (verified in [installed.lua](../../tests/installed.lua)) and `ITEM_DATA_LOAD_RESULT` for saved items. Hidden frames and closed auction updates are skipped. On **Cancelling**, `UndercutStatus` overrides the database quote per `rowData.id` (storing `false` when no buyout is found) until the next scan or window close.
- **TradeSkillMaster ([Prices.lua](../../LastCost/Core/Prices.lua)):** converts variant links with `TSM_API.ToItemString` and queries `TSM_API.GetCustomPriceValue` for the current market's `DBMinBuyout` and reagent `vendorBuy` prices (available even without AuctionDB), leaving TradeSkillMaster's custom auction window untouched.

[Open tasks](tasks.md) | [Verification and release checks](CHECKS.md)

🤖 Generated with Gemini 4 Carbon (High)
