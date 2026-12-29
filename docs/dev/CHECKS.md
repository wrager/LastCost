# Verification and release checks

Target environment: WoW Forever 1.60.1.71542 (`Interface: 16001`), Auctionator 361 and TradeSkillMaster 4.15.15. Automated suites simulate frames and APIs; only the player runs in-game checks. See [tasks.md](tasks.md) for task ordering, record the tested commit SHA and player results below and leave unavailable checks open.

## In-game checks (player only)

**Do not press Enter in a sale form, post an auction or click a cancellation row while testing.**

- [ ] **Install and settings**
  - Copy `LastCost` into `_forever_\Interface\AddOns` and restart WoW. Confirm the silver-coin paperclip icon, localized description and shared `Auctions` category next to Auctionator.
  - Disable both pricing addons, open **Options > AddOns > LastCost**, verify the **Preferred price source** tooltip (hint plus inactive status) and open the dropdown.
  - Search Options for `discord` and clear the search without signing in: no `ADDON_ACTION_FORBIDDEN` error.
- [ ] **Standalone purchases and Blizzard Sell** (Auctionator and TradeSkillMaster disabled)
  - Vendor: buy a single item and a gold bundle (4 for 101c saves 26c each under `LastCost: vendor` once delivered to bags). Confirm free items, buybacks and currency or barter purchases leave saved records unchanged.
  - Auction (`LastCost: auction`): test a multi-tier commodity buyout (`ceil(total / quantity)`: 1 at 9c + 2 at 15c -> 13c each, or 4 for 62c -> 16c), a grouped single-item buyout (600c unit buyout -> 600c) and a bid below buyout (record unchanged).
  - Verify profit math, thousand-separated coin formatting and `ENABLE_COLORBLIND_MODE` text coins on Blizzard's **Sell** tab (clearing buyout while a bid remains hides profit), and confirm crafting without a pricing addon preserves the purchase record.
- [ ] **Pricing priority and crafting**
  - Test Auctionator alone, TradeSkillMaster alone (using **WoW UI** for sale forms, with and without AuctionDB data, confirming TSM's custom window has no LastCost panel or bag markers) and both together (switching **Preferred price source** updates **Shift** profit and markers across restarts without altering saved costs).
  - Craft in Blizzard and TSM with selectable reagents, multi-output yield (2 Iron Buckles from 1 Iron Bar, shared with a banker on the same market), an interrupted series and an unpriced required reagent on a purchased item (previous cost, source and date survive).
  - With Auctionator preferred, buy out the cheapest Copper Ore tier and smelt 1 Copper Bar before re-scanning: confirm the craft uses the active reagent quote at craft time and stays fixed after a later scan.
- [ ] **Tooltips, nested recipes and gear variants**
  - Check the half-height spacer and one compact row (`LastCost: crafted` / `vendor` / `auction` with class-colored first name and muted `(Xd)` age on the left, unit cost on the right, including `(1 g)` in `itIT`) across craft, vendor and auction items.
  - Hold and release **Shift** without moving the mouse: verify row 1 keeps the name and age without shifting, grouped cost and colored `amount (percent%)` profit rows appear for unit, hovered stack (`Stack xN`) and bag total (`In bags xN`), a single stack in bags collapses to `In bags xN` while split stacks and mail/bank stacks show both rows, and equipped items stay excluded.
  - Compare two matching and one differing stat-variant vest after item data loads.
  - Test **Shift** over mail/addon extra lines, a profession recipe spell with an embedded output item and a recipe scroll item with a nested output item: no missing, swapped or duplicated rows, and no shrunk text on the next hovered tooltip.
- [ ] **Sale headers, Cancelling and long locales**
  - Verify unified `LastCost:` source labels (lowercase after `LastCost: `, with capitalized nouns in `deDE`), unit cost and colored total profit `amount (percent%)` (`+7s 4c (+20.3%)` in `esMX` vs `+7s 4c (+20,3%)` in `esES` for 14 Bronze Bars at 2s 48c -> 3s 14c; empty or zero inputs hide profit; neutral AH shows the 5% estimate without posting) across gear and commodities (`1`, `2`, `20+` and **Max**) in **Blizzard Sell** and **Auctionator Selling**. Confirm buyout edits leave **Selling** bag markers unchanged.
  - Check `ruRU`, `deDE`, `frFR`, `esES`, `koKR` and `zhCN` with large gold amounts (`10,000g+`) and `1000+` stacks so coupled `12pt` columns stay clear of **Available** in Blizzard **Sell** and raised `10pt` columns keep clean spacing beside **Refresh** and above **Deposit** in Auctionator **Selling**.
  - With TSM preferred, run an undercut scan in **Auctionator Cancelling**: checked rows use the scanned minimum or hide when no buyout exists; scrolling, sorting, tab switches and reopening clear stale markers; public listings stay unmarked.
- [x] **Screenshots:** recapture and crop `docs/images/tooltip.png`, `docs/images/tooltip-shift.png` (on an item with a live market price so the profit row is visible), `docs/images/blizzard-sell.png` and `docs/images/auctionator-selling.png` in `enUS`, then verify them in [README.md](../../README.md).

Smoke check recorded on 2026-12-30 on WoW Forever 1.60.1.71542 (`Interface: 16001`) with Auctionator 361 in `enUS` (commits `fe53800` and `4171451`): verified craft cost display, compact and **Shift** item tooltips with live market profit, **Blizzard Sell** and **Auctionator Selling** headers and bag markers, and all four `README.md` screenshots. The full manual checklist above remains open as an ongoing reference and does not block `v0.1.0`.

## Automated checks

Requires a full Git clone and Node.js 22.2.0 or newer. Without `WOW_ADDONS_DIR`, `npm test` syntax-checks all Lua files and skips executing `installed` and `tsm-installed`. Always use the archive produced by a successful build run:

```powershell
npm ci --ignore-scripts
npm run hooks:install
npm run check:language -- branch (git branch --show-current)
npm run check:language -- history HEAD
$env:WOW_ADDONS_DIR = 'D:\games\World of Warcraft\_forever_\Interface\AddOns'
npm test
npm run build:release
```

## Release checklist (`v0.1.0`)

- [x] Complete the player smoke check and screenshot updates above, then run `npm run build:release` with `WOW_ADDONS_DIR` set on the release candidate commit before tagging (`installed` and `tsm-installed` must both pass; `.githooks/pre-push` re-runs them on `vX.Y.Z` tag pushes).
- [ ] Match `0.1.0` across `package.json`, `package-lock.json` and `LastCost/LastCost.toc`, verify the `dist/LastCost-0.1.0.zip` SHA-256 checksum, and prepare a draft GitHub release for `v0.1.0` with concise player-facing English release notes and `dist/LastCost-0.1.0.zip`.
- [ ] Verify a clean install and an upgrade preserving `LastCostDB`. On CurseForge (`authors.curseforge.com`), upload the four screenshots to the **Images** tab, switch the project description editor to **Markdown**, strip the `# <img ...> LastCost` heading line from `README.md` and replace relative `docs/images/*.png` links with their uploaded CurseForge media URLs (`media.forgecdn.net`).
- [ ] Have the author review the final CurseForge avatar (`docs/images/icon.png`), Markdown description, **Images** gallery, release notes and `dist/LastCost-0.1.0.zip` archive (`LastCost/LICENSE` included), plus manual upload settings for game version `1.60.1` and optional dependencies (`Auctionator`, `TradeSkillMaster`).
- [ ] Obtain separate explicit approval before uploading and submitting `dist/LastCost-0.1.0.zip` on CurseForge.

🤖 Generated with Gemini 4 Carbon (High)
