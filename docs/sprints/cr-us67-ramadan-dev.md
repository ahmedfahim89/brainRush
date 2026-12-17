# CR US-67: Ramadan theme with iftar countdown: developer brief (ON HOLD)

**Status: on hold (owner, 2026-12-17). Do not build until the owner says "implement" (FU-142).**
Branch `ramadan-theme`, worktree `../BrainRush-ramadan` (from origin/main 544f660). Owner decisions are D-85; the story and acceptance criteria are US-67 in `docs/product-backlog.md`.
Build it like US-55 (Christmas), file for file: read `docs/sprints/cr-us55-christmas-dev.md`, `css/christmas.*.css` and `js/christmas.*.js` first and copy their structure. Every hook gets a `RAMADAN (US-67, D-85)` comment.

Before the build: FU-143 (hosted outbound HTTPS check, script `docs/sprints/cr-us67-outbound-check.php.txt`).

## 1. `css/ramadan.css` (new)
Everything scoped under `.theme-ramadan`. No motion.

```css
.theme-ramadan {
  --bg: #101714;
  --panel: #18241f;
  --panel-2: #1d2b25;
  --border: /* pick a green-grey with at least 3:1 on --panel-2 and --panel (WCAG 1.4.11); measure and note it */;
  --text: #f1efe6;
  --muted: #b5c2b9;
  --gold: #f5c518;          /* kept: point values, primary buttons */
  --gold-dark: #c99d00;
  --danger: #ff8a8a;
  --danger-bg: rgba(255, 138, 138, 0.12);
  --focus: 0 0 0 3px rgba(245, 197, 24, 0.5);
  --rmd-red: #b3261e;       /* fabric band, greeting strip, category edge */
  --rmd-teal: #1f7a6a;      /* fabric band triangles */
  --rmd-gold: #e8b33a;      /* fabric band dots, strip border, crescent */
  --rmd-header: #121c18;
  --rmd-field: #0e1512;     /* replaces the #0e1433 of fields and tracks */
}
```

- **Hard-coded colours of style.css:** re-target the same rules that `christmas.css` overrides (link and button hovers, `.btn-streak` / `.btn-daily` / `.btn-leaderboard` hovers, which are now `.mode-card` (see FU-138), inputs, selects, textareas, `.timer-track`, `.played-track`, the overlays, `.new-banner`). Grep `style.*.css` for `#0e1433`, `#ffe27a` and `#ffd84a` again at build time, because the file has changed since US-55.
- **Header:** `background: var(--rmd-header)`. Add `::after` (position absolute, `top: 100%`, height 14px, `pointer-events: none`) for the khayamiya band: a red base, teal triangles every 40px (`linear-gradient` pairs or a `data:` SVG tile), gold dots between them. One `data:` SVG tile repeated on x is the simplest.
- **Crescent:** `.page-header h1::before` with a `data:` SVG of a gold crescent, in the Santa hat's position. Use an RTL rule like `christmas.css` does. Check it at 375px.
- **Greeting strip** `.rmd-greeting`: flex, centred, wrapping, `background: var(--rmd-red)`, `border: 2px solid var(--rmd-gold)`, `border-radius: var(--radius)`, white text, 800 weight like Christmas. No glow or box-shadow. `[hidden] { display: none }`. `.rmd-countdown` uses `font-variant-numeric: tabular-nums` and sits on its own line on phones.
- **Board:** `.board-cat { border-bottom-color: var(--rmd-red) }`.
- **Phones** (`max-width: 600px`): `.game-main` gets padding-top so the band has room, the crescent `top` is moved as BUG-55-02 needed, and the strip gets a smaller padding and font.
- Contrast to measure and write in the dev notes: `--text`, `--muted` and gold on `--bg`, `--panel` and `--panel-2`; white on `--rmd-red` (about 6.4:1); `--border` against both panels.

## 2. `js/ramadan.js` (new)
Copy `js/christmas.*.js` and change:
- `STORE_KEY 'brainrush.ramadan'`, `THEME_CLASS 'theme-ramadan'`, `THEME_COLOR '#101714'`, no snow (delete `makeSnow` and `FLAKE_*`).
- `DEFAULT_GREETING = { en: 'Ramadan Kareem from Mokh Rush', ar: 'رمضان كريم من مخ رش' }`.
- Emojis (D-85 b): crescent `\u{1F319}` and lantern `\u{1FA94}` (the lantern is Emoji 13: check it shows on Android and Windows, and if not use the crescent alone), `aria-hidden`.
- The strip id is `rmd-greeting`. The settings keys are `ramadan_theme` / `ramadan_banner_text`.
- **Christmas clash (D-85 e):** while on, `body.classList.remove('theme-christmas')` and hide `#xmas-greeting` if it exists. Both scripts run their settings call; `ramadan.js` must run after `christmas.js` in `<body>`, and must re-apply this after the settings promise. Shortcut: one line in each place. If Christmas is removed first (FU-78), delete these lines.
- **Countdown** (D-85 c), only when the theme is on and `settings.ramadan_city` is not empty:
  1. `fetch('api/iftar.php', { cache: 'no-store' })` once per page load; on a non-200 or a bad body, render no countdown.
  2. The body is `{ date: 'YYYY-MM-DD', maghrib: 'HH:MM', timezone: 'Africa/Cairo' }`. Check the patterns, and that `new Intl.DateTimeFormat('en', { timeZone })` doesn't throw.
  3. Each minute (`setInterval` 60 s, cleared on turnOff), compute the city's current wall time with `Intl.DateTimeFormat('en-GB', { timeZone, year, month, day, hour, minute, hourCycle: 'h23' }).formatToParts(new Date())`, and from it the minutes until `maghrib`.
     - If the city's date is not `date` (a new day, or a stale cache), re-fetch once.
     - If the minutes left are above 0, show `Iftar in {h}h {m}m` / `الإفطار بعد {h}س {m}د` (under 1h: `{m}m` / `{m}د`). Use the digit system the page already uses for Arabic (check `i18n.js`; do not mix digits).
     - From Maghrib to midnight, show `Iftar time` / `حان وقت الإفطار`.
  4. Render into `<span class="rmd-countdown" aria-live="off">` inside the strip with `textContent`. Re-render on the language change (the `BrainRushI18n.onChange` hook already exists).
  5. Add a self-check: a small pure function `minutesUntil(nowHHMM, maghribHHMM)` with 3 `console.assert` lines guarded by `?debug` (or a note in the test report), covering before, equal and after.

## 3. `api/iftar.php` (new, public GET)
- `require_once __DIR__ . '/db.php'`; use the helpers `db.php` already offers for JSON and errors (see how `settings.php` sends 400s).
- Read `ramadan_theme`, `ramadan_city`, `ramadan_country` and `ramadan_iftar_cache` from `settings`. If the theme is off or the city is empty → 404 `{"error":"Not set"}`.
- **Cache:** `ramadan_iftar_cache` = `date|maghrib|timezone|city|country`. If its city and country match and its date equals today in its timezone, return it with no outbound call.
- Otherwise call the **dated** path `https://api.aladhan.com/v1/timingsByCity/<DD-MM-YYYY>?city=<urlencoded>&country=<urlencoded>&method=5`. The undated path answers 302 (checked 2026-12-17). For the date, use today in the cached timezone if there is one, else in `Africa/Cairo`; the client re-fetches if the city's date differs. Call it with cURL: `CURLOPT_TIMEOUT 5`, `CURLOPT_CONNECTTIMEOUT 3`, `CURLOPT_RETURNTRANSFER`, SSL verify on, no redirects to other hosts. Send no player data.
- **Validate** the answer: `code === 200`; `data.timings.Maghrib` matches `^\d{2}:\d{2}`. Strip any ` (EET)` suffix. `data.meta.timezone` must be in `DateTimeZone::listIdentifiers()`. `data.date.gregorian.date` is `DD-MM-YYYY`; convert it to `YYYY-MM-DD`. Anything else → 503 `{"error":"Unavailable"}`, with no cache write and no upstream text in the response. Use `error_log()` only.
- Save the cache row (`INSERT ... ON DUPLICATE KEY UPDATE`, as `settings.php` saves rows), then return `{date, maghrib, timezone}` with `Cache-Control: no-store`.
- Only GET; other methods → 405 with `Allow: GET` (as `question-stats.php` does).
- Stampede: a burst of first visitors right after midnight could each call Aladhan once. That's acceptable at this traffic (shortcut: no lock; add `GET_LOCK` if the logs show repeats).

## 4. `api/settings.php`
- Header comment: `RAMADAN (US-67, D-85): also ramadan_theme (0/1, missing row = 0), ramadan_banner_text (max 150, may be empty), ramadan_city / ramadan_country (max 60, letters, spaces, hyphens, may be empty).`
- `SETTING_RULES`: `'ramadan_theme' => [0, 1]`.
- `TEXT_SETTING_RULES`: `'ramadan_banner_text' => 150`, `'ramadan_city' => 60`, `'ramadan_country' => 60`; add all three to `EMPTY_TEXT_ALLOWED`. City and country are also checked against `/^[\p{L} \-]*$/u` → 400 `ramadan_city must be letters, spaces or hyphens`.
- `load_settings()`: defaults `ramadan_theme` 0 and `''` for the three texts.
- On a PUT that changes `ramadan_city` or `ramadan_country`: `DELETE FROM settings WHERE name = 'ramadan_iftar_cache'`.
- The cache row is never returned by GET (`load_settings` only lists known keys, so nothing extra is needed; check it).

## 5. `admin.html` + `js/admin.*.js`
- In Feature toggles, under the `<!-- /CHRISTMAS -->` block, add a `<!-- RAMADAN (US-67, D-85) -->` ... `<!-- /RAMADAN -->` block: a checkbox "Ramadan theme on the game page", "Ramadan greeting" (maxlength 150, hint like Christmas's, with "Ramadan Kareem from Mokh Rush"), and "Iftar city" / "Iftar country" (maxlength 60, placeholders `Cairo` / `Egypt`, hint "The countdown uses today's Maghrib time for this city. Leave empty for no countdown"). Both `copy-old` / `copy-new` hint spans, as the Christmas block has.
- `js/admin.*.js`: the 4 `dom` entries, the fill lines, the length checks, the 4 PUT keys, the fill-back after save, as for `settingChristmas*`.

## 6. `index.html`
- `<link rel="stylesheet" href="css/ramadan.css">` after the Christmas link.
- `<script src="js/ramadan.js"></script>` right after the Christmas script at the top of `<body>`.
- `<p id="rmd-greeting" class="rmd-greeting" hidden></p>` after `#xmas-greeting`.
- If Christmas is removed first (FU-78), keep these in the same places.

## Not changed
`js/game.*.js`, `css/style.*.css`, `js/i18n.*.js`, the other pages, `sw.js`, the schema. `.htaccess`: check that `api/iftar.php` is not blocked.

## Commit note
`git add css/ramadan.css js/ramadan.js` BEFORE committing (the hash hook only renames tracked files), plus `api/iftar.php`. Then check that `index.html` points at `css/ramadan.<hash>.css` / `js/ramadan.<hash>.js` and `admin.html` at the new admin js. Leave out `package*.json`, `.claude/launch.json`, `googlebbe9a71d60b82d1a.html` and `docs/sprints/cr-us67-outbound-check.php.txt`, unless the owner wants that file kept.

## Test plan (for the game-tester)
1. Theme off: the page is as before; no `api/iftar.php` request in Network.
2. Theme on, greeting empty, no city: the Khayamiya look, the built-in greeting in EN and AR, no countdown, console clean.
3. City Cairo / Egypt: the countdown shows. A second page load (and a second browser) makes no new outbound call (check that the cache row didn't change and that `error_log` is quiet).
4. City `Xyzzy` / `Nowhere`: `api/iftar.php` → 503, the strip shows the greeting only.
5. Change the city in Admin: the cache row is deleted; the next load fetches the new city.
6. Fake the time (DevTools > Sensors > location doesn't help; instead override `Date` in the console, or use `?debug` asserts): before Maghrib, after Maghrib ("Iftar time"), after midnight (re-fetch).
7. A player in another timezone (Chrome DevTools > Sensors > Timezone `America/New_York`): the countdown still matches Cairo.
8. Christmas and Ramadan both on: only Ramadan shows.
9. 1366x768, 1920x1080 and 375x812, in EN and AR: setup, board, question, Streak, Speed, Tournament and Crossword are readable. The crescent is whole at 375.
10. PUT settings without a login → 401. Bad values → 400 (theme 2, a 151-character greeting, city `Cairo<script>`).
11. Contrast ratios measured, and the gates (`validate_contrast`, `lint_hardcodes`, `check_no_emoji`, the last with the expected flags only in the Ramadan files).

## Removal checklist (after Eid, FU-144)
1. Delete `css/ramadan.<hash>.css`, `js/ramadan.<hash>.js` and `api/iftar.php`.
2. `index.html`: remove the 3 `RAMADAN` hooks (link, script, `#rmd-greeting`).
3. `admin.html`: remove `<!-- RAMADAN ... -->` to `<!-- /RAMADAN -->`.
4. `js/admin.*.js`: remove every line marked `RAMADAN`.
5. `api/settings.php`: remove every line marked `RAMADAN`. If Christmas is already removed, put the `TEXT_SETTING_RULES` loop back to plain `require_text` (see the US-55 checklist step 5) and delete `EMPTY_TEXT_ALLOWED`.
6. Database (local and live): `DELETE FROM settings WHERE name IN ('ramadan_theme','ramadan_banner_text','ramadan_city','ramadan_country','ramadan_iftar_cache');`
7. Check: `grep -rni "ramadan\|rmd-\|iftar" --exclude-dir=node_modules --exclude-dir=docs --exclude-dir=marketing .` finds nothing.
8. Docs and deploy as in the US-55 checklist steps 8 and 9 (also delete `api/iftar.php` from the server).
