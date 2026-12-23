# US-72 Party room and Bluff: developer notes

Story: US-72 (Epic E22 Party games), decision D-90, Party Sprint 1. Branch `party-bluff` (worktree `BrainRush-party`), built 2026-12-23. Migration: `sql/migrate-add-party.sql`, before the code.

## Files

| File | Change |
|---|---|
| `sql/migrate-add-party.sql` (new), `sql/schema.sql`, `sql/schema-hosted.sql` | `game_rooms.party JSON NULL` after `q_hint`. No settings row: missing means off. |
| `api/party.php` (new) | Rules (pure functions), the room lock, the one view, moving between steps, the five `party_*` handlers. Include-only. |
| `api/rooms.php` | The `party_*` routes, which load `party.php` only for themselves. `find_room()` refuses old calls in a party room and party calls in a Phone buzzer room (`ROOM_PARTY_SHARED` lists the shared ones); it recognises a party room from `state`, never from the new column. The insert loop of `room_create` is now `insert_room()`, shared with `party_create`. A 503 text for the party calls. |
| `party.html`, `js/party.js` (new) | The shared screen: names, room, game choice, rounds, standings. |
| `party-play.html`, `js/party-play.js` (new) | The phone. |
| `css/party.css` (new) | Both pages, on top of `css/style` and `css/join`. |
| `js/join.*.js` | A party room goes to `party-play.html`, before `isValidState()`. |
| `index.html`, `js/game.*.js`, `css/style.*.css` | The card under With friends and its `party_enabled` check. |
| `api/settings.php`, `admin.html`, `js/admin.*.js` | `party_enabled`, as `speed_enabled`. |
| `js/i18n.*.js` | `party.*` in English and Arabic. |
| `tests/party.test.php`, `tests/party-secrets.test.php` (new) | See below. |
| `docs/spec.md`, `docs/deploy-hostinger.md`, `how-to-play.html`, `privacy.html`, `llms.txt` | The new game, the stored text, the migration. |

## How it works

- **State.** `game_rooms.party` holds the whole game. `phase`: lobby, write, pick, result, end. `step` goes up on every move and is the `seq` of the entries in `room_answers`; it is copied to `q_seq`, and `q_open` stays 0, so the old answer call can't write even without the refusal.
- **Secrets.** Every reply is `party_view()`, built from named fields per phase. An option's id is its place in the shuffled list. The host gets the same as a phone, without `mine` and `own`.
- **Moving on.** The view says `ready` when every player of the round is in, or the deadline and 2 s of grace are over. The host page then calls `party_advance` with the step it leaves. The room row is locked first, so entries and moves are taken one at a time and a repeat finds the step already left.
- **Players of a round.** The round keeps the hash of each player's phone. A released, new or changed phone no longer matches, so it holds nothing up and waits for the next round.
- **Later games** add their name to `PARTY_GAMES`, their phases, and a branch where `party_start`, `party_advance`, `party_submit` and `party_view` now call Bluff.

## Choices to check

1. **Matching goes a little further than D-90 e.** All spaces are ignored, not only extra ones ("Spider-Man", "Spider Man" and "Spiderman" are one answer). Arabic digits equal 0-9 and common Latin accents are dropped (Pelé, Pele). Without these the list could show the real answer twice.
2. **The real answer in the other language is refused too** (typing "Anghami" in an Arabic game), and so is any text in the answer's brackets, not only after "accept".
3. **A released player's fake stays in the round** if it was already sent, and still earns points. Taking it out would change the list while others pick.
4. **A name released and joined again in the same round waits for the next one**, as a late joiner does.
5. **One tap picks**, with no confirm.
6. **The phone's result shows the real answer and the player's own points**; who wrote and picked what is on the shared screen only.
7. **A step ends 2 to 3 s after the countdown shows 0**: 2 s of grace for entries on their way, then the next poll.
8. **A second tap on the host's button within 0.8 s of a step change is ignored**, so a double tap can't skip the next step.
9. **Arabic names**: the card is "ألعاب السهرة" and the game "الخدعة". Please check the wording.

## Tests run (local, PHP 8.0.30, MariaDB 10.4.32)

- `php tests/party.test.php`: OK, 53 checks.
- `php tests/party-secrets.test.php http://localhost:8024 http://localhost:8025`: OK on 3 runs one after the other on the final code (it draws random questions, so runs differ). Two rooms (3 phones in English, then a replay in Arabic; 8 phones in Arabic) with every host, lobby and phone reply and the old `state` and `answers` calls checked at every step. Four `party_advance` calls at once through two servers score once. Also covers own fake, late entry, grace, fake equal to the real answer, late joiner, released player, second host tab, wrong tokens, and a Phone buzzer room through the same file.
- The same test against four broken copies of the API (authors leaked, answer leaked, old calls let through, step ignored): it failed on each, as it should.
- Without the column (a temporary database): `party_create` answers 503 and leaves no room; Phone buzzer `create` and `lobby` work. The migration ran twice without an error.
- Browser (Playwright, installed Chrome; separate contexts as separate phones; a scratch script, not in the repo): full games with 3 and 8 players, English and Arabic, host 1366 x 768 and phones 375 px. Field errors, QR, refresh of a phone and of the host, play again, second tab, release, close, keyboard start, send and pick, no sideways scroll, no page errors. Tabbing through the names form, the lobby, a round and the phone's writing and picking steps: every control reached by Tab shows its focus. A `claim` that fails on a reload is tried again. The real 60 s and 30 s timers with nobody sending.
- The card with the setting missing, off and on; the Admin box (its save was intercepted); the Integration Quiz loads; one Phone buzzer question in the real pages.
- Questions that fit the rules in the local bank: 1064 in English, 1066 in Arabic.

## Not tested

- Real phones, iOS Safari, and scanning the QR code with a camera.
- A screen reader. Focus visibility on the result, the standings and the "Open in another tab" notice was not checked by script.
- Golden Goal and the phone helpers in Phone buzzer (their code is unchanged; the gate in `find_room()` lets their calls through).
- The live server.

## Known limits

- The game waits while no host page is open: there is no cron. It goes on when the page is back.
- With browser storage disabled a phone can join but can't move on to `party-play.html` with its place.
- Refusing the real answer tells that player what it is (D-90 d); until they send a fake they can go on guessing.

## How to run

`mysql -u root brainrush < sql/migrate-add-party.sql`, then `php -S localhost:8014` in the worktree. Open `http://localhost:8014/party.html`. The card needs Admin > Game settings > Party games. For real phones start the server on `0.0.0.0` and open the page by the computer's network address.
