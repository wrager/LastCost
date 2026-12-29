# Open tasks

Completed milestones live in Git history. Complete the in-game verification and screenshot refresh below before releasing `v0.3.0`.

## Verify UI in game and refresh screenshots

- [ ] Complete all [in-game player checks in CHECKS.md](CHECKS.md#in-game-checks-player-only) on WoW Forever 1.60.1 (`Interface: 16001`, Auctionator 361 and TradeSkillMaster 4.15.15): standalone vendor/auction purchases and Blizzard **Sell** math, pricing priority and unpriced-craft record retention, compact `LastCost:` tooltips with muted `(Xd)` age and grouped **Shift** `Stack xN` / `In bags xN` cost and colored profit rows with gear variants, coupled `12pt` Blizzard **Sell** and raised Auctionator **Selling** headers (including `ruRU`, `deDE`, `frFR` and `esES`), **Cancelling** undercut scan updates and confirmation that TradeSkillMaster's custom window has no LastCost panel or bag markers.
- [ ] Recapture and tightly crop the three `enUS` screenshots in `docs/images/` at `1:1` scale (`tooltip.png`, `tooltip-shift.png` and the upper-left sale form with its `LastCost:` header on `blizzard-sell.png`, replacing the pre-cleanup `Shift - details`, `(0d ago)`, `/ 42 items` and full-window captures) and verify them in [README.md](../../README.md).
- [ ] Record the tested commit SHA and player results in [CHECKS.md](CHECKS.md), then run `npm run test:language` and `npm run build:release` with `WOW_ADDONS_DIR` set.

## Release `v0.3.0`

- [ ] Complete the [v0.3.0 release checklist in CHECKS.md](CHECKS.md#release-checklist-v030): confirm matching `0.3.0` metadata and `dist/LastCost-0.3.0.zip` SHA-256, verify clean install and upgrade, prepare concise English release notes, a draft GitHub release and the CurseForge Markdown description with uploaded CurseForge image URLs, and obtain author review plus separate explicit approval before uploading `dist/LastCost-0.3.0.zip` on CurseForge.

🤖 Generated with Gemini 4 Carbon (High)
