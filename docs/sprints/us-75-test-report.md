# US-75 Meen Fina?: test report (D-90, Party Sprint 4)

Date 2026-12-29. Branch `party-meen-fina` (worktree `BrainRush-party`), uncommitted. Windows, PHP 8.0 (XAMPP), MariaDB, server on port 8014, Chrome via the browser pane. Developer notes: `docs/sprints/us-75-dev.md`.

**Result: 33 PASS, 1 FAIL (Minor, literal reading), 6 PENDING. Bugs: 1 Major, 3 Minor.** Verdict: **NEEDS FIXES**, mainly BUG-75-01 (stale asset names: browsers keep the old party JS for up to 7 days).

## Suites and runs

| Suite | Result |
|---|---|
| `php -l` on api/party.php, api/rooms.php, api/game-log.php, both test files | no syntax errors |
| `tests/party.test.php` | OK: 181 checks (Meen Fina? part: ties, no 2 votes, awards) |
| `tests/party-secrets.test.php` | NOT RUN by the tester (running in another process); its Fina section read, see below |
| Tester's API scripts (curl-free Node fetch) | 2-name and 3-name refusals, tie, self-vote, no-agreement, release, late joiner, next round with 2 phones, late vote after 23.5 s, awards, end. All as expected, except the script's own asserts (fixed in the table) |
| Browser: host page, 2 phone pages, joins by API | EN and AR, controller popup, refresh, keyboard, layouts at 320, 375, 1366 px |
| Prompt file | 60 rows, none over 100 characters, no English duplicate, unique key (game, text) |

## Criteria

| # | Acceptance criterion (US-75) | Result | Evidence |
|---|---|---|---|
| 1 | Card after The Big Bid, before Head to Head, opens `party.html?game=fina` | PASS | `index.html` diff (static) |
| 2 | `party_enabled` hides the card | PENDING | not run |
| 3 | Fewer than 3 names: field error | PASS | Browser: "This game needs at least 3 names" |
| 4 | Controller picks Meen Fina? with its own hint, minimum, language | PASS | Browser, EN and AR |
| 5 | Plays in one room with other games; totals carry on | PASS | Browser: Meen Fina? then Liar Liar in one room; secrets test "totals carry on" |
| 6 | 2-name room: can't start, page says create a room with 3 or more | PASS | Browser: "This room has only 2 names..."; Start disabled |
| 7 | 3 names, fewer than 3 joined: can't start, wait message | PASS | Browser: "Joined: 0" and "Joined: 2"; API 409 few3 |
| 8 | No prompts left: Start refused | PASS | API 409 prompts (secrets test too); the text itself not seen on screen |
| 9 | Same question on every screen, 20 s | PASS | Browser: host and phones, same question; `deadline` = start + 20 s |
| 10 | One tap locks the vote; list has everyone, self marked "You" | PASS | Browser: phone and popup; `js/party-view.a9a02bc2.js:142` |
| 11 | Watchers and late joiners not on the list, can't vote | PASS | API 400 non-player, 409 wait; secrets test |
| 12 | Refused: not in round, second vote, late (2 s grace) | PASS | API 409 sent, 409 late after 23.5 s |
| 13 | Step ends when all are in; controller can end early | PASS | Browser: host moved to result 2.5 s after the last vote, no click |
| 14 | Result: question, top choice(s), who voted for whom, points, totals; stays until tap | PASS | Browser, phone and host, EN and AR |
| 15 | Top choice: +100 for each voter | PASS | API gains; Browser round 1 |
| 16 | Tie at the top: a vote for any tied player +100 | PASS | Browser: "Top choice" twice, +100 for 6 voters |
| 17 | Being chosen gives nothing; self-vote for a top choice +100 | PASS | API and Browser (Team B voted for itself, +100) |
| 18 | No player with 2 votes: "don't agree", nobody scores | PASS | Browser: "You don't agree on anyone. No points this round." |
| 19 | No vote or a vote for a non-top player costs nothing | PASS | API and Browser |
| 20 | One award per row, facts from this game | PASS | Browser EN and AR: Knows us all, Star of the show, Good sport, Mind of their own. Own biggest fan and Comeback only in unit tests |
| 21 | Ties and titles already given: title not passed down | PASS | Browser: Own biggest fan went to nobody (tie with the Star); unit tests |
| 22 | No reply to host, lobby or phone holds a vote or a count per player | FAIL (Minor) | Counts: PASS (host, phone, lobby checked). But replies carry `mine`, the player's own vote; see BUG-75-02 |
| 23 | Controller's popup opens; after the vote it shows only "in" | PASS | Browser: popup closes, list shows "In: 1 of 3", no name |
| 24 | After refresh, controller page shows only "in" | PASS | Browser: reload after vote, no popup, "In: 2 of 3" |
| 25 | Controller refresh before voting: popup back with time left | PENDING | not run (code path only) |
| 26 | Joins mid-round or takes a name: watches to next round | PASS | API 409 wait; secrets test |
| 27 | Release mid-round: round goes on, vote counts, points to the name | PASS | API: released voter scored +100 |
| 28 | Under 3 phones at the result: Next refused with message; end possible | PASS | API 409 few3; text `party.refused.few3` in i18n |
| 29 | Repeated `party_advance` or double tap: scored once | PASS | API: same step twice, totals unchanged |
| 30 | Phone refresh at any step: back to that step, time left, vote in | PASS | Browser: phone reload after vote, "You voted for ... Wait", 15 s left |
| 31 | Time's up: no time's-up sound | PENDING | not heard; code check only |
| 32 | Room made before deploy still works | PENDING | not run |
| 33 | 60 prompts, EN and AR under 100 characters, no duplicate; re-import adds nothing | PASS | SQL parse: 60 rows, 0 over 100, 0 English duplicates; unique key `uq_party_prompts_text`. Arabic duplicates not checked |
| 34 | Content family-safe; owner reviewed | PENDING | owner approved (FU-160); not re-read by the tester |
| 35 | 8 players, EN and AR, 320 and 375 px, 1366 px host: no sideways scroll, RTL in Arabic | PASS | scrollWidth = clientWidth on vote, result and standings, both languages, 8 names |
| 36 | Keyboard: visible focus, vote with Enter | PASS | Browser: Tab to option, focus ring, Enter voted; phone page |
| 37 | Keyboard on the controller's popup | PENDING | not run |
| 38 | Avatars beside names | PASS | Browser lists and standings |
| 39 | Guide, spec, Privacy, llms.txt, deploy guide describe the game, SQL file, votes kept until room deleted | PASS | Read; date issue in BUG-75-03 |
| 40 | Automatic tests cover the listed cases | PASS | 181 checks; secrets test Fina section; gaps below |

Counts: 33 PASS, 1 FAIL, 6 PENDING.

## Bugs

**BUG-75-01 (Major): content-hashed asset names not renamed.** `js/party-view.a9a02bc2.js`, `js/party.5612b918.js` and `js/i18n.e5a38124.js` changed content, but kept their names. Every file in the project is named with the first 8 characters of its git blob hash (true for the other `js/*` files). The working copies hash to `31a19747`, `fff6032a` and `25465534`. Browsers with the old files cache them for 7 days, so they keep the old party JS while the new `party.html` and `api/party.php` are live.
- Steps: `git hash-object js/party.5612b918.js` versus its name.
- Expected: new names, all references updated. Actual: names unchanged.
- Where: `party.html:20`, `party.html:179`, `party.html:180`, `party-play.html:20`, `party-play.html:72`, `index.html:70`, `join.html:19`, `integration-quiz.html:15`.
- Fix: rename to the new blob hashes and update the references (docs/deploy-hostinger.md step 3 lists them).

**BUG-75-02 (Minor, literal reading of the story): own vote in replies and on the phone.** The phone shows "You voted for X. Wait for the others." and highlights the choice. The server reply to the controller's page and to phones includes `mine`, the player's own vote. The story says no reply to a phone holds a vote, and that the controller's page shows only "in". The popup does hide it, so the leak is to the player's own device only. The secrets test asserts `mine` as expected.
- Where: `api/party.php:591` (`$view['mine']`); `js/i18n.e5a38124.js:811` (`party.sent.vote`); `js/party-play.7ae4e32d.js:206-207`; `js/party-view.a9a02bc2.js:153`.
- Fix (owner to decide): send a boolean for vote steps, or accept and note it.

**BUG-75-03 (Minor): Privacy date not updated.** The Privacy page changed on 2026-12-29 (Meen Fina? added), but "Last updated: 23 December 2026" stays. The page says the date at the top shows the latest version.
- Where: `privacy.html:26`.

**BUG-75-04 (Minor): wrong place for the 3-name error.** With the controller name empty (not playing) and 2 players, the error "This game needs at least 3 names" is shown on the empty controller row, not on a player row.
- Where: `js/party.5612b918.js:331`.

Observation (not a bug): the Arabic "need" text for this game is Egyptian ("لازم 3 لاعبين..."), while Who's the Faker? uses formal Arabic. Owner's review of the Arabic is open.

## Gaps and what was not checked

- Not run: `party_enabled` off (2), controller refresh before voting (25), old rooms (32), the controller popup by keyboard (37), phone sound (31), 375 px with the controller's popup, 1366 px popup layout in Arabic at 8 players (host frame had no overflow, popup not inspected in detail).
- `tests/party-secrets.test.php`: not run by me. Its Fina section (read to the end) covers: 2 and 3 names, 2 phones, controller plays, 8 rounds with the 20 s clock, bad options, late joiner, tie, no 2 votes, release, next round refused with 2 phones, repeated advance, prompts used up, Arabic question, switch to Who's the Faker? with self-vote refused, totals carried. It misses: controller who does not play, grace period and a vote in the last second, refresh at each step, UI texts and layouts, awards tie handling (unit tests have it), and it asserts `mine` (BUG-75-02).
- Real phones, Safari, a screen reader, the live site: not run.
- Rooms left open by the tester: (a) 8-name test room (code WFLF98), (b) a 3-name Who's the Faker? room, (c) a 4-name room from an interrupted script. Their host tokens were lost when the test page navigated, so they could not be closed. Rooms expire 6 hours after last use (Privacy page). Every other room was closed.
