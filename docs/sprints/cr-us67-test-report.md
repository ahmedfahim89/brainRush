# CR US-67 test report: Ramadan theme with iftar countdown (D-85)

Tester: Senior Tester (agent). Date: 2026-12-17. Branch `ramadan-theme`, worktree `BrainRush-ramadan`, uncommitted code. No application code was changed by this test.

## Summary

- **Environment:** Windows 11. XAMPP PHP on `localhost:8012` (started for the run and stopped afterwards by PID). MariaDB on 127.0.0.1 (already up, left running). Browser: built-in browser pane, 800x600 at most. Other widths were simulated with a same-origin iframe of the target size (375x812, 1366x768), so media queries apply to the iframe width. The test machine's browser timezone is Asia/Dubai (UTC+4). 1920x1080 was not run.
- **Test plan steps 1-11:** 1 PASS, 2 PASS, 3 PASS, 4 PASS (the Xyzzy result is the known Aladhan guess), 5 PASS, 6 PASS, 7 PASS (see AC9), 8 PASS, 9 PARTIAL, 10 PARTIAL (400/405 PASS, 401 PENDING), 11 PARTIAL (contrast measured, gates not run).
- **Acceptance criteria (19):** PASS 15, PARTIAL 3 (AC10, AC15, AC17), PENDING 1 (AC4), FAIL 0.
- **Bugs:** 0 Critical, 0 Major, 2 Minor (BUG-67-01 crescent contrast at 1x, BUG-67-02 console error on a 503).
- **Verdict: NEEDS FIXES.** No Critical or Major defect. BUG-67-02 deviates from the written criterion ("no console error" when the prayer API fails), so the fix or the PO's acceptance is needed. The PENDING checks (Speed Round, Tournament, Golden Goal, Daily Challenge, 1920x1080, the admin 401 check, the gates) still need a run before PO acceptance.

## Acceptance criteria (US-67 in docs/product-backlog.md)

| # | Criterion | Result | Evidence |
|---|---|---|---|
| AC1 | Admin block: checkbox, greeting (max 150), city and country (max 60), loaded and saved | PASS | admin.html loaded with the 4 fields (on, empty, Cairo, Egypt). Block screenshot shows the fields and hints. Save click: "Settings saved.", values kept. |
| AC2 | No Ramadan rows: GET returns `ramadan_theme` 0 and empty texts; theme off on the game page | PASS | Pre-test state had no ramadan rows; GET `ramadan_theme` 0. Theme-off load: no `theme-ramadan` class, strip hidden. |
| AC3 | PUT: theme 2, greeting over 150, city with markup, country with a digit → 400, nothing saved | PASS | theme 2 → 400 `ramadan_theme must be a whole number between 0 and 1`; 151-char greeting → 400; `Cairo<script>` → 400 `ramadan_city must be letters, spaces or hyphens`; `Egypt1` → 400. Values unchanged. |
| AC4 | PUT without admin login → 401 | PENDING (environment) | localhost bypasses login by design; needs a non-local request. |
| AC5 | Theme off: no `theme-ramadan`, no strip, no `api/iftar.php` call, no new console errors | PASS | Step 1: no iftar request in the network list; no ramadan class; strip hidden. Console: see BUG-67-02 and OBS-1 (an unattributed console message is present on theme-off loads too). |
| AC6 | Theme on: `theme-ramadan` on body; Khayamiya look (palette, band, crescent, red category edge) | PASS | Desktop EN/AR, 375px and 1366px screenshots: dark green, tent band under the header, red greeting strip. Board category edge is rgb(179, 38, 30) (`--rmd-red`). Crescent: AC16. |
| AC7 | Greeting: admin text shown as text, never HTML (US-27); built-in EN/AR greeting; switches with language | PASS | Test value `<b>Team A</b><img src=x onerror="window.__xss=1">` set via the settings API. The strip text is literal (`&lt;b&gt;` in the DOM); no `<img>` or `<b>` element is created; `window.__xss` stayed unset. Empty greeting: EN "Ramadan Kareem from Mokh Rush", AR "رمضان كريم من مخ رش" (RTL). |
| AC8 | Countdown in the city's timezone, refreshed each minute, EN and AR wording | PASS | Fake clock (Cairo 15:00, 16:20, 17:30): EN "Iftar in 1h 58m", "Iftar in 38m", "Iftar time"; AR "الإفطار بعد 1س 58د", "الإفطار بعد 38د", "حان وقت الإفطار". Real clock: "Iftar time" at Cairo 21:41 (after 16:58 Maghrib). Sentinel cache 23:59: "Iftar in 2h 18m" (23:59 − 21:41). Chicago guess: "Iftar in 3h 43m" (17:24 − 13:41). |
| AC9 | Same countdown for a player in another timezone | PASS | The test machine is Asia/Dubai (UTC+4) and Cairo is UTC+2. The countdown followed Cairo, not the machine clock. Code: `cityNow()` uses the city's `timeZone` (js/ramadan.js:85-91). |
| AC10 | No city, unknown city, or API failure → greeting only, no countdown, no error text, no console error | PARTIAL | No city: greeting only, no iftar request. Unknown city Qwrtzp / Nowhere: iftar.php 503, strip shows the greeting only, no error text. The console shows `Failed to load resource ... 503` (BUG-67-02). |
| AC11 | `GET api/iftar.php` returns `{date, maghrib, timezone}`; cached once a day per city; city change clears the cache; 404 / 503 without internal details | PASS | Cairo: 200 `{"date":"2026-12-17","maghrib":"16:58","timezone":"Africa/Cairo"}`, cache row written. Sentinel test: the API returned the row's `23:59` on the second load, so no upstream call. Not set → 404 `{"error":"Not set"}`. 503 → `{"error":"Unavailable"}`, no cache row, details only in error_log. City change → cache row deleted (0 rows). Admin save with the same city keeps the row. POST → 405 with `Allow: GET`. GET settings never returns the cache row. |
| AC12 | Returning player: theme from saved state, removed after the settings call if switched off | PASS | `brainrush.ramadan` = 1 with the theme off: after load the class is gone, the flag is cleared, and the Christmas colour is restored (`#0b2318`). |
| AC13 | Christmas and Ramadan both on: only Ramadan | PASS | Body class `game theme-ramadan`; `theme-christmas` removed; `#xmas-greeting` hidden; no snow elements; theme-color `#101714`. |
| AC14 | Emojis `aria-hidden`; nothing moves | PASS | Crescent emoji span has `aria-hidden="true"`. No animation rules in css/ramadan.css (static read). |
| AC15 | Readable and usable at 1366x768, 1920x1080 and 375px in EN and AR (setup, board, question popup, helpers, Golden Goal, Daily Challenge, Streak, Speed, Tournament, Crossword) | PARTIAL | No horizontal overflow on: setup EN/AR at 375 and 1366; Solo modes at 1366; Streak setup and Streak question (EN, 375); Crossword at 1366 (grid 632/632); board EN at 800; board AR at 375 and 1366; question EN at 800; question AR at 375 and 1366. Crossword at 375: grid 11px wider than its container (OBS-2, predates US-67). PENDING: Speed Round, Tournament, Golden Goal, Daily Challenge, helpers, 1920x1080. |
| AC16 | Gold crescent on the header logo, placed correctly in LTR and RTL | PASS | Magnified 4x: the crescent reads on the logo in LTR (top-right of the brain, upper horns over the dark header) and in RTL (top-right of the mark). At 1x the lower part sits on the gold mark with low contrast (BUG-67-01, Minor). |
| AC17 | WCAG AA for text, point values and buttons | PARTIAL | White on `--rmd-red` #b3261e: 6.86:1 measured (the dev notes say 6.54:1; both pass). Crescent vs logo: see BUG-67-01. Other pairs in the dev notes were not re-measured. |
| AC18 | Other pages unchanged with the theme on | PASS | Static grep: Ramadan hooks only in `index.html` and `admin.html`. |
| AC19 | Code layout and hooks as specified; `js/game.*.js` and `css/style.*.css` unchanged | PASS | `git status`: game.js and style.css not modified. Files as in the CR. RAMADAN comments on the hooks (static). |

## Test plan steps (1-11)

| Step | Result | Notes |
|---|---|---|
| 1 Theme off | PASS | No iftar request; no ramadan class; strip hidden. |
| 2 Theme on, no greeting, no city | PASS | EN and AR built-in greeting, no countdown, no iftar request. Screenshots: setup EN and AR at desktop size; setup EN and AR at 375px. |
| 3 Cairo countdown; no second outbound call | PASS | Countdown shown. Second load served from the row, proven with the sentinel `23:59` (no upstream call). A second browser was not run; the sentinel test covers the same point. |
| 4 Xyzzy / Nowhere | PASS | Aladhan guessed `America/Chicago`, Maghrib 17:24, API 200 (known, not a bug). Countdown shown for the guessed place. Qwrtzp / Nowhere: 503, greeting only. |
| 5 Change city deletes cache | PASS | Row count 0 after PUT; the next load fetched the new city. Admin save with an unchanged city keeps the row. |
| 6 Fake time | PASS | Before / near / after Maghrib in EN and AR. Midnight: one re-fetch for the new city date, no repeats, countdown hidden. The `?debug` asserts were not run; the same arithmetic was checked through the fake clock. Real midnight not waited for. |
| 7 Other player timezone | PASS | See AC9 (machine at UTC+4, countdown follows Cairo). Not run with DevTools sensors. |
| 8 Christmas + Ramadan | PASS | Only Ramadan shows (AC13). |
| 9 Viewports and screens | PARTIAL | See AC15. |
| 10 API validation | PARTIAL | 400s PASS; 405 PASS. 401 PENDING (environment). |
| 11 Contrast and gates | PARTIAL | White on red 6.86:1 PASS. Crescent contrast: see BUG-67-01. `validate_contrast`, `lint_hardcodes`, `check_no_emoji` not run: PENDING. |

## Bugs

### BUG-67-01 (Minor): crescent blends into the gold logo mark at 1x

- **Criterion:** AC16 / "a gold crescent on the header logo".
- **Steps:** Set `ramadan_theme` = 1. Open http://localhost:8012/ at desktop width. Look at the logo at normal size.
- **Expected:** A gold crescent that reads clearly on the logo.
- **Actual:** The crescent (`#e8b33a`) sits over the gold mark (gradient `#ffe27a` to `#f5c518`, img/mokh-mark.svg). Its lower part has 1.02:1 contrast against the lower gradient stop and 2.14:1 against the upper stop. At 4x zoom the crescent reads clearly, because its upper horns sit on the dark header. At 1x the lower part merges with the mark. Not checked on a high-DPI screen.
- **File:** `css/ramadan.css:68-77` (`.theme-ramadan .page-header h1::before`, fill `#e8b33a`).
- **Suggested direction (not applied):** a darker gold or red outline, or nudging the crescent up so less of it overlaps the mark.

### BUG-67-02 (Minor): console error when the prayer API is unavailable

- **Criterion:** AC10 ("the strip shows the greeting only: no countdown, no error text, no console error").
- **Steps:** Set `ramadan_theme` = 1, `ramadan_city` = `Qwrtzp`, `ramadan_country` = `Nowhere`. Load http://localhost:8012/ and read the console.
- **Expected:** No console error (per AC10).
- **Actual:** `Failed to load resource: the server responded with a status of 503 (Service Unavailable)` for `api/iftar.php`. The greeting shows, with no countdown and no error text, as required.
- **Note:** The CR (Known limitations) accepts this as expected, but it deviates from the written AC. The PO should accept it, or the endpoint should avoid the console error (for example a 200 with an empty body, or a silent client-side fallback). Left as Minor for the PO to decide.
- **File:** `js/ramadan.js:130-137` (`fetchIftar`); `api/iftar.php` returns 503 by design.

## Observations (not US-67 defects; not counted)

- **OBS-1 Unattributed console message on every load:** `An unknown error occurred when fetching the script` appears on the theme-off load (before any Ramadan change), on the game page and on admin.html. Every script and stylesheet the game page references returns 200 (fetched and checked), and index.html has no external script. Probably a browser or harness message. Reproduce in the owner's local Chrome before calling the console clean.
- **OBS-2 Crossword grid at 375px is 11px wider than its container** (`.cw-grid` scrollWidth 344, clientWidth 333). Measured with the Ramadan theme off (Christmas on): same result, so it predates US-67. Separate ticket.
- **OBS-3 Streak "See results" in an iframe test:** the Streak question stayed on screen after "End run" and "See results" in the harness. Not investigated (outside this CR). Clearing `brainrush.streak` and reloading restored a clean state.
- **OBS-4 Minor code note:** on a first PUT of the city with no existing row, `api/settings.php` compares `''` with `null`, so the cache row is deleted once. Harmless: it is refilled on the next load.
- **OBS-5 Unknown city:** Aladhan guesses a place for `Xyzzy` / `Nowhere` and returns 200, so the countdown shows for a guessed place. Known; the admin should check the city after setting it.
- **OBS-6 Digits:** the Arabic countdown uses Western digits, as the rest of the page. Known.

## Screenshots taken

- Setup, desktop, EN and AR: theme on, fabric band, crescent on the logo, greeting strip.
- Setup, 375px iframe, EN and AR: layout intact.
- Admin Feature toggles, Ramadan block: fields, hints and values.
- Streak question at 375px (EN); question and board at 375px (AR); crossword at 375px (EN, grid clipped, OBS-2).
- Logo at 4x zoom, LTR and RTL (crescent check, BUG-67-01).

## Environment restore

DB settings restored: `christmas_theme` = 1; all `ramadan_*` rows and `ramadan_iftar_cache` deleted; 19 settings rows (as at the start). The PHP server on port 8012 was stopped by PID. MariaDB was already running and was left running.

## Verdict

**NEEDS FIXES.** No Critical or Major defect. Before PO acceptance: decide on BUG-67-02 (fix or accept), consider BUG-67-01 (Minor visual), and run the PENDING checks (Speed Round, Tournament, Golden Goal, Daily Challenge, 1920x1080, the admin 401 check on a non-local host, and the gates).

## Product owner acceptance (2026-12-17)

**US-67: ACCEPTED WITH NOTES** (done locally; awaiting the owner's local Chrome test, commit and merge). No criterion fails. The tester's verdict above is left as written; the open points are settled below.

| AC | PO verdict | Note |
|---|---|---|
| AC1-AC3 | Accepted | |
| AC4 | Accepted with notes | Not runnable from localhost. In code, the PUT branch of `api/settings.php` calls `require_admin()` before validation, for the Ramadan keys too. Live check after deploy: FU-152. |
| AC5 | Accepted | OBS-1 also appears with the theme off, so it is not a US-67 defect; the owner checks the console in local Chrome. |
| AC6, AC7 | Accepted | |
| AC8 | Accepted with notes | Arabic uses Western digits, as `i18n.js` does everywhere; the AC example is amended. |
| AC9 | Accepted | |
| AC10 | Accepted with notes | BUG-67-02 accepted as is: the "Failed to load resource ... 503" line is the browser's network log, not a script error, and the greeting-only fallback is right. AC amended: network lines for 404/503 are allowed; script errors are not. Unknown cities may be guessed by Aladhan (OBS-5): Admin hint in FU-150. |
| AC11-AC13 | Accepted | |
| AC14 | Accepted with notes | The crescent emoji only (U+1FA94 is a diya, not a lantern), no title emoji; D-85 b says emojis "may" appear. |
| AC15 | Accepted with notes | Condition: the owner's local test before push covers Speed Round, Tournament, Golden Goal, Daily Challenge, helpers and 1920x1080, EN and AR. Crossword grid at 375 px (OBS-2) predates US-67: FU-151. |
| AC16 | Accepted | BUG-67-01 fixed after the test: `css/ramadan.css` adds a dark drop-shadow edge in the header colour to the crescent (confirmed in code); checked at 1x by the orchestrator. |
| AC17 | Accepted with notes | Text, point and button pairs pass (dev table, white on red re-measured 6.86:1). The crescent is decorative. |
| AC18, AC19 | Accepted | |

Owner's local Chrome checklist before push: the screens in AC15, a clean console apart from the 503 line (OBS-1), Streak "See results" outside the iframe (OBS-3).

Before deploy: FU-143 (outbound HTTPS from the hosted PHP) stays Open and Must; it blocks the live countdown, not this acceptance. Follow-ups added: FU-150 (Admin hint to check the countdown after setting a city), FU-151 (crossword grid overflow at 375 px), FU-152 (live 401 check).

## Retest D-88 (2026-12-18): iftar per player timezone

Tester: Senior Tester (agent). Branch `ramadan-theme`, worktree `BrainRush-ramadan`, uncommitted code (not changed by this retest). Scope: D-88 (iftar city from the browser timezone, whitelist in `api/iftar.php`, Admin city as fallback) and the owner change to log Aladhan calls in `iftar_api_log`.

**Environment:** PHP `php -S localhost:8013` on the worktree (port 8012 was already served by another process, PID 9016, not touched; stopped by PID after the run). MariaDB on 127.0.0.1, already running. Browser pane: browser timezone Asia/Dubai (UTC+4). Settings before: `ramadan_theme` 1, city Cairo, country Egypt, no `ramadan_iftar_cache` rows, `iftar_api_log` with 7 rows (ids 1-7).

**Summary:** 7 checks. PASS 6 (1, 3, 4, 5, 6, 7 with notes), PARTIAL 1 (2: other timezones emulated through the API and only one in the page). FAIL 0. New bugs: 0. Observations: 2 (not counted).

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Page requests `api/iftar.php?tz=<browser tz>`; Dubai Maghrib used | PASS | Network: `GET /api/iftar.php?tz=Asia%2FDubai` 200. Strip at 00:27 Dubai: "Iftar in 17h 5m" (17:32 Dubai Maghrib; Cairo's 16:58 would give 16h 31m). With the page clock faked to 16:50 Dubai: "Iftar in 42m"; faked to 17:40 Dubai: "Iftar time". Real clock after the test: "Iftar in 17h 2m". |
| 2 | Other timezones (Cairo, Riyadh, Gaza, Denver, garbage, no tz) | PARTIAL | Via `curl` with `tz=`: Africa/Cairo 16:58, Asia/Riyadh 17:08, Asia/Gaza 16:42, Europe/London 15:52, Asia/Kuwait 16:52, Asia/Qatar 16:47 (each its own city and Maghrib). `America/Denver`, `Mars/Olympus`, no `tz`, `tz[]=x` → the Admin city (Cairo 16:58). In the page: `Intl.DateTimeFormat().resolvedOptions().timeZone` overridden to America/Denver and the clock set to the next day: the request was `tz=America%2FDenver`, the answer was the Admin city (Cairo, 200). The countdown text was not confirmed in the page: the server uses the real clock (Cairo still 17 Dec), so the fake clock gave a date mismatch and an empty strip. Not a defect. Other listed zones were not emulated in the page (API only). |
| 3 | Admin city empty: listed tz still gets a countdown; unlisted gets none | PASS | Page with Admin city empty and Dubai (listed): "Iftar in 17h 1m". `curl`: Denver → 404 `{"error":"Not set"}`; garbage tz → 404; no tz → 404; Qatar (listed, not cached) → 200 16:47; Dubai (cached) → 200. Unlisted in the page not run (covered by the 404 above). |
| 4 | Cache: reload makes no call; one ok row per new city; Admin city change deletes only the Admin row | PASS | Reload for Dubai: `iftar_api_log` 16 → 16, no new outbound call. New cities each +1 ok row: Riyadh, Gaza, Cairo, London, Kuwait City, Doha, Alexandria (Admin). Denver first call +1 (Admin Cairo), second call +0. Admin city Cairo → Alexandria: `ramadan_iftar_cache` deleted, the 6 `ramadan_iftar_cache:<tz>` rows kept. |
| 5 | Security: tz never sent upstream; log only whitelisted or Admin city; GET exposes no cache; POST 405 | PASS | `tz=Asia/Dubai%26city=x`, a 3000-character tz and `tz[]=` → Admin fallback, no error, no new row. Distinct log cities: Alexandria, Cairo, Doha, Dubai, Gaza, Kuwait City, London, Riyadh (whitelist or Admin city), plus Qwrtzp / Nowhere from the earlier dev test (Admin city at that time). Upstream URL built only from `$city` and `$country` (`api/iftar.php:101-102`, `rawurlencode`); the upstream request was not captured on the wire. `GET api/settings.php` has no `iftar` key. POST → 405 `{"error":"Method not allowed"}`. |
| 6 | Theme off: no iftar request; Admin hint shows and the block saves | PASS | PUT `ramadan_theme` 0 → page reload: no `iftar.php` request, no `theme-ramadan` class, strip hidden, `brainrush.ramadan` not set. API with theme off → 404, no log row. Admin Feature toggles: hint under Iftar city shows (`copy-new`, "The countdown uses each player's own country, from their device's timezone..."). "Save feature toggles" → "Feature toggles saved."; Cairo / Egypt and the checkbox kept. |
| 7 | Regression: EN and AR strip; console | PASS | EN "Iftar in 17h 1m"; after `BrainRushI18n.setLang('ar')`: "الإفطار بعد 17س 1د", `dir=rtl`. Screenshot EN: red strip, "Iftar in 16h 59m". Console: only "An unknown error occurred when fetching the script." (OBS-1, accepted); no script errors. |

**Bugs:** none new in this retest. BUG-67-01 and BUG-67-02 stay as recorded above.

**Observations (not counted):**
- OBS-67-D88-1 (copy, for the PO): the Admin hint says "each player's own country, from their device's timezone", but the rule is the timezone's listed city. Wording only; the behaviour is right.
- OBS-67-D88-2 (code note): on the first call for an Admin city outside the Cairo timezone, the date asked is Cairo's (`IFTAR_FALLBACK_TZ`). The next load's cache check then refetches once for the city's own date and it settles. Self-heals with one extra call; no change asked.

**Environment restore:** All `ramadan_iftar_cache%` rows created by this run were deleted (none existed before). Settings after: 23 rows, same names; `ramadan_theme` 1, `ramadan_city` Cairo, `ramadan_country` Egypt, `ramadan_banner_text` unchanged; the Admin save rewrote the toggles with the same values. `iftar_api_log` kept ids 1-7 and added the new rows (ids 8 to 17). PHP server on 8013 stopped by PID. The 8012 server (PID 9016) was not started or stopped by this run. Browser page reloaded to clear the test overrides; the page language is back to EN.

**Verdict for D-88:** PASS, no new bugs; check 2 partly API-only. The US-67 verdict from 2026-12-17 (PENDING items: Speed Round, Tournament, Golden Goal, Daily Challenge, 1920x1080, admin 401 on a non-local host, gates) is unchanged by this retest.
