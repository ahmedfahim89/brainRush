# US-73 Who's the Faker?: developer notes

Story: US-73 (Epic E22 Party games), decision D-90 p to y, Party Sprint 2. Arabic: واحد بيشتغلنا; `imposter` in the code. Branch `party-imposter` (worktree `BrainRush-party`), built 2026-12-23. SQL before the code: `sql/migrate-add-party.sql` again, then `sql/add-party-faker-words.sql`.

## Files

| File | Change |
|---|---|
| `sql/migrate-add-party.sql`, `sql/schema.sql`, `sql/schema-hosted.sql` | The table `party_prompts`, unique on game and text. |
| `api/party.php` | The game's rules (pure functions), its steps, vote and guess; the view, submit, advance and start know both games. The "one title each" part of `bluff_awards()` is now `party_titles()`, used by both. |
| `api/rooms.php` | Only the 503 text: it now fits a missing table of one game too. |
| `js/party-view.*.js` | Shared by both pages: step title, question or theme, choice buttons, hold button, the round's result, award facts. |
| `js/party.*.js`, `party.html` | Game choice, minimum per game, `?game=imposter`, the hold button on the page, vote and guess in the popup. |
| `js/party-play.*.js`, `party-play.html` | The same steps on the phone. |
| `css/party.*.css`, `css/style.*.css` | The hold button; the two game cards side by side where they fit. |
| `index.html`, `js/i18n.*.js` | The second card; texts in English and Arabic. |
| `tests/party.test.php`, `tests/party-secrets.test.php` | See below. |
| `docs/spec.md`, `docs/deploy-hostinger.md`, `how-to-play.html`, `privacy.html`, `llms.txt` | The new game, table, votes and deploy steps. |

The js and css files keep their present hashed names; the pre-commit hook renames them and updates the pages.

## How it works

- **Round.** `$party['question']` holds the round: theme (`text`), word, 4 choices, faker, votes, caught, guess. The word and its 4 choices are drawn together at the start of the round, so `party_prompts` is read in one place. Ending the game empties it, as for Liar Liar.
- **Steps.** talk, vote, guess (only when the faker is caught and still on their phone), result. Talk takes no entry and is `ready` only by the clock; at guess only the faker is waited for.
- **Secrets.** `secret` (word or role) goes only to `$seat`, the phone that started the round under that name. `candidates` comes from the phones of the round's start, so a released faker stays in the list. The votes are a list with null for nobody.
- **Used words** are in `words`, apart from `used` (question ids). It is always read with a default and is not created with the room, so older rooms work.
- **Hold button.** Static in the page, never rebuilt. The word is put in the page only while it is held.

## Choices to check

1. **Next round** with fewer than 3 phones is refused only in this game. Liar Liar goes on as before.
2. **Good sport** and **Here for the snacks** keep their titles and have their own facts in this game.
3. **"Language of the questions"** is now "Language of the game", because this game has no questions.
4. **Start is named after the chosen game**; it says "Play … again" only for the game just played.
5. **The controller's page during the vote** shows who is in, not whom the controller voted for.
6. **Talk ends 2 to 3 s after the clock shows 0**, as every step does.

## Tests run (local, PHP 8.0.30, MariaDB 10.4)

- `php tests/party.test.php`: OK, 135 checks.
- `php tests/party-secrets.test.php http://localhost:8024 http://localhost:8025`: OK, 69484 checks, 261 full dumps, about 4 minutes. Full Faker games with 3 phones and with 8 (the controller playing), every host, lobby, `state`, `answers` and phone reply checked at every step. At the talk and vote steps the test also moves the faker's role to each other player of its own room and compares all replies: nobody but the two swapped may see a difference, so a hint in any field, order or shape fails.
- The Faker part of that test against 8 broken copies of the API (word to a phone that took over a name, vote list from the active phones, anyone may guess, 4 words to everyone, `ready` tied to the faker at the vote, the faker marked as not playing, self-votes, step ignored): it failed on each, as it should.
- Before the migration: starting this game answered 503 and Liar Liar started in the same room. The migration and the words were imported twice: 64 words, 8 themes of 8, nothing empty.
- `node tests/awards.test.js`: all tests passed. `php -l` and `node --check` on every file touched.
- Both real page scripts in Node with a minimal stand-in for the page, against the real server (a scratch script, not in the repo): a round of each game in one room, in English and Arabic, with the hold button's pointer, key, blur, page-hidden, step-end and screen reader cases. This checks the logic, not the look.

## Not tested

- A real browser, phone or screen reader: layout at 375 px and 1366 x 768, right to left, focus, the hold button with a real finger (sliding off, no text selection or menu), and VoiceOver or TalkBack. The press that VoiceOver and TalkBack send before their click is handled in the code, but not checked on a real one.
- The live server.

## Known limits

- With the browser's developer tools a player can read their own word or role without holding the button. Nobody else's.
- A theme with few unplayed words left fills the last chance with played ones, which players may remember.

## New Arabic texts (AI-drafted, for the owner's review)

| Key | Arabic | English |
|---|---|---|
| `party.imposterDesc` | واحد منكم لا يعرف الكلمة. من 3 إلى 8 لاعبين من هواتفهم | One of you doesn't know the word. 3 to 8 players on their phones |
| `party.imposter` | واحد بيشتغلنا | Who's the Faker? |
| `party.imposterHow` | الجميع يعرفون الكلمة السرية إلا واحدًا. اكشفوه! من 3 إلى 8 لاعبين، 5 جولات. التصويت الصحيح: 100 نقطة. إفلات المزيف: 200 نقطة. | Everyone gets the same secret word but one. Find the faker. 3 to 8 players, 5 rounds. A right vote: +100. A faker who gets away: +200. |
| `party.fewNames.imposter` | هذه اللعبة تحتاج إلى 3 أسماء على الأقل | This game needs at least 3 names |
| `party.need.imposter` | يجب أن ينضم 3 لاعبين على الأقل قبل البدء. انضم حتى الآن: {n}. انتظر الباقين. | At least 3 players must join before you can start. Joined: {n}. Wait for the others. |
| `party.needRoom` | في هذه الغرفة اسمان فقط، ولا يمكن إضافة أسماء لاحقًا. أغلقها وأنشئ غرفة جديدة بثلاثة أسماء أو أكثر. | This room has only 2 names, and names can't be added later. Close it and create a new room with 3 or more. |
| `party.refused.few3` | يجب أن يكون في الغرفة 3 لاعبين على الأقل. انتظر انضمامهم أو أنهِ اللعبة. | At least 3 players must be in the room. Wait for them to join, or end the game. |
| `party.refused.words` | لعبتم كل الكلمات. أنشئ غرفة جديدة لتبدأوا من جديد. | You have played every word. Create a new room to start over. |
| `party.theme` | الموضوع: {theme} | The theme: {theme} |
| `party.title.talk` | اسألوا بعضكم | Question each other |
| `party.talkHow` | لا تُرِ شاشتك لأحد. اسألوا بعضكم عن الكلمة بصوت عالٍ دون أن تقولوها. المزيف لا يعرفها ويتظاهر بأنه يعرفها. | Keep your screen to yourself. Ask each other about the word out loud, without saying it. The faker doesn't know it and plays along. |
| `party.hold` | اضغط باستمرار لترى كلمتك | Hold to see your word |
| `party.youAreFaker` | أنت المزيف! | You're the faker! |
| `party.toVote` | إلى التصويت | Go to the vote |
| `party.title.vote` | من المزيف؟ | Who is the faker? |
| `party.sent.vote` | صوّتَّ لـ {text}. انتظر الباقين. | You voted for {text}. Wait for the others. |
| `party.title.guess` | المزيف هو {name}! فرصة أخيرة لتخمين الكلمة | {name} is the faker! One last chance to guess the word |
| `party.title.guessYou` | كشفوك! ما الكلمة؟ | They caught you! Which word was it? |
| `party.sent.guess` | اخترت: {text}. | You picked: {text}. |
| `party.plays` | يلعب | Playing |
| `party.theFaker` | المزيف | The faker |
| `party.theWord` | الكلمة السرية | The secret word |
| `party.escaped` | أفلت | Got away with it |
| `party.caughtRight` | انكشف، لكنه عرف الكلمة: {word} | Caught, but knew the word: {word} |
| `party.caughtWrong` | انكشف. خمّن: {word} | Caught. Guessed: {word} |
| `party.caughtNoGuess` | انكشف دون تخمين | Caught, with no guess |
| `party.votedBy` | صوّت له {names} | Votes from {names} |
| `party.noVotes` | لم يصوّت أحد | Nobody voted |
| `party.award.escape` | أستاذ الهروب | Escape artist |
| `party.award.escape.fact` | مرات الإفلات في دور المزيف: {n} | times they got away as the faker: {n} |
| `party.award.thief` | لص الكلمات | Word thief |
| `party.award.thief.fact` | مرات معرفة الكلمة بعد الانكشاف: {n} | times caught but knew the word: {n} |
| `party.award.detective` | المحقق | Detective |
| `party.award.detective.fact` | أصوات صحيحة: {n} | correct votes: {n} |
| `party.award.suspect` | المشتبه به الدائم | Usual suspect |
| `party.award.suspect.fact` | أصوات ضده وهو بريء: {n} | votes against them while innocent: {n} |
| `party.award.astray` | ضحية التمويه | Led astray |
| `party.award.astray.fact` | أصوات خاطئة: {n} | wrong votes: {n} |
| `party.award.snacks.fact.imposter` | ولا صوت ولا تخمين | not one vote and not one guess |
| `party.award.sport.fact.imposter` | أصوات صحيحة: {found}، ومرات الإفلات: {escaped} | correct votes: {found}, times they got away: {escaped} |
| `party.qLang` (changed) | لغة اللعبة | Language of the game |
| `party.setupHint` (changed: the number follows the game) | اكتب من {min} إلى 8 أسماء. … | Enter {min} to 8 names. … |
| `party.start`, `party.again` (changed: the name follows the game) | ابدأ «{game}» / العب «{game}» مرة أخرى | Start {game} / Play {game} again |

## How to run

`mysql -u root brainrush < sql/migrate-add-party.sql`, the same for `sql/add-party-faker-words.sql`, then `php -S localhost:8014` in the worktree. Open `http://localhost:8014/party.html?game=imposter`. The tests: `php tests/party.test.php` and, with two servers on this folder, `php tests/party-secrets.test.php http://localhost:8024 http://localhost:8025` (about 5 minutes).
