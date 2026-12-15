# CR mode-picker: dev note

Branch `cr-mode-picker`. This CR redesigns the "Who is playing?" block on the setup screen as **Solo** or **With friends**.

## What changed
- **Step 1**: two radio cards, **Solo** and **With friends**. They reuse the Game control card style (`.control-option`), and the selected card is gold. The choice is saved in `localStorage` (`brainrush.setupGroup`). On a first visit no card is selected, and nothing else shows until the host picks one (names, categories, Game control, timer and Start are all hidden).
- **Solo** shows a grid of mode cards. Each card is a real `<button>` with a name, a one-line description and, where it applies, a tag (Leaderboard or Daily):
  - **Classic board** (new). It is the existing `mode=players` with exactly one name row. Add player and the Players/Teams/Tournament toggle are hidden, and Game control is hidden and forced to Host control. The categories, timer and Start Game work as before. The card has `aria-pressed="true"` while chosen. No new `mode` value was added, so saved games, results, share and the PR #195 fresh-visit logic are unchanged.
  - **Sudden Death Streak**, **Speed Round**, **Daily Crossword** and **Daily Challenge** are the existing buttons, moved into the grid with their ids, label spans and click handlers unchanged.
- **With friends** shows the existing mode toggle with count text (Players 2-6, Teams 2-4, Tournament 3-8), followed by the names, categories, Game control, timer and Start Game. These behave as before.
- **Min-2 Players**: in With friends > Players, Start with one player now shows the field error "Add at least 2 players, or play Solo" in `#entry-min-error` and focuses Add player. This copies the US-61 Tournament pattern; `validateTournamentSize()` now uses `minEntries()`.
- **Removed labels**: the "(solo)" label on the Streak button and the "(max N)" labels on the modes are gone. The strings `streak.solo`, `streak.cancel` and `mode.limit` were removed, and `mode.range` was added. The Back button in the Streak setup now reads "Back" (`common.back`) instead of "Back to a normal game", because it returns to the Solo cards.
- **Timer and Played questions** show whenever a group is chosen. The Streak and the Daily Challenge read the setup timer, so the timer must stay visible in Solo.
- **How to play guide**: the steps that said "next to Players / Teams" and "Players with one player" now say Solo / With friends.

## Gates (all kept in `updateStreakButtons` / `updateStartButton`)
- **Speed, Crossword, Daily**: each card is hidden unless the group is Solo, and its admin flag (`speedOn`, `crosswordOn`, `dailyOn`) and the maintenance flag (`down`) still apply. `speedPair.hidden` still follows `speedOpenBtn.hidden`.
- **Streak and Classic**: these show in Solo whenever the site is not in maintenance. With every admin flag off, Solo still shows these two cards. The old rule that Streak appears only in Players mode with exactly one name was removed.
- **Maintenance** (`start_game_hidden`): Start Game, every Solo card and the Streak start stay hidden, and the overlay shows. The new conditions were added to the existing `down || ...` expressions, so the maintenance check is untouched.
- **Start in Solo**: if no Classic board is picked in Solo, `startBlockReason()` returns 'no board setup'. Without this, pressing Enter in the timer field submits the form through the hidden Start Game button. That could start a board game, possibly a Phone buzzer game left over from With friends. A headless check confirmed that the page now stays on setup.
- **Android app**: no changes. `app.js` still hides the intro, and Android Back still keys off `state.setup.streak`. Headless check with `/?source=twa`: the intro was hidden, the Solo cards showed, and Back from the Streak setup returned to the Solo cards with no errors. Not tested on a real device.
- **Integration Quiz**: the new `dom` entries are missing on that page and become stand-ins (`addStandIns`). The page loaded in a headless check with no errors.

## Files
- `index.html`: the `#players-block` markup, ids `setup-pair` and `start-row`, and the Streak Back label.
- `js/game.1ba2024c.js` (hash renamed by the hook): `MODES.min`, the group state and storage, `onGroupChange`, `onClassicOpen`, `boardSetupShown`, `minEntries`, the visibility logic in `renderSetupMode`, the gates, and the count text.
- `js/i18n.f3044bc2.js` (hash renamed by the hook): new EN and AR strings (`group.*`, `solo.*`, `entry.needMin.players`, `mode.range`) and the removed old keys.
- `css/style.72bcc49d.css` (hash renamed by the hook): `.group-options`, `.solo-modes`, `.mode-card`, `.mode-tag`, and the `[hidden]` overrides. It uses logical alignment, so RTL needs no extra rules.
- `how-to-play.html`: the guide text.

## Left / risky
- **Classic board has no tag**: it has no leaderboard and is not daily. The CR says "each card has a tag", so this is a deliberate deviation.
- **Render gates**: the UX render gates (`scripts/gate.mjs`) were not run.
- **Teams**: the count text says "2-4" as the CR asked, but 1 team can still start, as before. The CR said Teams must behave exactly as before. If the owner wants a minimum of 2 teams, return `MODES.teams.min` from `minEntries`.
- **Fit at 1366x768**: the With friends setup is about 70px taller (the group cards row). The setup screen already scrolled at 1366x768 because of the categories. D-30 covers the board and question screens, which are unchanged.
- **Christmas theme**: the `.btn-streak` / `.btn-daily` hover rules in `css/christmas.*.css` no longer match the setup cards, because the cards now use `.mode-card`. The cards keep the default hover with a gold border.
- **Switching to Classic board** trims the name rows to the first one, so names typed under With friends are lost.
- **Returning to setup** after a game (New Game) lands on the remembered group with no Solo card chosen. Classic is not remembered.
- **Style gate warning**: the CSS write hook reports 343 hardcoded values and one en dash at about line 1184. These were already in the file. The new rules use tokens, plus one `rgba` marked `ds-allow-hardcode`, the same as `.control-option`.

## Checks for the tester (EN and AR, localhost:8010)
1. On a first visit (clear localStorage), only Solo and With friends show. No Start Game, categories or timer.
2. Click Solo. The Classic, Streak, Speed and Crossword cards show (plus Daily Challenge if `daily_enabled` is on), and the timer and Played questions show. Turn off `speed_enabled`, `crossword_enabled` and `daily_enabled` in Admin: only Classic and Streak are left.
3. Click Classic board. The card turns gold. One name row, no Add player, no mode toggle, no Game control. Start a game: it is a 1-player board on Host control, even if Phone buzzer was chosen under With friends first.
4. Click Streak. The challenger setup opens. Back returns to the Solo cards with focus on the Streak card. Run a streak and check the leaderboard.
5. Speed, Crossword and Daily: one tap starts each as before, and Loading... shows on the card while it loads.
6. Click With friends. The toggle shows Players 2-6, Teams 2-4 and Tournament 3-8. Start with one player shows "Add at least 2 players, or play Solo" and focuses Add player. A Tournament with 2 contestants shows the old 3-contestant error. Teams, Tournament, Phone buzzer and categories work as before.
7. Reload or come back later: the last group (Solo or With friends) is selected again.
8. Maintenance (`start_game_hidden`): the overlay shows, and there is no Start Game and no Solo cards.
9. In Arabic, the layout is RTL, the cards read right to left, the count text reads 2-6, and all new strings are Arabic.
10. Phone at 375px: the cards and the group cards stack in one column. In the Android app the intro is hidden, and Back from the Streak setup goes to the Solo cards.
11. Integration Quiz page: unchanged, no console errors.
