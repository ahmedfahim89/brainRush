# US-74 The Big Bid: test report (D-90, Party Sprint 3)

Date 2026-12-24. Branch `party-auction` (worktree `BrainRush-party`), nothing committed. Windows, PHP 8.0.30, MariaDB, headless Chrome. Developer notes: `docs/sprints/us-74-dev.md`.

**Result: every criterion checked passes, 0 bugs open.** The game-tester ran the story and found no bug, but left 7 checks out. The coordinator ran those the same day (second table).

## Suites

| Suite | Result |
|---|---|
| `tests/party.test.php` | OK: 162 checks |
| `tests/party-secrets.test.php`, two servers | OK: 72160 checks, 296 full dumps |
| `tests/awards.test.js` | all tests passed |
| Tester's own API scripts | 81, 9, 5 and 9 pass; 1 false alarm in the script's own prompt count, checked in the database |

## Game-tester

| Area | Result | Evidence |
|---|---|---|
| Card, switch off, minimum of 2, prompts running out | PASS | Browser; API 409 `few` and `prompts` |
| Bids: two at once, equal, lower, own raise, 30, last 6 s, after 0, nobody ends early, no bids | PASS | API on two servers |
| Who counts, also after a release; count out of range or from someone else; stale step | PASS | API and browser |
| Counting with 600 ms delay | PASS | 7 taps at 330 ms: shown at once, server count right |
| Points, totals below 0, places, minus sign in Arabic | PASS | API; 320 px phone and 1366 px page |
| Late joiner, taken-over name, bidder released, nobody left to count, repeated advance | PASS | API |
| 60 prompts equal the review file, second import adds nothing | PASS | Import in a rolled-back transaction |
| Guide, spec, Privacy, llms.txt, deploy guide | PASS | Read against the behaviour |

## The 7 checks left out, run by the coordinator

| Check | Result | Evidence |
|---|---|---|
| Three games in one room, totals carry on | PASS | Browser (developer's script, run again) and API |
| A tap in the first half second does nothing | PASS | Browser (developer's script, run again) |
| Awards on the controller's page and the phone | PASS | Browser, Arabic: Keeps their word and All talk. The other titles only in the unit tests |
| Refresh while bidding, page and phone | PASS | Top bid, clock and lead kept |
| Room made before the deploy; Phone buzzer | PASS | Room and running round made by the code of `main`, carried on by this code; a Phone buzzer question answered in `join.html` |
| Sizes | PASS | No sideways scroll in any step: page at 1366 px, phones at 320 and 375 px; the page's standings also at 320 px |
| Whole game by keyboard, in Arabic with Arabic prompts | PASS | 6 rounds, Tab, Enter and Space only on the controller's page; visible focus on all 10 controls |

## Not run

Real phones, Safari, a real screen reader (markup only read), and the live server.

## Observations

- The page language and the game language are separate, as in the other two games: an Arabic game shows Arabic prompts, and each phone keeps its own page language.
- "Gave up" uses the browser's confirm box, as End the game does. While it is open on the controller's page, the game waits for the answer.
- A double tap slower than 0.2 s counts twice; -1 corrects it, except on the tap that reaches the bid.

## PO acceptance (2026-12-24)

**US-74: ACCEPTED**, with FU-156 before the commit and FU-157 after the merge.

Read: the story, D-90, the dev note, this report, the party code (`api/party.php`, `js/party-view.*.js`, `js/party.*.js`, `js/party-play.*.js`), the pages, the texts in both languages, the prompts file, the guide, Privacy, the spec, llms.txt, the deploy guide and the US-74 part of `tests/party-secrets.test.php`. I ran nothing: test results are taken from this report.

Rulings (D-90 al to ap):

- Bids and counter on the controller's page instead of the popup: accepted.
- The "Gave up" question holding up the controller's page: accepted. It can't change the points.
- 0.2 s double-tap guard: accepted, although a slower double tap counts twice, against the letter of "one tap counts once". −1 corrects it, except on the tap that reaches the bid.
- A count more than 2 s after 0 refused: as the story says, not a deviation.
- Next round with 1 phone left is not refused: accepted, as in Liar Liar.

Texts: the English is clear, and the Arabic says the same. Two style points for the owner are in FU-156.

Evidence limits: the half-second pause and three games in one room were checked in the browser by running the developer's own script again, and only two award titles were seen in a browser. Real phones, Safari, screen readers and the live server are still to be checked (FU-157).
