# CR US-67: Ramadan theme with iftar countdown: developer brief (in progress)

**Status: implementation started 2026-12-17 (the owner said "implement", FU-142); built, awaiting test. See "Implementation notes (2026-12-17)" at the end.**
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
- **Validate** the answer: `code === 200`; `data.timings.Maghrib` matches `^\d{2}:\d{2}`. Strip any ` (EET)` suffix. `data.meta.timezone` must be in `DateTimeZone::listIdentifiers()`. `data.date.gregorian.date` is `DD-MM-YYYY`; convert it to `YYYY-MM-DD`. Anything else → 503 `{"error":"Unavailable"}`, with no cache write and no upstream text in the response. Every call is logged in the `iftar_api_log` table (owner change 2026-12-18; see below).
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
3. City Cairo / Egypt: the countdown shows. A second page load (and a second browser) makes no new outbound call (check that the cache row didn't change and that `iftar_api_log` got no new row).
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
2. `index.html`: remove the 3 `RAMADAN` hooks (link, script, `#rmd-greeting`). `js/christmas.*.js` (if still there): delete the 2 `RAMADAN` lines (comment and early return).
3. `admin.html`: remove `<!-- RAMADAN ... -->` to `<!-- /RAMADAN -->`.
4. `js/admin.*.js`: remove every line marked `RAMADAN`.
5. `api/settings.php`: remove every line marked `RAMADAN`. If Christmas is already removed, put the `TEXT_SETTING_RULES` loop back to plain `require_text` (see the US-55 checklist step 5) and delete `EMPTY_TEXT_ALLOWED`.
6. Database (local and live): `DELETE FROM settings WHERE name IN ('ramadan_theme','ramadan_banner_text','ramadan_city','ramadan_country') OR name LIKE 'ramadan_iftar_cache%';` (the `LIKE` also removes the per-timezone cache rows of D-88) and `DROP TABLE IF EXISTS iftar_api_log;`, and delete `sql/migrate-add-iftar-api-log.sql`.
7. Check: `grep -rni "ramadan\|rmd-\|iftar" --exclude-dir=node_modules --exclude-dir=docs --exclude-dir=marketing .` finds nothing.
8. Docs and deploy as in the US-55 checklist steps 8 and 9 (also delete `api/iftar.php` from the server).

## Implementation notes (2026-12-17)

Built by the game-developer in the worktree `../BrainRush-ramadan`, uncommitted. The three new files are staged (`git add`) so the hash hook renames them at the commit; `index.html` links them unhashed until then.

### What was built
- `css/ramadan.css` (new): the palette, the hard-coded colours of `style.css`, the header with the Khayamiya band (one 40x14 `data:` SVG tile: red base, teal triangle, gold dot, gold bottom line), the gold crescent on the logo (LTR and RTL), the greeting strip with `.rmd-countdown`, the red category edge, green open cells and the phone rules. No motion.
- `js/ramadan.js` (new): copied from `js/christmas.*.js` (no snow), the Christmas clash lines, the countdown (`api/iftar.php` once per load, a re-fetch once per new city date, a 60 s interval cleared in `turnOff`, re-rendered on the language change) and the `minutesUntil` self-check (3 `console.assert` lines, only with `?debug`).
- `api/iftar.php` (new): the public GET proxy to Aladhan, as in section 3. cURL with the timeouts of the brief, SSL verify on, `CURLOPT_FOLLOWLOCATION` off. Upstream keys are read with `??` so a bad body gives 503, never 500.
- `api/settings.php`: the 4 keys, the place-name check, the defaults. On a PUT the cache row is deleted only when the city or country really changes, because Admin's toggles form sends every field on each save.
- `admin.html`, `js/admin.*.js`: the `RAMADAN` block in Feature toggles, the 4 `dom` entries, a small `fillRamadan()` used on load and after the save, the length checks and the 4 PUT keys.
- `index.html`: the 3 hooks.
- Hard-coded colours covered (grep of `style.*.css` 2026-12-17): `a:hover` and `.btn-primary:hover` (`#ffe27a`, `#ffd84a` -> `--rmd-gold`), fields, `.timer-track`, `.played-track` (`#0e1433` -> `--rmd-field`), the overlays (`rgba(5, 8, 22, 0.88)`), `.new-banner`, `.btn-leaderboard:hover` (`#584f32` -> `#5a541d`, 30% gold over `--panel`), `.streak-choice:hover` (`#24306a` -> `#26382f`), open board cells (`#1f2a6b`/`#161f57` -> `#22352c`/`#1a2a23`). `.btn-streak` / `.btn-daily` are no longer used on the page (mode cards, FU-138); the mode cards use `rgba()` gold tints and the theme variables, and the Sudden Death wheel and AI Roulette use `var(--panel)`, `var(--panel-2)` and `var(--gold)`, so they follow the theme with no rule. The `#0e1433` of `.image-preview` is Admin only.

### Deviations from the brief
- **Christmas clash:** one extra line in `js/christmas.*.js` (`if (settings.ramadan_theme === 1) { save(false); return; }`, marked `RAMADAN`). The two scripts' settings calls finish in either order, so removing the class from `ramadan.js` alone could be undone by a later Christmas `turnOn` (and its snow and tree would show unstyled); a Christmas `turnOff` would reset `<meta name="theme-color">` to navy, hence the early return. `save(false)` stops the Christmas first paint on later loads. `ramadan.js` still removes `theme-christmas` (in `setThemeClass`, so also before the first paint) and hides `#xmas-greeting`. `ramadan.js` only restores `<meta name="theme-color">` if it had set it, so switching Christmas off is not undone. Added to the removal checklist.
- **Lantern emoji dropped:** U+1FA94 is "DIYA LAMP" (an oil lamp), not a lantern, so the crescent alone is used (the brief's fallback). It is written as `\u{1F319}`, so `check_no_emoji` passes on the Ramadan files (the brief expected flags there).
- **No title emoji:** the header already has the gold crescent drawing, so the strip has the only emoji (Christmas also put a tree by the title).
- **Digits:** `js/i18n.js` keeps Western digits in Arabic, so the countdown reads `الإفطار بعد 2س 14د`, not `٢س ١٤د` as in the US-67 example.
- **`.speed-overlay` kept opaque:** the overlay rule is `.double-overlay:not(.speed-overlay)`, because the Speed Round and the Sudden Death wheel use `.double-overlay speed-overlay` and must stay opaque (`var(--bg)`).
- **Header border:** unchanged (`--border`); the band has its own 2px gold bottom line.

### Contrast (WCAG 2.x, measured with the relative-luminance formula)
| Foreground | on `--bg` #101714 | on `--panel` #18241f | on `--panel-2` #1d2b25 |
|---|---|---|---|
| `--text` #f1efe6 | 15.79 | 13.91 | 12.80 |
| `--muted` #b5c2b9 | 9.86 | 8.68 | 7.99 |
| `--gold` #f5c518 | 11.16 | 9.83 | 9.04 |
| `--danger` #ff8a8a | 8.01 | 7.06 | 6.50 |
| `--heart-on` #ff4d5e | 5.61 | 4.94 | 4.55 |
| `--heart-off` #6c7599 (UI part) | 4.02 | 3.54 | 3.26 |
| `--border` #56826b (UI part, 1.4.11) | - | 3.66 | 3.37 |

Other pairs: link hover `--rmd-gold` #e8b33a on `--bg` 9.47, on `--panel` 8.35, on the header #121c18 9.08; white on `--rmd-red` #b3261e 6.54 (greeting strip); gold on the header #121c18 10.69, text on the header 15.13; text on `--rmd-field` #0e1512 16.07, muted 10.03; #1a1a1a on the `--rmd-gold` #e8b33a hover 9.07; gold on the leaderboard hover #5a541d 4.74; text on the choice hover #26382f 10.79; gold on the open cells #22352c / #1a2a23 7.98 / 9.21; `--bg` on gold (wheel landed slice) 11.16.

### Checks done
- `php -l` clean: `api/iftar.php`, `api/settings.php`. `node --check` clean: `js/ramadan.js`, `js/admin.*.js`, `js/christmas.*.js`.
- `api/iftar.php` on `php -S` (port 8099) with the local DB: theme off -> 404 `Not set`; on with no city -> 404; POST -> 405 `Allow: GET`; Cairo / Egypt -> 200 `{"date":"2026-12-17","maghrib":"16:58","timezone":"Africa/Cairo"}` in 0.77 s, cache row written; a second call -> the same answer in 0.016 s from the cache (row unchanged).
- **Unknown cities (AC partly met):** Aladhan either guesses a place and answers 200, or answers 503. `Xyzzy` / `Nowhere` -> 200 (`America/Chicago`, Maghrib 17:24), so `iftar.php` returns 200 and the strip shows a countdown for the guessed place; nothing in the answer marks the guess (the `meta` coordinates are placeholders for every city). `Qwrtzp` / `Nowhere` (and `Xyzzy` / `Egypt`) got Aladhan's 503 "Geocoding is temporarily unavailable" (possibly rate limiting, not a clear "unknown city"), and `iftar.php` -> 503 `{"error":"Unavailable"}`, no cache row, one `error_log` line. So the 503 path was exercised once; step 4 with `Xyzzy` may show a countdown. The admin should check the countdown after setting a city.
- `settings.php` PUT: city `Cairo<script>` -> 400; theme 2 -> 400; 151-character greeting -> 400; a new city deletes the cache row; a PUT with the same city and country keeps it; GET never returns the cache row. The 401 check needs a non-local request (`is_local_request()` lets localhost through).
- Headless Chrome, 1366x768, EN and AR, with Christmas also on in the local DB: only the Ramadan look shows, no `theme-christmas` class; "Iftar time" after Maghrib and "Iftar in 2h 25m" / "الإفطار بعد 2س 26د" with a faked cache row; the crescent sits on the logo in LTR and RTL; `minutesUntil` checked with `node` (58, 0, -12 for before, equal and after; the same 3 cases as the `?debug` asserts). 375 px was checked for the crescent only (headless Chrome does not narrow the layout to 375).
- Gates: `check_no_emoji` OK on the 3 new files. `lint_hardcodes` on `css/ramadan.css`: 10 values (the opaque hover and cell colours, `#1a1a1a`, `#ffffff`, the band's px sizes), as `christmas.css` (52). `validate_contrast` checks the plugin's own tokens only, so the ratios above were computed separately.
- `.htaccess` blocks only `api/config*.php` and `api/db.php`, so `api/iftar.php` is reachable.
- Local DB left as found: no `ramadan_*` rows (`christmas_theme` 1 was already there).

### Known limitations
- The countdown updates every 60 s from the page load, so it can lag by up to a minute (shortcut: interval not aligned to the minute; align it if players notice).
- A 404 or 503 from `api/iftar.php` shows as a red failed request in DevTools Network/Console (a browser message, not a script error); the strip shows the greeting only.
- No lock on the first fetch of the day (brief section 3).

## Owner change: log the Aladhan calls in the database (2026-12-18)
- The owner asked to stop writing to PHP's `error_log` and to log the API calls in the database instead.
- New table `iftar_api_log`, added by `sql/migrate-add-iftar-api-log.sql`. It is seasonal, so it is not in `sql/schema.sql` or `sql/schema-hosted.sql`. Run the migration locally and on live (phpMyAdmin > Import) before deploying the code.
- `api/iftar.php` writes one row for every outbound call, successful or failed: `called_at` (server time), `city`, `country`, `request_date`, `outcome` (`ok`, `http_error`, `bad_answer`, `no_curl`), `http_status`, `maghrib`, `timezone`, the cURL `error` (max 255 characters) and `duration_ms`. A cache hit makes no call, so it writes no row. No player data is stored, and no upstream text reaches the player.
- The insert is best effort: if it fails (for example the table is missing), the countdown still works and the row is lost silently.
- Read it with `SELECT * FROM iftar_api_log ORDER BY id DESC LIMIT 50;`.
- Shortcut: no cleanup job. At about one call a day per city the table stays small. While Aladhan is down, every page load with the theme on makes a call and a row (no cache on failure); the table is dropped after Eid.
- Checked locally: a forced Cairo call wrote an `ok` row (200, 16:58, Africa/Cairo, 514 ms); the next call was a cache hit with no row; `Qwrtzp` / `Nowhere` wrote an `http_error` row (503) and returned 503 `{"error":"Unavailable"}`.

## Owner change: iftar per player timezone (D-88, 2026-12-18)
- The owner (in the UAE) saw Cairo's iftar. Now each player gets the iftar of their own location, worked out from the browser's timezone. No GPS, no permission prompt. This changes D-85 (c).
- `js/ramadan.js`: `fetchIftar()` calls `api/iftar.php?tz=` + the encoded `Intl.DateTimeFormat().resolvedOptions().timeZone`. The countdown is fetched whenever the theme is on (before, only with an Admin city), because a listed player gets one without an Admin city. The rest (`cityNow` with the returned timezone, `minutesUntil`, the re-fetch on a new city day) is unchanged. When the settings call fails, still no countdown.
- `api/iftar.php`: a fixed map `IFTAR_CITIES` (timezone -> city, country). The `tz` value is only a lookup key; only the map's city and country are sent to Aladhan. A missing, unknown or non-string `tz` uses the Admin city and country as before. Theme off -> 404; `tz` not listed and no Admin city -> 404. For a listed timezone the date asked for is today in that timezone, so the first call after midnight there (the owner's 00:11 case) gets the right day. Every outbound call is still logged in `iftar_api_log`; no `error_log`.
- `admin.html`: the hint under "Iftar city" / "Iftar country" now says the countdown uses each player's own country from their device's timezone and this city is for players whose country is not on the list (empty = no countdown for them). `api/settings.php`: comments only.
- **The list** (each checked on 2026-12-18 with one dated `timingsByCity` call, method 5; the returned `meta.timezone` equals the key): Asia/Dubai -> Dubai, United Arab Emirates (17:32); Africa/Cairo -> Cairo, Egypt (16:58); Asia/Riyadh -> Riyadh, Saudi Arabia (17:08); Asia/Kuwait -> Kuwait City, Kuwait (16:53); Asia/Qatar -> Doha, Qatar (16:47); Asia/Bahrain -> Manama, Bahrain (16:49); Asia/Muscat -> Muscat, Oman (17:23); Asia/Amman -> Amman, Jordan (17:35); Asia/Beirut -> Beirut, Lebanon (16:32); Asia/Damascus -> Damascus, Syria (17:29); Asia/Baghdad -> Baghdad, Iraq (16:57); Asia/Aden -> Sanaa, Yemen (17:36); Asia/Gaza -> Gaza, State of Palestine (16:43); Asia/Hebron -> Hebron, State of Palestine (16:39); Africa/Khartoum -> Khartoum, Sudan (17:23); Africa/Tripoli -> Tripoli, Libya (18:03); Africa/Tunis -> Tunis, Tunisia (17:05); Africa/Algiers -> Algiers, Algeria (17:34); Africa/Casablanca -> Casablanca, Morocco (17:25); Europe/Istanbul -> Istanbul, Turkey (17:37); Europe/London -> London, United Kingdom (15:52). None dropped.
- **Palestine:** with the country "Palestine", Aladhan guessed other places (Gaza -> Asia/Riyadh, Hebron -> Asia/Manila), so the list uses "State of Palestine". Cross-check by coordinates (`/v1/timings` with latitude and longitude): Gaza 16:42 Asia/Gaza, Hebron 16:39 Asia/Hebron, Dubai 17:33, Riyadh 17:08, Damascus 17:29, Casablanca 17:25, Istanbul 17:38, all matching the city answers within a minute. Aladhan's `meta` coordinates are placeholders, so the timezone and these cross-checks are the only proof of the right place.
- **Cache key:** `ramadan_iftar_cache` for the Admin city (as before; `api/settings.php` still deletes only this row when the Admin city or country changes) and `ramadan_iftar_cache:<timezone>` for a listed timezone (at most 37 characters, `settings.name` is VARCHAR(50)). Same value format `date|maghrib|timezone|city|country`. `GET api/settings.php` returns only known keys, so no cache row leaks.
- **Removal:** step 6 of the checklist now deletes `name LIKE 'ramadan_iftar_cache%'`.
- **Accuracy limit:** one city per timezone; other cities in it get that city's time (Jeddah gets Riyadh's, about 25 minutes off; Alexandria gets Cairo's). shortcut in the code: add entries if players ask. A player whose device timezone is set wrongly gets the wrong city.
- Shortcut: a player on `Africa/Cairo` and the Admin city Cairo are cached separately, so Cairo can cost two calls a day.
- **Checked locally** (MariaDB + `php -S localhost:8097`, settings theme 1, Admin city Cairo / Egypt, at 00:22 Cairo time = 02:22 Dubai): `tz=Asia/Dubai` -> 200 `{"date":"2026-12-18","maghrib":"17:32","timezone":"Asia/Dubai"}` and one `ok` log row (Dubai, United Arab Emirates, 2026-12-18, 200, 17:32, Asia/Dubai, 503 ms); again -> the same answer from the cache in 0.04 s, no new row. `tz=Africa/Cairo` -> 16:58 Africa/Cairo (one row). `tz=America/Denver` -> the Admin city, 16:58 Africa/Cairo (one row, the Admin cache); `tz=garbage`, no `tz` and `tz[]=x` -> the Admin city from the cache, no row. `tz=Asia/Gaza` -> 16:42 Asia/Gaza (one row). With the Admin city empty: `tz=America/Denver` -> 404 `Not set`; `tz=Europe/London` -> 200 15:52 Europe/London. Theme off: `tz=Asia/Dubai` -> 404. POST -> 405. `GET api/settings.php` shows no cache rows. `php -l` clean (`api/iftar.php`, `api/settings.php`); `node --check js/ramadan.js` clean. Test cache rows deleted and the settings restored afterwards; the 5 log rows (ids 3 to 7) were left in `iftar_api_log`.
- Not checked: the page in a browser with a faked timezone.

## Owner change: moving crescent and stars in the greeting strip (2026-12-18)
- The owner asked for a small moving crescent moon and stars clipart. It replaces the crescent emoji at the start of the greeting strip.
- `js/ramadan.js` `moonArt()` draws an inline SVG (40x32 view box, 2.5rem x 2rem): a gold crescent (a gold disc with a circle in the strip's red over it) and three gold four-point stars. It is `aria-hidden` and not focusable.
- `css/ramadan.css`: the crescent rocks slowly (rotate -8deg to 8deg, 5 s, alternate) and the stars twinkle (opacity and scale, 2.4 s, staggered 0.8 s). Transform and opacity only. Under `prefers-reduced-motion: reduce` nothing moves.
- Checked in the browser: EN and AR (the drawing sits at the start side in RTL), and 375 px wide. Console clean. Reduced motion was checked in the CSS only.

