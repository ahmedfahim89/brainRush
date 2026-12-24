# US-74 The Big Bid: developer notes

Story: US-74 (Epic E22 Party games), decision D-90 ac to ak, Party Sprint 3. Arabic: بوق كبير; `auction` in the code. Branch `party-auction` (worktree `BrainRush-party`), built 2026-12-24. SQL before the code: `sql/add-party-auction-prompts.sql`. No migration.

## Files

| File | Change |
|---|---|
| `sql/add-party-auction-prompts.sql` | New: the 60 approved prompts, `INSERT IGNORE`. |
| `sql/schema.sql`, `sql/schema-hosted.sql` | Only a comment: the prompts and their file. |
| `api/party.php` | The game's rules (pure functions), its steps, bids and count; view, start, advance and submit know three games. |
| `api/rooms.php` | Only a comment. |
| `js/party-view.*.js` | `auctionPanel()`: the bids and the counter, shared by both pages; the result, titles and award icons; `signed()` for numbers below 0. |
| `js/party.*.js`, `party.html` | Third game choice, `?game=auction`, the panel on the page, the controller's count. |
| `js/party-play.*.js`, `party-play.html` | The same panel on the phone. |
| `css/party.*.css` | The panel. |
| `index.html`, `js/i18n.*.js` | The card; texts in English and Arabic. |
| `tests/party.test.php`, `tests/party-secrets.test.php` | See below. |
| `docs/spec.md`, `docs/deploy-hostinger.md`, `how-to-play.html`, `privacy.html`, `llms.txt` | The new game, its calls, what is saved, the deploy steps. |

No js or css file is new. The changed ones keep their present hashed names; the pre-commit hook renames them and updates the pages. `sw.js` lists no assets.

## How it works

- **Steps.** bid, deliver, result. All of the round is in `$party['question']`. A bid of 30, a count equal to the bid and Gave up move the step inside their own locked call.
- **`auction_ready()`** decides both the view's `ready` and whether `party_advance` may leave the step. Too early: the call answers 200 and changes nothing.
- **The judge** is worked out on each call (`auction_judge()`). One thing had to be stored for it: whether the controller plays (`plays`), because the room doesn't tell. It is set at the start of every round from the controller's device token, so rooms made before the deploy work.
- **A controller who only runs the page** has no device token, so `party_submit` also takes the host key. Only the count accepts it, and only when the controller doesn't play: a controller who is the bidder can't count with it.
- **Polls.** `party_state` now takes its time before it reads the game. Otherwise a poll overtaken by a count could look newer and set the count back on the judge's screen. This is for all three games.
- **The buttons** are made once and only relabelled. One that does nothing now is `aria-disabled`, not disabled, so it keeps the keyboard focus. New numbers, and a counter that has just appeared, take no tap for 0.5 s.
- **The count on a slow connection.** The judge's screen counts each tap at once. One request is on its way at a time; when it returns, the latest count goes out if it differs. Until the server has it, polls don't change the shown count. Without an answer (no network, or a server error) it is sent again until the time is up; that is safe because it is the whole count, not "one more". A refusal drops it and shows the server's count. Gave up goes out after the last count. The controller's page keeps polling and moving the game meanwhile. All of it is in `auctionPanel()`; each page only gives it how to send and how to show a refusal.

## Choices to check

1. **Bids and the counter are on the controller's page itself**, not in the popup of the other games: it would open and close with every bid.
2. **The top bidder's own buttons stay visible but greyed out** while they lead.
3. **A second tap within 0.2 s is taken as a double tap** (0.3 s before): accidental ones are usually closer together, and a judge at 3 a second taps every 0.25 to 0.35 s. A slow double tap (over 0.2 s) counts twice; −1 corrects it.
4. **The result says "counted: n"** also when the judge tapped Gave up.
5. **Big spender** counts the highest bid that won the bidding, delivered or not. **So close** includes Gave up at one short.
6. **Next round is not refused with 1 phone**, as in Liar Liar; the controller can wait or end the game.
7. **Minus numbers use the long minus sign** (−80), as in the main game.

## Tests run (local, PHP 8.0.30, MariaDB 10.4)

- `php tests/party.test.php`: OK, 162 checks.
- `php tests/party-secrets.test.php http://localhost:8024 http://localhost:8025`: `OK: 72160 checks, 296 full dumps, real answer at positions 0 1 2 1 0 2 7 4 1 7 5 2 2 2 0`
- `node tests/awards.test.js`: all tests passed. `php -l` and `node --check` on every file touched.
- The prompts were imported twice: 60 rows, 10 themes; every English and Arabic text and theme is identical to the review file.
- Headless Chrome with three separate browsers against the real server (a scratch script, not in the repo): a controller at 1366 x 768 and phones at 375 px and 320 px, one in Arabic. Checked: bids by tap and by keyboard, a held key, focus and texts untouched by polls, the 0.5 s pause, "someone was faster", no button above 30, both kinds of judge, double tap, refresh of the judge's phone, and of the controller's page while bidding and while counting, Gave up, the minus on the left in Arabic, no sideways scroll in bidding, delivery, result and standings, and no script errors. In the same room, with a total of −80 carried on: a round of Liar Liar (the popup to write and to pick) and one of Who's the Faker? (hold button, vote in the popup, result).
- The same with 600 ms added to every `party_submit` (300 ms each way): 7 taps at 3 per second show at once and end at 7 on the server, with real touches on a phone, and with the mouse on a controller's page that only runs the game. On a phone also −1, a double tap of 120 ms, Enter and Space held down, and taps past the bid. On the controller's page also a lost request and a lost reply, taps just after 0, a refusal with a count on its way, and polls while a count is on its way. Gave up right after a +1 (phone) or a −1 (controller's page) keeps that count.

The HTTP test covers the story's list: two bids at once, an equal bid, a bid in the last 6 seconds and after 0, a bid of 30, no bids, a loss below 0, a judge released with and without someone else to count, and a repeated `party_advance`. It also covers who may count, an early `party_advance`, an old step, a late joiner, a taken-over name, a room without `words`, and no prompts left.

## Not tested

- Real phones, Safari, and a screen reader (VoiceOver, TalkBack).
- The live server.

## Known limits

- The "Gave up" question stops that page until it is answered, as the other confirm boxes do. When the judge is the controller, a time-up in between is only handled after the answer.
- A +1 tapped in the last moments may still wait for the one before it. If it reaches the server more than 2 s after 0, it is refused.
- An empty `party_prompts` for this game (SQL not imported) gives the "you have played every prompt" message.

## New Arabic texts (AI-drafted, for the owner's review)

| Key | Arabic | English |
|---|---|---|
| `party.auctionDesc` | قول تقدر تقول كام واحدة، وبعدها اثبت كلامك. من 2 إلى 8 لاعبين من موبايلاتهم | Say how many you can name, then prove it. 2 to 8 players on their phones |
| `party.auction` | بوق كبير | The Big Bid |
| `party.auctionHow` | زايد على عدد الحاجات اللي تقدر تقولها في 45 ثانية. صاحب أعلى رقم لازم يقولها بصوت عالي. من 2 إلى 8 لاعبين، 6 جولات. لو قالها كلها: 10 نقط مكسب عن كل واحدة. لو لأ: 10 نقط خسارة عن كل واحدة. | Bid on how many things you can name in 45 seconds. The top bidder has to name them out loud. 2 to 8 players, 6 rounds. Delivered: +10 for each one bid. Not delivered: −10 for each. |
| `party.fewNames.auction` | اكتب اسم هنا أو ضيف لاعب تاني | Enter a name here, or add a second player |
| `party.need.auction` | لازم لاعبين اتنين على الأقل ينضموا قبل ما تبدأ. انضم لحد دلوقتي: {n}. | At least 2 players must join before you can start. Joined: {n}. |
| `party.refused.prompts` | لعبتوا كل المواضيع. اعمل غرفة جديدة عشان تبدأوا من الأول. | You have played every prompt. Create a new room to start over. |
| `party.refused.outbid` | حد سبقك. زوّد الرقم. | Someone was faster. Bid higher. |
| `party.refused.leading` | أعلى رقم معاك أصلًا. | You already have the top bid. |
| `party.refused.judge` | حد تاني بيعدّ دلوقتي. | Someone else is counting now. |
| `party.title.bid` | تقدر تقول كام واحدة في 45 ثانية؟ | How many can you name in 45 seconds? |
| `party.title.deliver` | المطلوب من {name}: {n} | {name} has to name {n} |
| `party.title.deliverYou` | دورك! المطلوب منك {n} بصوت عالي | Your turn! Name {n} out loud |
| `party.noBids` | لسه محدش زايد | No bids yet |
| `party.topBid` | أعلى رقم: {n}، من {name} | Top bid: {n}, by {name} |
| `party.youLead` | أعلى رقم معاك: {n} | You have the top bid: {n} |
| `party.yourBid` | زايد بكام؟ | Your bid |
| `party.counting` | اللي بيعدّ: {name} | {name} is counting |
| `party.countingHost` | المتحكم باللعبة هو اللي بيعدّ | The game controller is counting |
| `party.countingYou` | العدّ عليك. دوس {plus} مع كل إجابة صح. | You are counting. Tap {plus} for each right answer. |
| `party.countOf` | {n} من {total} | {n} of {total} |
| `party.plusLabel` | {plus}: إجابة صح كمان | {plus}: one more right answer |
| `party.minusLabel` | {minus}: شيل واحدة | {minus}: take one back |
| `party.gaveUp` | استسلام | Gave up |
| `party.gaveUpConfirm` | {name}: استسلام؟ الجولة هتخلص ونقط الرقم ده هتتخصم. | Did {name} give up? The round ends and they lose the points of this bid. |
| `party.outcome.delivered` | قدّها وقدود | Delivered |
| `party.outcome.failed` | طلع بوق | Not delivered |
| `party.outcome.nojudge` | مفيش حد فاضل يعدّ. مفيش نقط الجولة دي. | Nobody was left to count. No points this round. |
| `party.nobodyBid` | محدش زايد. مفيش نقط الجولة دي. | Nobody bid. No points this round. |
| `party.bidResult` | الرقم: {bid}، واتحسب: {count} | Bid: {bid}, counted: {count} |
| `party.award.kept` | كلمة شرف | Keeps their word |
| `party.award.kept.fact` | أرقام اتنفذت: {n} | bids delivered: {n} |
| `party.award.talk` | بوق على الفاضي | All talk |
| `party.award.talk.fact` | أرقام متنفذتش: {n} | bids not delivered: {n} |
| `party.award.close` | على تكة | So close |
| `party.award.close.fact` | مرات الخسارة بفرق واحدة بس: {n} | times they missed by just one: {n} |
| `party.award.spender` | مزايدة على التقيل | Big spender |
| `party.award.spender.fact` | أعلى رقم كسب المزايدة: {n} | highest bid won: {n} |
| `party.award.raiser` | تسخين السوق | Just raising the price |
| `party.award.raiser.fact` | مزايدات في جولات كسبها حد تاني: {n} | bids in rounds someone else won: {n} |
| `party.award.snacks.fact.auction` | ولا مزايدة واحدة | not one bid |
| `party.award.sport.fact.auction` | جولات كسب فيها المزايدة: {won}، واتنفذ منها: {kept} | rounds won in the bidding: {won}, delivered: {kept} |

## How to run

`mysql -u root --default-character-set=utf8mb4 brainrush < sql/add-party-auction-prompts.sql`, then `php -S localhost:8014` in the worktree. Open `http://localhost:8014/party.html?game=auction`. The tests: `php tests/party.test.php` and, with two servers on this folder, `php tests/party-secrets.test.php http://localhost:8024 http://localhost:8025` (about 5 minutes).
