# Verification and release checks

Target environment: WoW Forever 1.60.1.71542 (`Interface: 16001`), Auctionator 361 and TradeSkillMaster 4.15.15. Automated suites simulate frames and APIs; only the player runs in-game checks. See [tasks.md](tasks.md) for task ordering, record the tested commit SHA and player results below and leave unavailable checks open.

## In-game checks (player only)

**Do not press Enter in a sale form or post an auction while testing.**

- [ ] **Install and settings**
  - Copy `LastCost` into `_forever_\Interface\AddOns` and restart WoW. Confirm the silver-coin paperclip icon, localized description and shared `Auctions` category next to Auctionator.
  - Disable both pricing addons, open **Options > AddOns > LastCost**, verify the **Preferred price source** tooltip (hint plus inactive status) and open the dropdown.
  - Search Options for `discord` and clear the search without signing in: no `ADDON_ACTION_FORBIDDEN` error.
- [ ] **Standalone purchases and Blizzard Sell** (Auctionator and TradeSkillMaster disabled)
  - Vendor: buy a single item and a gold bundle (4 for 101c saves 26c each under `LastCost: vendor` once delivered to bags). Confirm free items, buybacks and currency or barter purchases leave saved records unchanged.
  - Auction (`LastCost: auction`): test a multi-tier commodity buyout (`ceil(total / quantity)`: 1 at 9c + 2 at 15c -> 13c each, or 4 for 62c -> 16c), a grouped single-item buyout (600c unit buyout -> 600c) and a bid below buyout (record unchanged).
  - Verify profit math, thousand-separated coin formatting and `ENABLE_COLORBLIND_MODE` text coins on Blizzard's **Sell** tab (clearing buyout while a bid remains hides profit), and confirm crafting without a pricing addon preserves the purchase record.
- [ ] **Pricing priority and crafting**
  - Test Auctionator alone, TradeSkillMaster alone (using **WoW UI** for sale forms, with and without AuctionDB data, confirming TSM's custom window has no LastCost panel or bag markers) and both together (switching **Preferred price source** updates tooltip profit and markers across restarts without altering saved costs).
  - Craft in Blizzard and TSM with selectable reagents, multi-output yield (2 Iron Buckles from 1 Iron Bar, shared with a banker on the same market), an interrupted series and an unpriced required reagent on a purchased item (previous cost, source and date survive).
  - With Auctionator preferred, buy out the cheapest Copper Ore tier and smelt 1 Copper Bar before re-scanning: confirm the craft uses the active reagent quote at craft time and stays fixed after a later scan.
- [ ] **Tooltips, nested recipes and gear variants**
  - Check the half-height spacer, the yellow `LastCost` row with space-separated muted `<Source> (<Xd>)` (including `(1 g)` in `itIT`), class-colored first name (truncating names over 4 characters with `...` down to 3 characters when Row 1 would widen the tooltip) and white unit cost on the right across `Crafted`, `Vendor` and `Auction` items, and the muted `Estimated profit now` row with colored `+`, `-` or neutral market profit (without percentages) when a pricing addon has a price.
  - Hold and release **Shift** without moving the mouse: verify both left labels append light-blue `xN` matching Auctionator (`x1` on single items, gear and chat links; slot stack `xN` in bags, bank, mail, vendor/buyback, professions, guild bank, loot, quest and trade slots) while right-hand cost and profit update in place to stack totals without `In bags` rows.
  - Compare two matching and one differing stat-variant vest after item data loads.
  - Test **Shift** over mail/addon extra lines, a profession recipe spell with an embedded output item and a recipe scroll item stack with a nested output item: the outer scroll scales by its stack while the embedded item shows `x1`, with no missing, swapped or duplicated rows and no shrunk text on the next hovered tooltip.
- [ ] **Sale headers and long locales**
  - Verify `LastCost:` source labels (lowercase after `LastCost: `, except capitalized nouns in `deDE`, keeping `hergestellt` lowercase), unit cost and colored total profit `amount (percent%)` across gear and commodities (`1`, `2`, `20+` and **Max**) in **Blizzard Sell** and **Auctionator Selling**: 14 Bronze Bars at 2s 48c -> 3s 14c show `+7s 4c (+20.3%)` in `esMX` vs `+7s 4c (+20,3%)` in `esES`, empty or zero inputs hide profit, and a neutral AH shows the 5% estimate without posting. Confirm buyout edits leave **Selling** bag markers unchanged and auction listings (**Cancelling** and public price lists) stay unmarked.
  - Check `ruRU`, `deDE`, `frFR`, `esES`, `koKR` and `zhCN` with large gold amounts (`10,000g+`) and `1000+` stacks so coupled `12pt` columns stay clear of **Available** in Blizzard **Sell** and raised `10pt` columns keep clean spacing beside **Refresh** and above **Deposit** in Auctionator **Selling**.

Smoke check recorded on 2027-01-01 on WoW Forever 1.60.1.71542 (`Interface: 16001`) with Auctionator 361 in `enUS` (commit `f4a7727`): verified craft cost display, two-row unit and **Shift** stack item tooltips with live market profit, **Blizzard Sell** and **Auctionator Selling** headers and bag markers, and all four `README.md` screenshots. The full manual checklist above remains open as an ongoing reference and does not block releases.

## Automated checks

Requires a full Git clone and Node.js 22.2.0 or newer. Set `WOW_ADDONS_DIR` once in your Windows user environment (`[Environment]::SetEnvironmentVariable('WOW_ADDONS_DIR', 'D:\games\World of Warcraft\_forever_\Interface\AddOns', 'User')`) so `npm test` always runs `installed` and `tsm-installed` against local `Auctionator` and `TradeSkillMaster`; without it, `npm test` syntax-checks all Lua files and skips those two suites:

```powershell
npm ci --ignore-scripts
npm run hooks:install
npm run check:language -- branch (git branch --show-current)
npm run check:language -- history HEAD
npm test
npm run build
```

## Release process

- Prefix every commit and PR title with a Conventional Commit type (`feat:` for new or intentionally changed/removed player-visible behavior, `fix:`/`perf:`/`refactor:`/`docs:`/`test:`/`build:`/`ci:`/`chore:` otherwise, or `feat!:` for a major bump). When changing `LastCost/` (or adding `feat:` to a cycle previously bumped only as a patch), update `package.json`, `package-lock.json` and `LastCost/LastCost.toc` with `npm run version:set -- <patch|minor|major|X.Y.Z>` (or `npm run version:set` to sync to committed history); [check-version.mjs](../../scripts/check-version.mjs) enforces the exact SemVer bump since the previous release tag in commit hooks, PR CI and release runs. Before publishing, confirm `npm test` passes with `WOW_ADDONS_DIR` set and run an in-game smoke check in WoW Forever (including clean install or upgrade preserving `LastCostDB`).
- On GitHub (**Releases > Draft a new release**), create tag `vX.Y.Z` on `main` with title `LastCost X.Y.Z` and concise player-facing English Markdown notes (do not use **Generate release notes** or attach local files), then click **Publish release**. [release.yml](../../.github/workflows/release.yml) verifies that the tag matches `package.json` and `LastCost.toc` and that the release body is non-empty, runs `npm test` and `npm run build`, attaches `LastCost-X.Y.Z.zip` and `release.json` to the GitHub Release, and uploads the same archive and Markdown notes to CurseForge using the `CF_API_TOKEN` repository secret (`gameVersionTypeID = 88568` mapped from `## Interface:`, with optional dependencies `auctionator` and `tradeskill-master`). If the CurseForge request fails on a network timeout, check `authors.curseforge.com` to confirm no file entered moderation before re-running the failed job or triggering `release.yml` via **Run workflow** for `vX.Y.Z`.
- CurseForge has no API for project descriptions or gallery images. Whenever `README.md` or `docs/images/*.png` change, update `authors.curseforge.com` before clicking **Publish release** on GitHub so `Recently Updated` traffic lands on the current storefront: keep **Auctionator Selling** first in both `README.md` and the **Images** gallery (using readable gallery titles instead of `*-png.png` filenames), crop tooltips `1:1` to their border without list highlight bars, crop auction windows above the lower listing table at `838px` width (matching GitHub's `838px` README column within CurseForge's `850px` description upload limit), switch the description editor to **Markdown**, omit the `# <img ...> LastCost` heading line from `README.md` and replace relative `docs/images/*.png` paths with their `media.forgecdn.net` URLs.

🤖 Generated with Gemini 4 Carbon (High)
