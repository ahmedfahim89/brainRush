# US-72 Party room and Bluff: test report (D-90, Party Sprint 1)

Tester: Senior Tester (verification only: no product code changed, nothing committed or staged).
Worktree: `C:/Users/NB28970/Desktop/claude/BrainRush-party`, branch `party-bluff` (uncommitted).
Spec: `docs/product-backlog.md` US-72 and D-90 (a to h). Developer notes: `docs/sprints/us-72-dev.md`.
Date: 2026-12-23.

## Summary

- **Environment:** PHP 8 built-in server on `localhost:8024` (the worktree), `8025` (second server for parallel `party_advance`), `8026` (scratch copy of `api/` on a scratch database, un-migrated case) and `8027` (scratch copy of the site on a scratch database, Admin check). All stopped after the run. Owner's `8014` not touched. MariaDB left running. Node with Playwright (Chromium from the main folder's install). Phones are separate browser contexts (375 px, touch); host at 1366 x 768.
- **Static checks:** `php -l` clean on `api/party.php`, `api/rooms.php`, `api/settings.php`, both test files. No `innerHTML` in `js/party.js` or `js/party-play.js`. No SQL concatenation in the new code. `api/config.php` is in `.gitignore` (line 1). No hard-coded board sizes in the new JS.
- **Unit tests:** `tests/party.test.php`: OK, 54 checks (the developer's note says 53).
- **Secrets test:** `tests/party-secrets.test.php` (two servers), 4 runs in total: 3 full runs OK (43,722 checks each), and 1 run that stopped at its first failure ("nearly the real answer", BUG-72-02). The failure is the article case, not a leak.
- **Secrets gap found by hand:** a new phone that takes a released name sees that name's fake and its own "Yours" option (BUG-72-01, Major). The secrets test does not cover this.
- **Browser runs:** English game (3 phones, 6 rounds). Arabic game with the Arabic interface (8 phones, 6 rounds, RTL checked, one 40-character fake with no spaces, a late joiner after a release, a host reload in writing, a phone reload in picking, a double tap on Next after 1.5 s). Host closed during writing (75 s). Offline send on a phone. Second host tab. Card setup (missing, 0, 1). Integration Quiz. Admin save on the scratch site.
- **Phone buzzer:** HTTP only (see row 35). The board game was not played through the browser.
- **Question samples:** 30 English and 30 Arabic drawn through the real `bluff_question()`, plus counts over the whole eligible pool.
- **Counts (53 rows: 50 criteria and situations, 3 question samples):** PASS 38, FAIL 2, PENDING 13. Bugs: 1 Major, 3 Minor. Observations and owner decisions below.
- **Verdict (first pass): NEEDS FIXES.** See the retest section at the end; Fix BUG-72-01 (secrets) first, then BUG-72-02 and BUG-72-03. Re-run `tests/party-secrets.test.php` after the fix, several times, because it draws random questions. BUG-72-04 is a content decision for the owner.

## Test table

Status: PASS, FAIL, or PENDING (needs a real phone, a real screen reader, the live site, or a check I did not run).

### Room and joining

| # | Criterion | Status | How checked and evidence |
|---|---|---|---|
| 1 | `party_enabled` on: With friends shows the "Party games" card opening `party.html` | PASS | Playwright on `index.html` with a temporary `party_enabled = 1` row: card visible, link `party.html`. Row removed afterwards. |
| 2 | Missing row, and 0, hide the card | PASS | Same script, no row and row = 0: card hidden. |
| 3 | The switch hides only the card; `party.html` still opens by address | PASS | `GET /party.html` is 200 with no row. |
| 4 | Host enters 3 to 8 different names; fewer than 3, empty, duplicate, more than 8 are errors | PASS | `party_create` over HTTP: 2 names, empty name, "Team A" with "team a", 9 names: each 400. On-screen field text not inspected. |
| 5 | Lobby shows the room code, the join link as a QR code, and who has joined | PASS | Code and joined list seen in the browser. `#party-qr` present. The QR is not scanned (row 6). |
| 6 | A phone scans the QR code and opens `join.html` | PENDING | Needs a phone camera. |
| 7 | Phone on `join.html` picks a name and moves to `party-play.html`; refresh keeps the name | PASS | Browser, 3 and 8 phones: name tap, `waitForURL(party-play)`. Reload kept the name and step (row 23). |
| 8 | Phone buzzer rooms work as before | PENDING | HTTP PASS: create, join, `open_question`, `answer`, `helper` freeze (409 `sent` before the answer, correct order), answer while frozen (409 `frozen`), `hint`, `start_bets`, `bet`, `close_bets`, `reveal_bets`, `close`. Party calls on it: 409. The board game was not played in the browser (row 35). |
| 9 | Fewer than 3 joined phones: the host can't start and sees why | PASS | `party_start` with 0 phones: 409 `few`, "At least 3 players must join first." Host text (`#party-need`) present in the markup; not seen on screen. |
| 10 | The game picker lists only finished games (Bluff) | PASS | `PARTY_GAMES = ['bluff']`; `party_start` with `poker`: 400. The host page shows only Bluff. |
| 11 | Language starts from the interface language and is fixed for the game | PASS | `js/party.js:372` follows `i18n.lang()` until the host picks. The server keeps `lang` for every round. English and Arabic games run (rows 36, 37). |

### A round

| # | Criterion | Status | How checked and evidence |
|---|---|---|---|
| 12 | Question from the bank: no picture, enabled points, answer at most 40 characters after `choice_text()`, stored wrong options, Arabic complete, not repeated in the room | PASS | 30 EN and 30 AR drawn through `bluff_question()`, all with answer and two fillers. Pool: 1,064 EN and 1,066 AR eligible. Repeats: `used` unique in the secrets test. Content notes: BUG-72-04. |
| 13 | Writing step (60 s): a fake of 1 to 40 characters is sent and locked; the shared screen shows only that the player is in | PASS | Phone: "Sent: ...". 41 characters: 400 (secrets test). Host sees `sent` only. |
| 14 | A fake matching the real answer or an "(accept ...)" alternative is refused with "try another" and can be sent again | PASS | Secrets test: each truth key refused (409 `truth`), then sending again works. Article variant not refused: BUG-72-02. |
| 15 | Picking (30 s): real answer and fakes in one random order; equal fakes once; fillers up to players + 1; own fake marked and not pickable | PASS | Code `bluff_options()`, `shuffled()`; unit tests; secrets test (own fake 409 `own`). Browser, 8 players: 9 options shown (8 + 1). Own option disabled with "Yours" tag (`js/party-play.js` `renderOptions`). |
| 16 | Result: shared screen shows the real answer, who wrote each fake, who picked what, points, totals | PASS | Host result text read in the Arabic run (round 1): "Written by" and "Picked by" lists with names, round totals. |
| 17 | Points: truth +200; each pick of your fake +100, to every author of a merged fake; a filler pick gives nobody points | PASS | Unit tests on `bluff_gains()`. Phones showed +200, +100, +700 (merged or several picks), +0. |
| 18 | The step ends by itself when everyone is in or time is up (2 s grace); the host can continue without waiting | PASS | Browser: the step moved to pick and result with no host tap once all were in. "Continue without waiting" shown during writing. Secrets test moves the deadline and checks `ready` and late entries. The real 60 s and 30 s timers were not timed by me (BUG-72-03 for the host-away case). |
| 19 | Moving on from the result is the host's tap | PASS | Browser: the result stayed until the host tapped "Next round" each round. |
| 20 | Last round: standings, ties share a place, play again in the same room without rejoining, totals carry until close | PASS | Arabic 8-player run: "Final standings" on phone and host, "play again" control present. English run: standings. Replay with Arabic questions and totals kept: secrets test (lines 404 to 408). Ties: unit test `party_places`. |

### Fairness and faults

| # | Criterion | Status | How checked and evidence |
|---|---|---|---|
| 21 | No reply (host, lobby, phone) reveals the real option or who wrote a fake before the reveal; includes the older `state` and `answers` calls; the host page included | FAIL | Secrets test (3 full runs OK) and the older calls on a party room: 409 "another kind" (`answer`, `open_question`, `helper`, `bet`, `start_bets`, `push`, `answers`, `update_question`, `close_question`, `reveal_bets`). **But** a new phone on a released name gets `mine` = that name's fake at the write step, and `own` on that option at the pick step: BUG-72-01. |
| 22 | Double tap or repeated `party_advance`: the round is scored once | PASS | Secrets test: four `party_advance` at once through two servers, scored once. Browser: double click on Next after 1.5 s moved exactly one step. Phone option double-clicked in round 3: one submission, normal result. |
| 23 | Phone refreshed: back to the current step with what was already sent | PASS | Reload after "Sent: Alpha": same message, form hidden. Reload in picking: 9 options back. |
| 24 | Host page refreshed: back to the current step | PENDING (writing PASS; picking, result, end not run) | Host reload in writing (round 3, Arabic run): same step. Other phases not re-run. |
| 25 | A second host tab takes over, as in Phone buzzer | PASS | Browser: first tab shows "Open in another tab" (`#party-taken`). Secrets test: the first tab's `party_state` and `party_advance` 409 `other_tab`. "Use this tab" button not clicked (row 46). |
| 26 | A listed player who joins mid-round plays from the next round; a released player does not hold the round | PASS | Arabic run: released contestant 4, a new phone took the name: "ستلعب من الجولة التالية" (you play from the next round), form hidden. English run: a released phone (Team A) went back to `join.html` and the other phones played on. Secrets test: released name taken again waits. |
| 27 | 375 px phone and 1366 x 768 host: no horizontal scroll | PASS | Overflow 0 px for host and phones in English, Arabic, 8 players, and a 40-character fake with no spaces. Longest bank question not measured (row 43). |
| 28 | Arabic is right to left | PASS | `document.documentElement.dir = 'rtl'` on host and phones in the Arabic run; the Arabic interface and game ran through to final standings. Visual check not done. |
| 29 | Every control works by keyboard, with a visible focus, on each screen | PENDING | Developer tabbed through the forms (their notes). Not re-run. Focus ring is a 3 px gold box-shadow at 45 % alpha (`css/style.95e655e0.css` `--focus`); `css/party.css:43` removes the outline on `.party-room summary` and `.party-main a`. Contrast not measured (OBS-72-02). |
| 30 | Screen reader: status announcements not chatty; labels; contrast | PENDING | `role="status"` only on the phone message (set only when its text changes) and on the join count; `role="alert"` for host errors. No screen reader and no contrast measurement. |
| 31 | Player guide, Privacy, llms.txt and the deploy guide describe the new game, say typed text is kept until the room is deleted, and cover the migration | PASS | Guide: steps, scoring, and the worked example match the code. Privacy: "until the room is deleted: Close the room, or 6 hours after the room's last use" matches `ROOM_IDLE_HOURS = 6` (`api/rooms.php:100`). llms.txt matches. Deploy guide: migration steps match. Asset names: OBS-72-05. |

### Setup, migration and other pages

| # | Criterion | Status | How checked and evidence |
|---|---|---|---|
| 32 | Admin saves `party_enabled` | PASS | Scratch site (`8027`, scratch database, generated test login held in an environment variable only): the checkbox saved ("Settings saved."), the scratch row became 1, checked after reload, the index card showed. The owner's Admin was not used. Scratch database seeded with two settings copied from the owner's `categories_per_game` and `timer_seconds` (not secret), needed for validation. |
| 33 | Integration Quiz still loads without errors | PASS | Title "Mokh Rush Integration Quiz", no page errors. |
| 34 | Un-migrated database gives a clear message; no room is left behind | PASS | Scratch database with the `party` column dropped: `party_create` 503 "Party games are not set up on this server yet.", 0 rooms left; Phone buzzer `create` 201. |
| 35 | Migration is safe to run again; the owner's database | PASS | `ADD COLUMN IF NOT EXISTS`. The owner's `game_rooms.party` column is already present (longtext). Migration not re-run on the owner's database. |
| 36 | Phone buzzer regression: helpers, Golden Goal bets, New Game closing a room, second host tab, and a full board game with phones | PENDING | HTTP PASS on the calls: `hint` (201), `bet` (201), `start_bets`, `close_bets` (bets list), `reveal_bets` (amounts), freeze, `close`, `x2` arm with no question open (201). Not done: the board game in the browser (answers, Freeze, Hint and x2 through to a result, Golden Goal through to results, New Game, second host tab). The `doubles` field of `open_question` not read. |

### Phone and host situations

| # | Situation | Status | Evidence |
|---|---|---|---|
| 37 | Full English game, 3 phones, 6 rounds, to the standings | PASS | Scripted run, no page errors. |
| 38 | Full Arabic game, 8 phones, 6 rounds, Arabic interface, to the standings | PASS | Scripted run, no page errors, no overflow, "play again" control present. |
| 39 | 8 phones with a long name | PASS | The 8th name shown. A 38-character name was shown cut to 30 characters (OBS-72-06). |
| 40 | Offline send on a phone | PASS | "Not sent. Check the connection and try again."; the typed text stays; resend after going back online: "Sent". |
| 41 | Release mid-round, and rejoin | PENDING (release and new phone PASS; same phone rejoining not run) | Release: the phone goes to `join.html`. New phone on the freed name: waits for the next round (row 26). Same phone rejoining in the browser not run. |
| 42 | Back button on a phone in the game | PASS | Leaves the game for the previous page; nothing gets stuck. No control in the page to leave (OBS-72-03). |
| 43 | Longest eligible question at 375 px | PENDING | Random questions in six rounds per language: no overflow. The longest question not measured. |
| 44 | Fast double tap on a phone option | PASS | Browser: double click on an option in round 3: one submission, normal result, no error. |
| 45 | Host tab hidden during a step | PENDING | Not run. |
| 46 | Slow network on host or phones | PENDING | Only the offline case (row 40) was run. |
| 47 | One phone in two rooms | PENDING | Not run. |
| 48 | Real phones (iOS Safari, Android) and a camera scan of the QR code | PENDING | Needs hardware. |
| 49 | Live site (`mokhrush.online`) | PENDING | Not deployed; the local branch only. |
| 50 | Host closed during writing: a phone says what it is waiting for | FAIL | Browser, host page closed at writing, 75 s later: all three phones show the writing form open, timer 0, no message (no "waiting for the shared screen", no "time's up"). Players can still type; a send after the grace gives "too late". BUG-72-03. |

### Question samples (read-only)

| # | Check | Status | Notes |
|---|---|---|---|
| Q-EN | 30 English questions: no list of options in the question; the answer does not give itself away by style | PASS | Notes: question 98 (answer "90", fillers "80" and "100") and 333 (answer "2005", fillers "2004" and "2006") have the real answer as the middle value. That only shows when fakes are missing and fillers appear. BUG-72-04. Question 1967 has "Khan" in all three options (weak). |
| Q-AR | 30 Arabic questions: complete Arabic version; no list of options; style | PASS | Question 471: Latin answer ("Character.AI") in an Arabic game with two Latin fillers: stands out. BUG-72-04. Question 1779 shares "رياضيات" with its nearest filler (weak). |
| Q-AR-pool | Whole Arabic pool (1,066 eligible): answers with no Arabic letters | PASS with notes | 43 answers have no Arabic letters. Samples: numbers and symbols (11, 90, 18, "H2O") and a few Latin words ("Rizz", "Au", "Up", "Character.AI" in the sample). The count was not split further. |

## Bugs

Severity: Critical (a secret leaks or the game can't be played), Major (a secret or a rule breaks on a normal path), Minor (wording, rare case, UX).

### BUG-72-01 (Major): a new phone on a released name learns that name's fake and pick

- **Steps:** Create a room with three names. Start Bluff. Contestant 0 sends "Alpha Secret". The host releases contestant 0. A new device joins as contestant 0 in the same round. Call `party_state` with the new device token during writing, then during picking.
- **Expected:** The new phone holds nothing from the old phone's entry (D-90: no reply holds who wrote a fake before the reveal; a phone that is not in the round gets no `mine` and no `own`).
- **Actual (checked over HTTP):** At writing, the new phone gets `"mine": "Alpha Secret"`. At picking, the option by that name is marked `own: true` ("Yours", disabled) and `mine` shows the old phone's pick. So a stranger with the room code learns which fake was written by that name.
- **Location:** `api/party.php:242` (`$mine = $you === null ? null : ($sent[$you] ?? null);`) and `api/party.php:248` (`'own' => ...in_array($you, ...)`). Neither checks `party_active()`, unlike `party_submit()` (line 444).
- **Fix idea:** make `$mine` and `own` depend on `in_array($you, party_active(...))`, and add a secrets-test case for a new phone on a released name at writing and at picking.

### BUG-72-02 (Minor): a fake with a doubled article matching the real answer is accepted

- **Steps:** Play a round whose answer starts with "A" (for example "A computer virus"; the secrets test draws such a question). A player sends "the A COMPUTER VIRUS".
- **Expected:** 409 `truth`, because D-90 e ignores a leading "the/a/an" and the answer is the real one.
- **Actual:** 201. The fake appears beside the real answer. The cause is that `match_key()` strips the leading article once, so "the a ..." stays "a ...".
- **Location:** `api/party.php:62` (the leading-article pattern applied once); `api/party.php:468` (truth check).
- **Effect:** `tests/party-secrets.test.php` lines 332 to 334 fail on the drawn questions that start with "A" (1 FAIL in 4 runs). The developer's notes say 3 OK runs.

### BUG-72-03 (Minor): phones don't say what they are waiting for when the host page is away

- **Steps:** Start a round, close the host page during writing, wait past the 60 s deadline.
- **Expected:** The phone says that the game waits for the shared screen (or that time is up), and offers no more input, or says that it will go on when the host is back.
- **Actual:** All three phones show "Write a fake answer", timer 0, the input still open, and no message. The step never ends until the host returns (known limit in the developer's notes).
- **Location:** `js/party-play.js` `renderMessage()` (line 195) and `render()`: no branch for "deadline passed, the host is away".

### BUG-72-04 (Minor, content): question rows that give the answer away

- **Steps:** Draw question 98 or 333 (English), or 471 (Arabic), in a Bluff game.
- **Expected:** Options with no pattern that points to the real answer; the answer in the game's language.
- **Actual:** 98 and 333: the real answer is the middle value of three numbers, but only when fillers appear (fakes missing). 471: the Arabic game shows a Latin answer.
- **Location:** question bank rows 98, 333, 471. Not changed (the owner said not to change questions). The owner can edit or remove them, or the game can skip numeric questions whose fillers are close.

## Observations and owner decisions (not counted as bugs)

- **OBS-72-01 (host tap):** `js/party.js:438` ignores every tap within 0.8 s of a step change, not only a second tap. The developer's note 8 says "a second tap"; the code also drops the first. Observed: a single tap at once does nothing; a tap after 1.5 s works. The owner may want a clearer rule.
- **OBS-72-02 (focus, not measured):** the focus ring is a faint box-shadow that Windows high-contrast mode drops (`css/party.css:43`). Measure it or accept it.
- **OBS-72-03 (decision, no leave control):** a phone has no control to leave a party game (`party-play.html`). After the final standings it stays there. The owner decides whether a "Leave" control is needed (no criterion asks for one; "play again" keeps the room together).
- **OBS-72-04 (decision, D-90 d):** a phone can learn the real answer while writing. Refused fakes (409 `truth`) are not stored and there is no limit on attempts, so a script can try candidate answers and learn the answer before the picks. D-90 d accepts the refusal, not the unlimited attempts. Owner: accept, or add a limit per phone and step.
- **OBS-72-05 (deploy guide):** `docs/deploy-hostinger.md:248` says "the new hashed `js/party.*.js`". The repo's party files are `js/party.js` and `js/party-play.js` (not hashed), while other site files carry hashes (`js/game.3ac7e5e7.js`). Either hashing happens at release (then the guide is a reminder) or the party files need the same treatment. Owner to confirm.
- **OBS-72-06 (name cut):** a 38-character name was shown cut to 30 characters (`ROOM_NAME_MAX = 30`, `api/rooms.php:111`). The cut point (form or server) was not identified, and no message was seen.
- **OBS-72-07 (public answers, D-20):** `/api/questions.php` shows answers to anyone who knows the URL, so a phone could look up the real answer during a round. Accepted in D-20; noted here because it bears on the secrets goal.
- **OBS-72-08 (room kind before token):** `find_room()` answers "This room is for another kind of game." (409) before the token check, so anyone with the public room code learns whether it is a party room. Accepted: codes are public.
- **OBS-72-09 (test count):** the developer's notes say 53 unit checks; the file has 54.

## Data hygiene

- **Owner's settings:** `party_enabled` was not present at the start and is not present at the end (0 rows). It was added for the card test (1, then 0) and removed each time. The `categories_per_game` and `timer_seconds` rows were only read (copied into the scratch database).
- **Owner's rooms:** every party room created by my runs was deleted (12 earlier, then the rest; 0 party rooms remain). Phone buzzer test rooms were closed by the scripts (`close`). No owner room was touched.
- **Scratch databases:** `brainrush_scratch_72` was created for the un-migrated check and again for the Admin check; both were dropped.
- **config.php:** one `cp api/*.php` into the scratch folder copied the real `api/config.php` for a moment; it was overwritten with a wrapper that includes the real file and overrides only the database name (and, on the Admin site, the test login), then the folder was deleted. Nothing from it was printed or sent anywhere.
- **Admin test login:** a generated test password existed only in an environment variable during the test and is not written anywhere. The scratch site is removed.
- **Scratch files:** test scripts and screenshots are in the session scratch folder, not in the repo. The worktree has no new file other than this report.
- **Names used:** "Team A", "Team B" and similar only.

## Owner decisions needed

1. BUG-72-01 (Major): fix before the PO's review.
2. OBS-72-03: a leave control, or none.
3. OBS-72-04: accept the unlimited refusal oracle (D-90 d), or add a limit.
4. BUG-72-04: question rows 98, 333, 471 (edit or remove).
5. OBS-72-05: hashed names for the party files at release.
6. Rows 6, 8/36 (phone buzzer board game in the browser), 29, 30, 41, 43 to 49: need a real phone, a screen reader, a same-phone rejoin, or the live site. Marked PENDING.

## Verdict

**NEEDS FIXES.** One Major secret leak (BUG-72-01): a new phone on a released name sees that name's fake and its own pick. Minor issues: the article duplicate (BUG-72-02, which also makes the secrets test flaky), the stuck-looking phone when the host is away (BUG-72-03), and three question rows (BUG-72-04). The game plays end to end in English and Arabic with 3 and 8 phones, the layout has no horizontal scroll, the Admin switch saves and drives the card, and the un-migrated database gives a clear 503. Once BUG-72-01 is fixed, re-run `tests/party-secrets.test.php` several times and add the released-name case to it.

## Retest (fix loop 1, 2026-12-23, same day)

Ports 8030 and 8031 (8024/8025 were not used). The secrets test was run once, when TIME_WAIT was under 1,500. Each browser run used its own contexts. Everything below was run by me in Playwright or over HTTP unless marked otherwise. Nothing was committed.

### Fixes retested

| Item | Status | Evidence |
|---|---|---|
| BUG-72-01 released name sees the old fake (Major) | FIXED (PASS) | Over HTTP on 8030: after the release, a new phone on contestant 0 gets `mine: null` at writing. `tests/party-secrets.test.php` on 8030/8031: OK, 44,046 checks (the new released-name case adds 324 checks). |
| BUG-72-02 doubled article (Minor) | CLOSED, not a product fault | Per coordinator: nobody types "the A COMPUTER VIRUS"; the test generated it and is corrected. The secrets test passes. |
| BUG-72-03 phones stuck at timer 0 when the host is away (Minor) | FIXED (PASS) | Host closed during writing, 64 s: all three phones show "Time is up. Wait for the shared screen.", form hidden. |
| BUG-72-04 Latin answers in Arabic games (Minor, part) | FIXED (PASS) | 60 Arabic questions drawn through `bluff_question()`: 0 answers with Latin letters and no Arabic letters. Rows 98 and 333 kept (numeric answers are fine for Bluff). |
| Focus ring in forced colours (OBS-72-02) | PARTIAL | Host setup Tab pass: every stop shows a focus outline or box-shadow (`css/party.css` change in place). Forced-colours mode not emulated here, so not confirmed. |
| "3.5" and "35" are different answers | Not checked by me | Developer's change; covered by the unit tests in `tests/party.test.php` (54 checks run, OK). |

### Bluff retest

| Situation | Status | Evidence |
|---|---|---|
| Host reload while picking | PASS | Title "Which one is real?" kept after reload. |
| Host reload while showing the result | PASS | Title "The result", Next visible; Next then moves to writing (isolated 3-player run). |
| Host reload at the end (standings) | PENDING | Not run. |
| Host closed while picking, reopened 5 s later | PASS | Phones kept their 8 option buttons while the host was away; reopened host shows the same picking step. |
| Released player rejoins with a new phone | PASS | Team H released, new phone joins that name, shown "This round: +0" (waits for the next round). Same phone rejoining with its old device token not run. |
| One phone in two rooms | PENDING | Not run. |
| Slow or failing network | PENDING | Not run (only the offline send earlier). |
| Longest bank question (382 characters, enabled points) and a 40-character fake with no spaces, 8 phones | PASS | Overflow 0 px on the phone and on the host at 1366 x 768. The question is the longest with enabled points, not filtered by the answer rules. |
| Keyboard-only through every Bluff screen, with focus screenshots | PARTIAL | Host setup page Tab pass: focus visible on each stop. Phone screens and the game screens not walked by Tab. |
| Text contrast, both new pages | PASS (sampled) | Host page: hint 7.43, label 7.43, heading 11.04, primary button 10.68. Join page: hint 8.42. Phone play screen not measured. |
| Intermittent stall after a host reload on the result (BUG-72-05 below) | OPEN | Did not repeat in the isolated run or in the second 8-player run. |

### Phone buzzer regression (through the pages)

| Step | Status | Evidence |
|---|---|---|
| Board game, 3 phones, 5 categories, 30 questions to the end | PASS | Host board, 30 cells, all used; no page errors. |
| Answers from phones | PASS | Answers appear and the host marks them. |
| Freeze | PASS in run 2, FAIL in runs 3 and 4 (BUG-72-06) | Run 2: the frozen phone got "You are frozen: send your answer when the freeze ends.". Runs 3 and 4: the Freeze button click timed out after ×2 was armed on the board screen. |
| Hint | PASS (line shown) | "Hint:" line shown. The question had no pattern shown in my log; the hint content not checked. |
| ×2 | PASS (armed from the board screen) | Phone armed ×2 before the first question; host shows "Correct (+200)" once. The button is not clickable during a question, which is the expected rule. |
| Tie into Golden Goal, with bets | PASS | Setting final_round temporarily set to 1 (restored to 0). End Game with a 3-way tie at 0 offers "Go for goal" / "Skip to results"; phone bet "Bet locked: 100". Host continues; the Golden Goal question not finished. |
| Results after Golden Goal | PENDING | Not reached in my run. |
| Second host tab and "Use this tab" | PASS | Second host tab: the first tab shows "Open in another tab". "Use this tab" on the first tab restores it; the second tab then shows the notice. |
| New Game closes the room | NOT VERIFIED (BUG-72-07) | My run did not reach New Game. Phones were on `join.html?room=` afterwards and the lobby of that code answered 200. |

## New bugs (retest)

### BUG-72-05 (Minor, intermittent): round 2 writing box did not appear after a host reload on the result

- **Steps:** 8 phones, six rounds. Round 1 ends, the host reloads on the result, then taps Next. Round 2's writing box is hidden for phone 3 for 20 s.
- **Expected:** Writing starts and every phone shows the box.
- **Actual:** Failed in 1 of 2 runs. Passed in the second run, and in a 3-player isolated run of the same steps.
- **Location:** unknown. Likely the host's Next guard (`js/party.js:438`) if the tap lands in the 0.8 s window after the reload; not confirmed.

### BUG-72-06 (Minor, to investigate): Freeze click failed after ×2 was armed

- **Steps:** Arm ×2 on the board screen, then open a question and tap Freeze on a phone, then pick a target.
- **Expected:** The Freeze picker opens (it did in run 2 without ×2).
- **Actual:** In runs 3 and 4 the click timed out (the picker did not appear). Not reproduced over HTTP (the HTTP helper calls were not repeated with ×2 armed).

### BUG-72-07 (open, possibly Major): phones returned to join.html during the Golden Goal run

- **Steps:** Board game to the end, tie, Golden Goal bets, host second tab, "Use this tab", then New Game.
- **Expected:** Phones stay in the room until New Game closes it.
- **Actual:** After the Golden Goal stage the phones were on `join.html?room=` when I checked. The cause (takeover, Golden Goal, or the New Game click failing) is not diagnosed. The lobby of the code still answered 200.
- **Action:** A focused run is needed: the same steps, checking the phone URL after each step.

## What stays PENDING (needs hardware, screen reader, or the live site)

- Real phones (iOS, Android), the QR camera scan.
- Screen reader and forced-colours mode.
- Live site.
- Host reload at the end (standings), one phone in two rooms, slow network, host tab hidden: not run by me, no hardware needed; they are on the next run list.
- Phone-screen keyboard pass and focus screenshots: not run by me.
- Results after Golden Goal, New Game closing the room (BUG-72-07).

## Counts (this retest)

- Bugs open: BUG-72-05 (Minor, intermittent), BUG-72-06 (Minor, to investigate), BUG-72-07 (open, possibly Major). Closed or fixed: BUG-72-01, BUG-72-02 (not a fault), BUG-72-03, BUG-72-04 (Arabic part).
- Verdict: **NEEDS FIXES** until BUG-72-07 is diagnosed; the Major secret leak (BUG-72-01) is fixed.

## Data hygiene (retest)

- `final_round_enabled` set to 1 for the Golden Goal test and restored to 0.
- `party_enabled` row never set during the retest; none exists at the end.
- All rooms created by my scripts were deleted (party and Phone buzzer rooms with "Team" names, and any party rooms in the last six hours); 0 remain.
- Servers on 8030 and 8031 stopped. Port 8014 was not touched and was not listening when I checked at the end.
- Scratch scripts and screenshots are in the session scratch folder, not in the repo.

## Final check (coordinator, 2026-12-23)

Verdict: **PASS for everything that can run locally.** This section replaces the open items above.

| Item | Result |
|---|---|
| BUG-72-05 round 2 box missing after a host reload | NOT A FAULT. The server log has no requests from 04:24:15 to 04:49:39: the computer was asleep in the middle of that run. Host reload on the result with Next tapped at once: passed in rounds 2 and 3. |
| BUG-72-06 Freeze fails after x2 | NOT A FAULT. The script never pressed "Use" in the x2 confirm popup, which blocks the page behind it. With it pressed, x2 is armed and Freeze works. |
| BUG-72-07 phones on join.html during Golden Goal | NOT A FAULT. Phone buzzer phones play on join.html. The script never tapped "See results". Golden Goal bets pay out on the phones, results show, New Game closes the room (lobby 404). |
| **BUG-72-08 (Major), new: database deadlock between rooms** | FIXED. `party_start` answered 500 once while another room was in use. `delete_idle_rooms()` runs on every rooms request and its DELETE by `seen_at` also locked the longest-quiet active room. This is in the live Phone buzzer code too. It now finds idle rooms first and deletes them by id. New test in `tests/party-secrets.test.php`: fails on the old code, passes on the new. |
| Same phone reopening the join link, one phone in two rooms | PASS |
| Offline send (message, text kept, sends when back), 3 s slow network, host page reporting itself hidden | PASS |
| Host reload at the end | PASS, same standings |
| Keyboard only: writing and picking on the phone, with focus screenshots | PASS |
| Lowest text contrast: phone writing and picking 7.43, host result 5.19 | PASS |

Still pending, needs hardware or the live site: real phones, QR camera scan, screen reader, forced-colours mode, live site.

## PO acceptance (2026-12-23)

**US-72: ACCEPTED**, pending the owner's local Chrome test. The PO read the code and ran nothing.

- Every criterion is met in code or by a reported run, except the camera scan of the QR code, which is pending the live check with real phones.
- BUG-72-05 to 07 are accepted as script faults. The code agrees for 06 (the x2 confirm popup blocks the page) and 07 (only a party room leaves `join.html`). For 05 the suspected cause, the 0.8 s tap guard, can't act after a reload (`movedAt` starts at 0); the sleeping computer rests on the report.
- BUG-72-08: the fix is correct by reading. The final check does not say that the whole secrets test, the unit tests and a Phone buzzer game were run again after it.
- Focus on the result, standings and "Open in another tab" screens rests on the CSS; no run is reported.
- The developer's choices 1 to 8 are accepted (1 to 3 recorded in D-90 i and j). Choice 9, the Arabic names, is for the owner.

### After the PO review (coordinator, 2026-12-23)

- **BUG-72-09 (Major), new: phones joining at the same instant got a 500.** Raised by the PO from reading `room_join()`, then reproduced: 8 phones at once on 4 servers, 40 rooms: 107 of 320 joins failed. Live Phone buzzer has the same code. FIXED: the join locks the room row first. Same run after the fix: 320 of 320 joined; three phones on one name always give one 200 and two 409. New test in `tests/party-secrets.test.php` fails on the old code.
- Run again after both fixes (BUG-72-08 and -09): `php tests/party.test.php` (54 checks, OK), `php tests/party-secrets.test.php` with two servers (44,251 checks, OK), the Bluff browser script (18 checks), and a Phone buzzer game in the browser (answers, x2, Freeze, takeover, Golden Goal, results, New Game).

### Owner CR: awards on the final standings (coordinator, 2026-12-23)

- `php tests/party.test.php`: 62 checks, OK (8 new for the awards). `php tests/party-secrets.test.php` with two servers: 44,278 checks, OK; the awards reach nobody before the end.
- A full 6-round game in the browser, 8 names and 5 phones: titles match who fooled whom; 8 rows end at 684 px on 1366 x 768; no horizontal scroll at 375 px; Arabic right to left; a host reload keeps the awards; no page errors.

### Owner CRs: controller plays, clearer round points (coordinator, 2026-12-23)

- `php tests/party-secrets.test.php`: 45,025 checks, OK, with a new part for a playing controller (gets contestant 0's view and no more; no token, a wrong token or a released name gives the plain shared screen). `php tests/party.test.php`: 62 checks, OK.
- Browser, controller and 2 phones in English, 6 rounds; controller and 7 phones in Arabic: names form errors, popup write and pick by mouse and keyboard, real answer refused, own fake locked, no other fake on the page before the pick, host reload keeps the popup, both time-ups, play again, 375 px without sideways scroll. All passed.
- Browser, empty controller name (shared screen only): the earlier 18 checks passed.
- Result screen: total and this round's points on separate labelled lines, checked with 3 and 8 players in both languages.

### Owner CRs: end the game, players' end buttons, 2 players (coordinator, 2026-12-23)

- `php tests/party-secrets.test.php`: 45,656 checks, OK, with an early end and a 2-player game added.
- Browser: End the game from the popup and the page, while writing, picking and at the result; cancel; phones get Join new game and Main Menu, both open the right page; controller and 1 phone play in English and Arabic; the controller alone cannot start. All passed.

### Owner CRs: 5 options for 2 players, Party games on the setup page (coordinator, 2026-12-23)

- `php tests/party-secrets.test.php`: 45,726 checks, OK; 120 random questions (60 per language) all gave 5 options for 2 players.
- Setup page in the browser, 20 checks, all passed, with Party games as a third top card (it replaced a Game control choice the same day): hidden while the switch is off, also when it was remembered; picking it shows only Bluff; remembered after a refresh; to and from With friends, Tournament, Phone buzzer and AI Roulette; Enter starts nothing; Arabic; 375 px; a Host control game starts; Integration Quiz loads.

### Owner CRs: renamed to Liar Liar, no shared screen (coordinator, 2026-12-23)

- Phones show the same result (authors, pickers, points, totals) and the same standings with awards as the controller page: text compared in full browser games with 3 players (English) and 8 (Arabic), and it fits 375 px. A 2-player game passes too.
- `php tests/party.test.php` 62 checks and `php tests/party-secrets.test.php` 45,738 checks, OK. Setup page: 20 checks, OK.
- Not tested: real phones.
