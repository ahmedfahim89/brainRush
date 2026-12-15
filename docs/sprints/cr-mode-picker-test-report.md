# CR mode-picker: test report

**Environment:** worktree `C:/Users/NB28970/Desktop/claude/BrainRush-mode-picker` (branch `cr-mode-picker`, uncommitted), served at http://localhost:8010 with local MariaDB. Browser pane viewport 1024x768 (page at 800px wide in screenshots). Narrow and wide layouts were checked in an iframe sized to 375px and 1366px. Code was not edited.

**Summary:** 10 criteria: 9 PASS, 0 FAIL, 1 PENDING. Bugs: 0 confirmed. Notes: 2 (doc and test-harness caveats).

**Verdict:** READY FOR PO. The Daily Challenge run and the console-error attribution are still open (see criterion 9).

## Criteria

| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | Step 1 offers Solo and With friends; choice remembered | PASS | Fresh visit (localStorage cleared): only the two cards, no Start, categories or timer. After Solo was chosen, `brainrush.setupGroup` = `solo` survived a reload. With friends survived a reload too. |
| 2 | Solo cards with one-line descriptions; Leaderboard or Daily tags | PASS | Solo grid (EN): Classic board (no tag, as the criterion lists only four tagged cards), Sudden Death Streak "Leaderboard", Speed Round "Leaderboard", Daily Crossword "Daily", Daily Challenge "Daily" (when `daily_enabled` on). Each has a one-line description. |
| 3 | Classic board: one name, categories, timer, Host control, even after Phone buzzer under With friends | PASS | With friends > Phone buzzer selected, then Solo > Classic: 1 name row, Add player and Players/Teams/Tournament hidden, Game control hidden, host radio checked, phone radio unchecked, `aria-pressed="true"`. Start produced "1 player - 3 x 6 board". |
| 4 | With friends: Players 2-6, Teams 2-4, Tournament 3-8; 1 name blocked with field error | PASS (Teams run not started) | Toggle shows Players 2-6, Teams 2-4, Tournament 3-8. One name at Start: "Add at least 2 players, or play Solo" shown, focus on Add player. Two players with Surprise me started "2 players - 3 x 6 board". Tournament with 2 names: "A tournament needs at least 3 contestants". Teams start not exercised. |
| 5 | Speed, Crossword, Daily follow admin flags; Daily only under Solo; Classic and Streak remain with all flags off | PASS | Flags on (Daily turned on for the test): 5 Solo cards shown. Flags off (daily, crossword, speed): only Classic board and Streak shown (verified via API `GET /api/settings.php` and the DOM). |
| 6 | Streak is always a Solo card, not tied to one name | PASS | Streak card visible in Solo with one name and with flags off. Gate in `updateStreakButtons` checks only `group === 'solo'`, maintenance, and streak state (code review, `js/game.1ba2024c.js`). |
| 7 | Maintenance hides Start and solo starts, shows overlay | PASS | With `start_game_hidden=1`: overlay visible, Start hidden, Classic and Streak hidden. |
| 8 | Old "(solo)" / "(max N)" labels gone; EN and AR text; Arabic RTL | PASS | `innerText` has no "(solo)" or "(max". Arabic (`dir=rtl`): cards and fieldset read right to left, Solo/friends cards right-aligned, count pills read 2-6 / 2-4 / 3-8, Daily tag "يومي", new strings present (`group.*`, `solo.*`, `entry.needMin.players`). |
| 9 | No regressions: Streak, Speed, Crossword, Daily start from cards; fresh visit does not reopen finished results; New Game returns to setup; no console errors | PENDING | Streak: name, then Start Streak Challenge, question shown, End run, leaderboard, New Game back to setup. PASS. Speed: real click on card, name, Start, countdown shown. PASS. Crossword: opened from its card (triggered by a script `.click()` on the card), "Daily Crossword #26" grid shown. PASS. Classic: End Game then New Game returned to setup. Fresh visit after a finished game shows setup. PASS. Enter in the timer with no board chosen stays on setup. PASS. **Not done:** Daily Challenge run (flag turned back off before this step) and "Loading..." text on the card. Console: the browser pane reports "An unknown error occurred when fetching the script" on page load. All app assets (`game.1ba2024c.js`, `i18n`, `app`, `speech`, `qrcode`, `share`, `christmas`, CSS) returned 200. No service worker is registered. The message cannot be traced to app code from here, so it is left open. |
| 10 | Layout fits 1366x768 and 375px wide | PASS | 1366 (English, Solo): cards at y 327-457, no overlap between cards, no horizontal overflow (scrollWidth 1351, clientWidth 1351). Screenshot OK. 375 (Arabic, Solo and With friends): single column, no horizontal overflow (scrollWidth 360 under width 375), text wraps cleanly. |

## Bugs

None confirmed.

## Notes (not bugs)

- **N-1 (doc):** `docs/sprints/cr-mode-picker-dev.md` check 10 says the Solo cards stack in 2 columns at 375px. The observed layout is one column (each card about 306px wide). The one-column layout fits and is fine. The note should be corrected.
- **N-2 (behaviour, as documented in the dev note):** switching to Classic keeps only the first name row. Names typed under With friends are lost. Returning to setup after New Game does not keep Classic selected.

## Admin toggles and state

- Original values (read before the test): `start_game_hidden=0`, `daily_enabled=0`, `crossword_enabled=1`, `speed_enabled=1`. The test changed them and set them back. Final API read: `start_game_hidden=0`, `daily_enabled=0`, `crossword_enabled=1`, `speed_enabled=1`. Unchanged: `admin_unslop=1`, `christmas_theme=0`, `phone_helpers_enabled=1`, `bot_accuracy=8`.
- Browser localStorage was cleared once and used for `brainrush.game`/`brainrush.setupGroup` on localhost:8010 (test data only). A test game and a Speed run were ended. Test names used: "Team A", "Team B".
- The browser pane's `confirm()` was overridden on localhost:8010 to let End Game and End run proceed (test harness only).

## Not covered

- Daily Challenge run and its "Loading..." card state.
- Teams game start.
- Android / TWA (`?source=twa`).
- Integration Quiz page.
- Admin Speed-round and Crossword leaderboards after the change.
- Render gates (`scripts/gate.mjs`) were not run (per the dev note).

## PO acceptance (2026-12-16)

**CR mode-picker: ACCEPTED with follow-ups** (recorded as D-84 in `docs/product-backlog.md`).

- Criteria 1 to 8 and 10 PASS, with 0 bugs. Both owner decisions are met. Solo board play is the Classic board card (criterion 3), and With friends > Players needs 2 players (criterion 4). Daily Challenge shows only under Solo and is hidden with `daily_enabled` off (criterion 5).
- Criterion 9 PENDING is accepted on other evidence. The Daily button was only moved, with its id and handler unchanged. Its flag gate passed in criterion 5, and Streak, Speed and Crossword started from their moved cards. The Daily Challenge run, the "Loading..." state and a clean console in real Chrome go to the owner's check **FU-134** (Must). The console message is treated as the test pane's service-worker registration until FU-134 confirms it.
- Not covered by the tester (Teams start, `?source=twa`, Integration Quiz) also goes to FU-134. The deploy is **FU-135** (Must, no migration).
- N-1 is already resolved, because dev note check 10 says one column. N-2 is accepted and tracked as FU-139 and FU-140.
- Developer open points: Teams "2-4" vs 1 team can start is **FU-136** (Should). Classic board tag is **FU-137** (Could). The 1366x768 setup scroll is accepted with no FU (D-77 w, D-30). Christmas hover is **FU-138** (Could). The `how-to-play.html` edit is accepted. Stale setup text in `docs/spec.md` and `README.md` is **FU-141** (Should).
