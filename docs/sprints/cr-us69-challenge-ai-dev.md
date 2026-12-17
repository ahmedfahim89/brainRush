# CR US-69 Challenge AI: developer notes

Branch `challenge-ai` (worktree `BrainRush-challenge-ai`). Story US-69, owner decisions D-87 (2026-12-17).

## What was built
- The Solo **Classic board** card is replaced by **Challenge AI** (`#ai-open-btn`, robot mark, "Play the board against Mokh Bot"; i18n `solo.ai` / `solo.aiDesc` in EN and AR).
- Setup: `s.classic` is now `s.ai` (one name row, no Add, Host control, the normal categories and timer). With friends > Players still needs 2+.
- Start: `refreshStartSettings` also reads `bot_accuracy` (`s.botTickets`). `newBoardGame` calls `addAiBot`: Mokh Bot is a second contestant `{ ..., bot: true }` with the first free colour, and the game gets `turn` (random), `coinShown: false` and `botTickets`. `beginGame` calls `armBotTurn()` so the coin flip shows. Full board (no tournament cut); `finalRound` follows `final_round_enabled` (D-87 c).
- Bot identity: `isBot(c)` is true for `c.bot === true` or the tournament entry lookup; `botOf(g)` works for any game. All the US-62/US-63 bot paths (coin flip, locked board, bot pick, thinking, answer, own mark, no helpers, Golden Goal bet and answer, no question stats on its turn) then work in a Players game.
- Validation: contestants accept an optional boolean `bot`; `isValidAiBot` allows a bot only in a Players game with 2 contestants, one bot, a `turn` and Host control. Old one-player saves still load (D-87 e).
- Language switch and a restore rename the bot in a Challenge AI game (`relabelBot` with no tournament).
- Android Back from the first Golden Goal offer back to the board re-arms the bot (`onFinalBack`).
- No new `mode` value; results, share and the game log treat the bot as a normal player (the log line lists its name).

## Files changed
- `index.html`, `js/game.e7bde5ba.js`, `js/i18n.ba3149bb.js`
- `how-to-play.html`, `README.md`, `docs/spec.md`, `docs/product-backlog.md` (US-69, D-87, story status row, FU-137 / FU-139 / FU-140 closed as superseded)

## How to test
`C:/xampp/php/php.exe -S localhost:8021 -t <worktree>`, then Solo > Challenge AI, type a name, pick categories, Start Game.

Checked headless in Chrome (Playwright): card and texts; no Classic card; control block and Add hidden; contestants and `botTickets` = Admin value (8); coin flip then the bot's turn with the board locked; bot picks, thinks, answers and is scored; human turn with helpers (bot without); turn passes; reload on the bot's turn and mid-answer (same answer from the saved roll); AR switch renames the bot; tie with Golden Goal on (Skip shown, bot bets, bot answers, results); tie with it off (draw on results); old one-player save loads with no turn banner; human named "Mokh Bot" gives the bot " 2"; tournament with 3 humans: the bot match shows the coin and locks the board. No console errors. DB settings were not changed (Golden Goal off was tested through the saved game's `finalRound`).

## Known limitations
- The Golden Goal offer keeps **Skip to results** in Challenge AI (as Classic had); only tournament matches hide it: FU-147.
- Choosing Challenge AI still trims names typed under With friends to the first one: FU-145.
- New Game lands on the Solo cards, not back on Challenge AI: FU-146.
- Not exercised in the browser: a helper (Choices / Swap / Skip) used on the player's turn, the bot picking a Kilo Meshakkal box, read-aloud, the double cell on the bot's turn.
