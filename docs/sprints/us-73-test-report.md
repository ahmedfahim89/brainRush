# US-73 Who's the Faker?: test report

Tested 2026-12-23 and 2026-12-24 in the worktree `BrainRush-party` (branch `party-imposter`, uncommitted), in the browser pane (Chromium).
Verdict: both bugs found are fixed; nothing Critical or Major was found.

## Automated tests

| Test | Result |
|---|---|
| `php tests/party.test.php` | OK, 135 checks |
| `php tests/party-secrets.test.php` | OK, 69,472 checks, 261 full dumps |
| `node tests/awards.test.js` | passed |
| `php -l`, `node --check` | clean |

The PHP and API tests ran before the two fixes below, which change only `js/party.*.js` and `js/party-view.*.js`.

## Bugs

| ID | Severity | What | Status |
|---|---|---|---|
| BUG-73-01 | Minor | Opened from this card with 3 rows and one left blank, the error said "Name is required" and not that the game needs 3 names | Fixed, retested |
| BUG-73-02 | Minor | A finger that a phone reports with no size was taken for a screen reader, so the word came back for 3 s after letting go | Fixed: only a press shorter than 100 ms can be a screen reader's. Retested with simulated events. Left: on such a phone a tap under 100 ms still shows the word for 3 s |

## Passed

- Setup: card, game choice, hints, the 3-name and 3-phone minimums, a 2-name room refused.
- A whole game in English and Arabic: talk, vote, last chance, result, 5 rounds, standings, points, awards.
- Hold button, on phone and controller page: release, sliding off, blur, page hidden, Space and Enter, a redraw while held, the step ending while held, a screen-reader click (3 s).
- Secrets: no early word or faker in any reply; every phone matches the host except its own fields; self-vote refused.
- Late joiner, name takeover, release during each step, double tap, refresh in talk, vote, last chance and result, last chance timing out (counts as no guess).
- Liar Liar full game and both games in one room with totals carrying on. Phone buzzer calls over HTTP.
- A room created before the deploy, simulated in the secrets test.
- 64 words, 8 per theme, no duplicate in English or Arabic.
- No sideways scroll at 375 px (home, phone page, guide, privacy) and 1366 px.

## Not tested

- Real phones (touch, the text-selection menu) and real screen readers (VoiceOver, TalkBack, NVDA).
- The live server.
- The "no words left" message in the browser; the full keyboard path; the Phone buzzer board in a browser.
- Party games switched off in Admin hiding the new card (code read only).
- Comeback of the night and Word thief in a played game (covered by the automated tests).
