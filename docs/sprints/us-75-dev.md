# US-75 Meen Fina?: developer notes

Story: US-75 (Epic E22 Party games), decision D-90 aq to ay, Party Sprint 4. Arabic: مين فينا؟; `fina` in the code. Branch `party-meen-fina` (worktree `BrainRush-party`), built 2026-12-29. SQL before the code: `sql/add-party-fina-prompts.sql`. No migration.

## Files

| File | Change |
|---|---|
| `sql/add-party-fina-prompts.sql` | New: the 60 approved prompts, `INSERT IGNORE`. |
| `api/party.php` | `fina_top()`, `fina_awards()`, `fina_next_round()`, `fina_advance()`; `party_prompt()` draws a prompt for this game and The Big Bid (was inside `auction_next_round()`); `party_vote()` and `party_candidates()` were `imposter_vote()` and `imposter_candidates()`. |
| `js/party-view.*.js` | The names to pick from (with the player themselves), the result, 4 award icons. |
| `js/party.*.js`, `party.html`, `index.html` | The game choice, `?game=fina`, the card between The Big Bid and Head to Head. |
| `js/i18n.*.js` | Texts in English and Arabic. |
| `tests/party.test.php`, `tests/party-secrets.test.php` | Top choices and awards; full rounds over HTTP. |
| `api/rooms.php`, `api/game-log.php`, `sql/schema*.sql` | Only comments. |
| Docs, `how-to-play.html`, `privacy.html`, `llms.txt` | The new game. |

No CSS change. `js/party-play.*.js` needed none: the phone draws everything from `js/party-view.*.js`. The pre-commit hook renames the changed js files and updates the pages.

## How it works

- **Steps.** vote, result. The vote phase is the one of Who's the Faker?; only that game still refuses a vote for yourself (`own`).
- **Votes** are in `room_answers` until the step ends, then in `$party['question']['votes']` and the log. The view has no field for them before the result.
- **Top choice.** The most votes, at least `FINA_AGREE` (2); several on a tie; an empty list when nobody has 2.

## Arabic texts to review

| Where | Arabic | English |
|---|---|---|
| Card | مين فينا ممكن يعمل كده؟ صوّتوا وشوفوا هتتفقوا ولا لأ. من 3 إلى 8 لاعبين من موبايلاتهم | Who of us would do that? Vote and see who agrees. 3 to 8 players on their phones |
| Game choice | السؤال ده ينطبق على مين أكتر؟ كل واحد يختار لاعب، وممكن يختار نفسه. من 3 إلى 8 لاعبين، 8 جولات، 20 ثانية لكل جولة. لو اخترت اللي أغلبكم اختاره: 100 نقطة. | Who fits the question best? ... If you pick the group's top choice: +100. |
| Too few names | اللعبة دي محتاجة 3 أسماء على الأقل | This game needs at least 3 names |
| Too few phones | لازم 3 لاعبين على الأقل ينضموا قبل ما تبدأ. انضم لحد دلوقتي: {n}. استنى الباقيين. | At least 3 players must join before you can start. ... |
| Vote | اختار واحد منكم | Pick one of you |
| Own name | أنت | You |
| Result | اختيار الأغلبية | Top choice |
| Result | متفقتوش على حد. مفيش نقط الجولة دي. | You don't agree on anyone. No points this round. |
| Award | نجم السهرة (أصوات من الناس) | Star of the show (votes received) |
| Award | حافظنا كلنا (أصوات لاختيار الأغلبية) | Knows us all (votes for the top choice) |
| Award | أكبر معجب بنفسه (مرات اختيار نفسه) | Own biggest fan (votes for themselves) |
| Award | رأي مستقل (اختيارات محدش غيره اختارها) | Mind of their own (picks nobody else made) |

They are in Egyptian dialect, as in The Big Bid and Head to Head.

## After the test (`us-75-test-report.md`)

- **BUG-75-01**: not a defect. The pre-commit hook renames the changed js files and updates the pages.
- **BUG-75-02**: intended, as in Who's the Faker?. A reply holds only the player's own vote (`mine`); the story now says so.
- **BUG-75-03**: fixed, the date in `privacy.html`.
- **BUG-75-04**: not changed. The setup of Who's the Faker? shows the error in the same place.
