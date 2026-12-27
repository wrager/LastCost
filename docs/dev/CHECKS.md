# Verification and release checks

Target environment: WoW Forever 1.60.1.71542 (`Interface: 16001`), Auctionator 361 and TradeSkillMaster 4.15.15. Automated suites simulate frames and APIs; see [tasks.md](tasks.md) for current task ordering, and record the tested commit and player results below (leaving unavailable checks open).

## In-game checks (player only)

**Do not press Enter in a sale form, post an auction or click a cancellation row while testing.**

- [ ] **Install, migration and settings:** copy `LastCost` into `_forever_\Interface\AddOns` and restart WoW. Confirm the silver-coin paperclip icon, localized description and shared `Auctions` category alongside Auctionator. Optionally test legacy `0.2.0` migration on a separate backup copy of `SavedVariables\LastCost.lua` (`LastCostDB` / `LastCostSettings`) without overwriting live saves (`LastCost: Crafted`). With neither pricing addon enabled, check the **Preferred price source** tooltip under **Options > AddOns > LastCost**, open the dropdown and search Options for `discord` (clearing the search without signing in) with no `ADDON_ACTION_FORBIDDEN` error.
- [ ] **Standalone purchases and Blizzard Sell:** disable Auctionator and TradeSkillMaster. Buy a single item and a gold bundle from a vendor (e.g. 4 for 101c -> 26c each under `LastCost: Vendor` once delivered to bags), confirming free items, buybacks and currency/barter purchases leave records unchanged. Test a multi-tier commodity buyout (`ceil(total / quantity)`, e.g. 1 at 9c + 2 at 15c -> 13c each, or 4 for 62c -> 16c), a grouped single-item buyout (600c buyout -> 600c regardless of group size) and a bid below buyout (`LastCost: Auction`), verify profit math on Blizzard's **Sell** tab (including clearing buyout while a bid remains), and confirm crafting a purchased item leaves its purchase record intact when pricing addons are off.
- [ ] **Pricing sources and crafting:** test Auctionator alone, TradeSkillMaster alone (switching to **WoW UI** for sale forms, with and without AuctionDB data, and confirming TSM's custom window has no LastCost panel or bag markers) and both together (switching **Preferred price source** updates **Shift** profit and market markers across restarts without altering saved costs). Craft in Blizzard and TSM with selectable reagents, multi-output yield (2 Iron Buckles from 1 Iron Bar, shared with a banker on the same market), an interrupted series and an unpriced required reagent on a purchased item (confirming the previous cost, source and date survive). With Auctionator preferred, buy out the cheapest Copper Ore tier and smelt 1 Copper Bar before re-scanning to confirm the craft uses the active reagent quote at craft time and stays fixed after a later scan.
- [ ] **Tooltips and gear variants:** check one compact row (source, class-colored first name, age `(Xd)` and unit cost) across craft, vendor and auction items, then hold and release **Shift** without moving the mouse to check `(xN)` bag totals (split/recombined stacks, excluding mail, bank and equipped items), full name + local date/time row and market profit row (white amounts with one trailing green up-arrow, red down-arrow or gray `=` following the bag total when shown). Compare two matching and one differing stat-variant vests after item data loads, and test Shift over mail/addon extra tooltip lines and a recipe with a nested item tooltip (no missing, swapped or duplicated rows).
- [ ] **Sale headers, Cancelling and long locales:** compare unit cost and total profit with `%` (`+20.3%` in `esMX` vs `+20,3%` in `esES` for 14 Bronze Bars at 2s 48c -> 3s 14c; empty or zero inputs hide profit; neutral AH shows the 5% estimate against the 15% cut without posting) across gear and commodities (`1`, `2`, `20+` and **Max**) in **Blizzard Sell** and **Auctionator Selling**, confirming buyout edits leave **Selling** bag markers unchanged. Check `ruRU`, `deDE`, `frFR` and `esES` with vendor labels and large gold amounts in Blizzard's `320px` header and long gear names beside **Refresh** / above **Deposit** in Auctionator. With TSM preferred, run an undercut scan in **Auctionator Cancelling** (checked rows use scanned minimum or hide when no buyout exists; scrolling, sorting, tab switches and reopening clear stale markers; public listings stay unmarked).
- [ ] **Screenshots:** refresh cropped `docs/images/tooltip.png`, `docs/images/tooltip-shift.png`, `docs/images/blizzard-sell.png` and `docs/images/auctionator-selling.png` for the current UI and verify them in [README.md](../../README.md).

## Automated checks

Requires a full Git clone and Node.js 22.2.0 or newer (adjust `WOW_ADDONS_DIR` for your installation; without it `npm test` skips the two installed suites, and a failed build leaves any previous ZIP in `dist/` untouched):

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

## Release checklist (`v0.3.0`)

- [ ] Complete the player in-game checks and screenshot updates above on the clean release candidate commit, then run `npm run build:release` with `WOW_ADDONS_DIR` set before tagging (`installed` and `tsm-installed` must both pass; the pre-push hook re-runs them when pushing a `vX.Y.Z` tag).
- [ ] Match `0.3.0` across `package.json`, `package-lock.json` and `LastCost/LastCost.toc`, and prepare a draft GitHub release for `v0.3.0` with concise English release notes, the verified `dist/LastCost-0.3.0.zip` and its SHA-256 checksum.
- [ ] Verify a clean install and an upgrade preserving `LastCostDB`, check the CurseForge channel, game version (`1.60.1`) and optional dependencies (`Auctionator`, `TradeSkillMaster`), and adapt upload retries from `sbg-scout` so retries neither overwrite files nor duplicate uploads.
- [ ] Have the author review the final CurseForge avatar (`docs/images/icon.png`), description (without the README heading `<img>`), screenshots, release notes and archive.
- [ ] Obtain separate explicit approval before publishing on CurseForge.

🤖 Generated with Gemini 4 Carbon (High)
