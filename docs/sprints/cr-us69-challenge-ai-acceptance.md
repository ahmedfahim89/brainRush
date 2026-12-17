# CR US-69 / D-87 Challenge AI: PO acceptance

Date 2026-12-17. Branch `challenge-ai` (worktree `BrainRush-challenge-ai`, uncommitted).
Inputs: US-69 and D-87 in `docs/product-backlog.md`, `cr-us69-challenge-ai-dev.md`, `cr-us69-challenge-ai-test-report.md` (33 PASS, 0 FAIL, 1 PENDING; READY FOR PO).

## Verdict

**US-69: ACCEPTED with follow-ups.**

| AC | Result | Note |
|---|---|---|
| AC1 to AC8, AC10 | PASS | Test report evidence matches US-69 and D-87 a to e. |
| AC9 old one-player save loads | PASS (checked in code by the PO) | Restore uses `isValidContestants`, which allows 1 contestant (`list.length < 1` fails only on 0); the 2+ minimum (`MODES.players.min`) is applied only at Start. `isValidAiBot` passes when there is no bot, and `turn`, `coinShown` and `botTickets` all allow `undefined`. This matches the developer's headless check. The owner repeats it in the local Chrome check if an old save is at hand. |

## Bugs and observations

- **BUG-69-01** (Admin text named only tournaments): fixed after the test. Checked in code by the PO: the `admin.html` legend is "Mokh Bot (Tournament and Challenge AI)", the hint names Challenge AI games, and so does the save message in `js/admin.686f9039.js`. Closed.
- **BUG-69-02** (bot saved with a helpers object): **accepted as is**, no follow-up. Tournament bot matches do the same (`beginMatch` gives every contestant `allHelpers()`). The UI hides the helpers for the bot, and every bot path checks `isBot` first, so nothing changes for the player. If a later change reads `helpers` without checking `bot`, it must handle this.
- **BUG-69-03** (Golden Goal checkbox sits in Feature toggles but is saved only by Save settings): pre-existing Admin issue, not this CR. Follow-up **FU-148**.
- **BUG-69-04** ("Geograph/y" header break at 375 px): pre-existing layout issue. Follow-up **FU-149**.
- **OBS-1** (Swap gives another category and value): this is the US-32 Swap rule ("a random playable category, a random enabled point value"), which works as specified. No follow-up.
- **OBS-2**: already FU-147 (owner decides on Skip to results in the Challenge AI Golden Goal offer).
- **OBS-3**: FU-145 and FU-146 stay open as recorded.
- **OBS-4** (bot Golden Goal answer is scored automatically): as in the tournament bot match (D-87 c). As intended.

## Next

Owner's local Chrome check, then the commit, PR and deploy (no migration; `admin.html` and the js go up together).
