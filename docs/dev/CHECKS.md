# LastCost verification and release checks

Use WoW Forever 1.60.1.71542, interface 16001, Auctionator 361 and TradeSkillMaster 4.15.15.

## In-game checks for the player

Record the tested commit and the player's results here. Use one character and market for all four pricing setups. Leave unavailable checks open. Automated tests cannot verify the live interface.

**Do not press Enter in a sale form, post an auction or click a cancellation row.** Use existing listings and purchases you already plan to make.

### Installation and pricing

- [ ] Copy `LastCost` into `_forever_\Interface\AddOns` and restart WoW. Look for a silver coin with a gold paperclip, the translated description and the same **Auctions** category as Auctionator.
- [ ] For an optional migration check, close WoW and prepare a separate `SavedVariables\LastCost.lua` copy with the variable names `LastCostDB` and `LastCostSettings`. Preserve both the original and the live save. Verify a legacy cost under `LastCost: Crafted`.
- [ ] **Neither addon.** Check the **Preferred price source** tooltip under **Options > AddOns > LastCost**. It should explain which features need prices. Open the dropdown, search Options for `discord` and clear the search without signing in. Note missing Discord settings or any `ADDON_ACTION_FORBIDDEN` error.
- [ ] **Auctionator only.** Enter the same quantity and unit buyout in Blizzard **Sell** and Auctionator **Selling**. Compare the unit cost and total profit.
- [ ] **TradeSkillMaster only.** Switch to Blizzard with **WoW UI**. Check the same sale with and without AuctionDB data for this market. Without a quote, the saved cost and manual calculation remain available. Check that the TradeSkillMaster window has no LastCost panel or bag markers.
- [ ] **Both addons.** Check the translated setting and help. Switch from the default Auctionator to TradeSkillMaster for an item with different prices. Shift profit and market markers should follow the choice across restarts. The saved cost stays fixed.

### Purchases and crafts

- [ ] With both pricing addons off, buy one item and a bundle from a vendor for gold. Check `LastCost: Vendor` after delivery. Four items for 101c cost 26c each. Buybacks, free items, currency and barter purchases must leave records unchanged.
- [ ] Buy out an item in Blizzard's auction house and collect it. Check `LastCost: Auction` and verify that Blizzard **Sell** calculates profit without a pricing addon. Craft the same item and confirm its purchase cost and source survive.
- [ ] Repeat buyouts in Auctionator and TradeSkillMaster. Use Blizzard for unsupported purchases. For commodities spanning two tiers, divide the confirmed total by quantity and round up to whole copper. One at 9c and two at 15c cost 13c each. Four for 62c cost 16c each.
- [ ] Buy one item from a grouped listing. For a 600c buyout, expect a 600c cost regardless of group size. A bid below buyout must leave a prior record unchanged.
- [ ] Craft in Blizzard and TradeSkillMaster. Check selected reagents and interrupt a series. Only completed crafts with known costs count. Craft two Iron Buckles from one Iron Bar. Each should cost half the bar price rounded up. Verify the same cost on a banker in this market.
- [ ] Complete a craft for a purchased item when neither enabled source can price a required reagent. Verify the previous purchase cost, source and date remain intact.
- [ ] Prefer Auctionator and scan Copper Ore. Record the lowest listing and Auctionator's tooltip price. Buy the cheapest tier, wait for the list to refresh and note the new minimum. Leave this open unless a higher offer remains.
  1. Collect the ore without searching, scanning or opening **Selling**. Record the tooltip quote just before smelting one Copper Bar.
  2. Unless a vendor is cheaper, expect the bar to cost that quote. If listings rise from 1s 90c to 5s while the tooltip still reads 1s 90c, expect 1s 90c.
  3. Scan again. The saved bar cost should stay fixed.

### Tooltips and auctions

- [ ] Hover over a crafted item and both purchase types. Check one compact row with source, class-colored first name, age and unit cost. Hold Shift for the full name and local date and time. Expect a final profit row only with a market price. Release Shift without moving the mouse to restore the compact row.
- [ ] Split and recombine a stack. Check that Shift shows the same `(xN)` total across bags and excludes mail, bank storage and equipped items. Compare two matching vests and one with different stats. After item data loads, check separate quotes, counts and markers without reopening the list.
- [ ] Toggle Shift over a mail attachment or bag item with an extra line from another addon. Check that the extra line survives. Note whether it separates unit cost from the character and date. Repeat on a recipe with a nested item tooltip. Check for missing, duplicated or swapped costs.
- [ ] Try gear and commodities in both sale tabs. Type prices and quantities without leaving the fields. Try one, two, a stack of 20 or more and **Max**. Zero or empty values hide profit and percentage but keep unit cost. Clear Blizzard's buyout with a bid present and check the same result.
- [ ] Apply the 5% fee once per sale, rounding the fee up. For Bronze Bars costing 2s 48c each, a 3s 14c buyout earns 50c for one and 7s 4c for 14. In both sale forms, check `+20.3%` in `esMX` and `+20,3%` in `esES` for 14. One bar breaks even at 2s 62c and loses 20c at 2s 40c.
- [ ] At a neutral auction house, compare the fixed 5% estimate with the 15% cut. For a 90s cost and a 1g buyout the form shows a 5s profit, while the actual sale would lose 5s. Leave the item unposted.
- [ ] Check white amounts and one trailing marker in both sale tabs and on Shift. Expect a green up-arrow for profit, a red down-arrow for loss or a gray `=` for break-even. The marker follows the total when shown. Editing the buyout must leave **Selling** bag markers unchanged.
- [ ] In `ruRU`, `deDE`, `frFR` and `esES`, check vendor labels and large gold amounts in Blizzard's 320-pixel header. In Auctionator, check short and long gear names beside **Refresh**, a clear gap above **Deposit** and no overlapping text.
- [ ] Prefer TradeSkillMaster. In Auctionator **Cancelling**, compare a crafted auction's marker with the market price. Scan for undercuts. Only checked lots should use the scanned minimum or lose their marker if no buyout exists. Start another scan or reopen the auction house to clear results.
- [ ] Scroll, sort, switch tabs and reopen the auction house. Check for stale or duplicate markers in **Selling** and **Cancelling**. Public results must stay unmarked, including your own and mixed listings.
- [ ] Refresh the cropped in-game screenshots in `docs/images/` and check them in the [README](../../README.md). Include `tooltip.png`, `tooltip-shift.png`, `blizzard-sell.png` and `auctionator-selling.png`.

## Automated checks

Use Node.js 22.2.0 or newer in a full Git clone. Run from the repository root and adjust the AddOns path for your installation.

```powershell
npm ci --ignore-scripts
npm run hooks:install
npm run test:language
npm run check:language -- branch (git branch --show-current)
npm run check:language -- history HEAD
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm test
npm run test:lua -- installed tsm-installed
npm run test:lua -- --client camelot --list
npm run build:release
```

Without `WOW_ADDONS_DIR`, `npm test` skips the installed suites. A failed build may leave an older ZIP in `dist/`.

## Release checklist for v0.3.0

- [ ] Complete the player checks and screenshots on the release candidate. From that clean commit run `npm run build:release` before tagging. Require both `installed` and `tsm-installed` to pass. The pre-push hook repeats them when pushing a version tag.
- [ ] Match `0.3.0` in `package.json`, `package-lock.json` and `LastCost/LastCost.toc`. Prepare a draft GitHub release for `v0.3.0` with short English notes, the verified `dist/LastCost-0.3.0.zip` and its SHA-256 checksum.
- [ ] Test a clean install and an upgrade preserving `LastCostDB`. Check the CurseForge channel, game version 1.60.1 and optional dependencies Auctionator and TradeSkillMaster. Adapt retries from `sbg-scout` and verify they neither overwrite files nor duplicate uploads.
- [ ] Have the author review the final CurseForge description, screenshots, notes and archive.
- [ ] Obtain separate explicit approval before publishing on CurseForge.

🤖 Generated with GPT 6.3 Astra and Gemini 4 Carbon (High) and GPT 6.2 Sol
