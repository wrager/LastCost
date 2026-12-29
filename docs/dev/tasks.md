# Open tasks

Completed milestones live in Git history. Run the post-cleanup verification and screenshot refresh below **after the next planned development task** so in-game testing and screenshot capture happen once on the combined changes before `v0.3.0`.

## Verify post-cleanup UI in game and refresh screenshots (after the next task)

- [ ] Complete all [in-game player checks in CHECKS.md](CHECKS.md#in-game-checks-player-only) on WoW Forever 1.60.1 (`Interface: 16001`, Auctionator 361 and TradeSkillMaster 4.15.15): standalone vendor/auction purchases and Blizzard **Sell** math, pricing priority and unpriced-craft record retention, compact `LastCost:` tooltips with muted `(Xd)` age and grouped **Shift** `Stack xN` / `In bags xN` cost and colored profit rows with gear variants, coupled `12pt` Blizzard **Sell** and raised Auctionator **Selling** headers (including `ruRU`, `deDE`, `frFR` and `esES`), **Cancelling** undercut scan updates and confirmation that TradeSkillMaster's custom window has no LastCost panel or bag markers.
- [ ] Recapture and crop all four `enUS` screenshots in `docs/images/` (`tooltip.png`, `tooltip-shift.png`, `blizzard-sell.png` and `auctionator-selling.png`, which still show pre-cleanup `Shift - details`, `(0d ago)`, `/ 42 items` and the old sale headers) and verify them in [README.md](../../README.md).
- [ ] Record the tested commit SHA and player results in [CHECKS.md](CHECKS.md), then run `npm run test:language` and `npm run build:release` with `WOW_ADDONS_DIR` set.

## Release `v0.3.0`

- [ ] Complete the [v0.3.0 release checklist in CHECKS.md](CHECKS.md#release-checklist-v030): confirm matching `0.3.0` metadata and `dist/LastCost-0.3.0.zip` SHA-256, prepare concise English release notes and a draft GitHub release, verify clean install/upgrade and safe `sbg-scout` upload retries, and obtain author review plus separate explicit approval before publishing on CurseForge.

🤖 Generated with Gemini 4 Carbon (High)
