// RAMADAN (US-67, D-85): Ramadan theme for the game page (index.html only). Remove after Eid (FU-144).
// Loaded in <body> right after js/christmas.js, so the last known state (saved on this device) is
// applied before the first paint and returning players see no flash of the normal theme. It then reads
// api/settings.php itself (game.js is not changed): ramadan_theme 1 turns the theme on, anything else
// turns it off and clears the saved state. When on it adds body.theme-ramadan (styles in
// css/ramadan.css), sets <meta name="theme-color"> and fills the greeting strip (#rmd-greeting).
// The strip also shows the iftar countdown (D-85 c) from api/iftar.php, for the city of the player's
// browser timezone, or the Admin city when that timezone is not listed (D-88); none when neither applies.
// The admin greeting is rendered with textContent, never as HTML (US-27).
// If both themes are on, Ramadan wins (D-85 e): the Christmas class and strip are removed here, and
// js/christmas.js does not turn on while ramadan_theme is 1.
'use strict';

(function () {
  const STORE_KEY = 'brainrush.ramadan';
  const THEME_CLASS = 'theme-ramadan';
  const THEME_COLOR = '#101714'; // --bg of the theme in css/ramadan.css
  const DEFAULT_GREETING = {
    en: 'Ramadan Kareem from Mokh Rush',
    ar: 'رمضان كريم من مخ رش',
  };
  // Western digits in both languages, as the rest of the page (js/i18n.js)
  const COUNTDOWN = {
    en: { left: (h, m) => 'Iftar in ' + (h ? h + 'h ' : '') + m + 'm', now: 'Iftar time' },
    ar: { left: (h, m) => 'الإفطار بعد ' + (h ? h + 'س ' : '') + m + 'د', now: 'حان وقت الإفطار' },
  };
  // Emojis are allowed in this theme (D-85 b); decorative. The lantern (U+1FA94) is "DIYA LAMP", not a lantern, so the crescent only.
  // Small crescent and stars drawing at the start of the strip (owner request 2026-12-18); css/ramadan.css animates it
  const SVG_NS = 'http://www.w3.org/2000/svg';
  const STAR = 'M0-4L1.2-1.2L4 0L1.2 1.2L0 4L-1.2 1.2L-4 0L-1.2-1.2Z'; // 4-point star, centred on 0,0
  const STARS = [[31, 7, 1.4], [36, 18, 1.05], [29, 26, 0.85]]; // x, y, scale

  function moonArt() {
    const svg = document.createElementNS(SVG_NS, 'svg');
    svg.setAttribute('class', 'rmd-art');
    svg.setAttribute('viewBox', '0 0 40 32');
    svg.setAttribute('aria-hidden', 'true');
    svg.setAttribute('focusable', 'false');
    const moon = document.createElementNS(SVG_NS, 'g');
    moon.setAttribute('class', 'rmd-moon');
    [['rmd-moon-disc', 14, 17, 11], ['rmd-moon-cut', 19, 13, 9]].forEach(([cls, cx, cy, r]) => {
      const c = document.createElementNS(SVG_NS, 'circle');
      c.setAttribute('class', cls); // the cut is a circle in the strip's red, which leaves a crescent
      c.setAttribute('cx', cx); c.setAttribute('cy', cy); c.setAttribute('r', r);
      moon.appendChild(c);
    });
    svg.appendChild(moon);
    STARS.forEach(([x, y, k]) => {
      const g = document.createElementNS(SVG_NS, 'g');
      g.setAttribute('transform', 'translate(' + x + ' ' + y + ') scale(' + k + ')');
      const star = document.createElementNS(SVG_NS, 'path');
      star.setAttribute('class', 'rmd-star');
      star.setAttribute('d', STAR);
      g.appendChild(star);
      svg.appendChild(g);
    });
    return svg;
  }

  const body = document.body;
  const themeMeta = document.querySelector('meta[name="theme-color"]');
  const normalThemeColor = themeMeta ? themeMeta.getAttribute('content') : null;
  let customText = '';   // admin greeting; empty = the built-in one in the page language
  let languageHooked = false;
  let withCountdown = false; // the countdown fetch and timer are running
  let iftar = null;          // { date, maghrib, timezone } from api/iftar.php, or null = no countdown
  let refetchedFor = '';     // the city date a re-fetch was made for (at most one per date)
  let tick = null;

  function savedOn() {
    try {
      return window.localStorage.getItem(STORE_KEY) === '1';
    } catch (err) {
      return false; // storage blocked: wait for the settings call
    }
  }

  function save(on) {
    try {
      if (on) window.localStorage.setItem(STORE_KEY, '1');
      else window.localStorage.removeItem(STORE_KEY);
    } catch (err) {
      // storage blocked: the theme still follows the settings call on every visit
    }
  }

  function setThemeClass(on) {
    const was = body.classList.contains(THEME_CLASS);
    body.classList.toggle(THEME_CLASS, on);
    if (on) body.classList.remove('theme-christmas'); // RAMADAN (US-67, D-85 e): delete if Christmas is removed first (FU-78)
    // only restore the colour this script changed, so a Christmas colour is not overwritten
    if (themeMeta && normalThemeColor !== null && (on || was)) {
      themeMeta.setAttribute('content', on ? THEME_COLOR : normalThemeColor);
    }
  }

  function el(tag, className, text) {
    const node = document.createElement(tag);
    node.className = className;
    if (text) node.textContent = text;
    return node;
  }

  function currentLang() {
    const i18n = window.BrainRushI18n;
    return i18n && i18n.lang() === 'ar' ? 'ar' : 'en';
  }

  /** Minutes from nowHHMM to maghribHHMM on the same day (negative once Maghrib has passed). */
  function minutesUntil(nowHHMM, maghribHHMM) {
    const toMinutes = (t) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
    return toMinutes(maghribHHMM) - toMinutes(nowHHMM);
  }

  /** The city's wall clock now: { date: 'YYYY-MM-DD', time: 'HH:MM' }, whatever the player's timezone. */
  function cityNow(timeZone) {
    const parts = {};
    new Intl.DateTimeFormat('en-GB', {
      timeZone, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
    }).formatToParts(new Date()).forEach((p) => { parts[p.type] = p.value; });
    return { date: parts.year + '-' + parts.month + '-' + parts.day, time: parts.hour + ':' + parts.minute };
  }

  /** Countdown text in the page language, or '' for none. */
  function countdownText() {
    if (!iftar) return '';
    const now = cityNow(iftar.timezone);
    if (now.date !== iftar.date) {
      // a new day in the city (or a stale answer): ask once more for this date, show nothing meanwhile
      if (refetchedFor !== now.date) {
        refetchedFor = now.date;
        fetchIftar();
      }
      return '';
    }
    const left = minutesUntil(now.time, iftar.maghrib);
    const words = COUNTDOWN[currentLang()];
    return left > 0 ? words.left(Math.floor(left / 60), left % 60) : words.now;
  }

  function updateCountdown() {
    const span = document.querySelector('#rmd-greeting .rmd-countdown');
    if (!span) return;
    const text = countdownText();
    span.textContent = text;
    span.hidden = !text;
  }

  function validIftar(data) {
    if (!data || typeof data !== 'object' || typeof data.timezone !== 'string'
      || !/^\d{4}-\d{2}-\d{2}$/.test(data.date) || !/^\d{2}:\d{2}$/.test(data.maghrib)) return false;
    try {
      new Intl.DateTimeFormat('en', { timeZone: data.timezone }); // throws on an unknown timezone
      return true;
    } catch (err) {
      return false;
    }
  }

  /** api/iftar.php once per page load (and once per new city day); any failure = no countdown. */
  function fetchIftar() {
    const tz = Intl.DateTimeFormat().resolvedOptions().timeZone || ''; // D-88: the server maps it to a city
    fetch('api/iftar.php?tz=' + encodeURIComponent(tz), { headers: { Accept: 'application/json' }, cache: 'no-store' })
      .then((res) => (res.ok ? res.json() : null))
      .catch(() => null)
      .then((data) => {
        iftar = validIftar(data) ? { date: data.date, maghrib: data.maghrib, timezone: data.timezone } : null;
        updateCountdown();
      });
  }

  /** Greeting strip: the admin text as plain text, or the built-in greeting, then the countdown. */
  function renderGreeting() {
    const strip = document.getElementById('rmd-greeting');
    if (!strip) return;
    while (strip.firstChild) strip.removeChild(strip.firstChild);
    const text = el('span', 'rmd-greeting-text', customText || DEFAULT_GREETING[currentLang()]);
    if (customText) text.setAttribute('dir', 'auto'); // the admin may write English or Arabic
    const countdown = el('span', 'rmd-countdown');
    countdown.setAttribute('aria-live', 'off');
    strip.appendChild(moonArt());
    strip.appendChild(text);
    strip.appendChild(countdown);
    strip.hidden = false;
    updateCountdown();
  }

  function hideGreeting() {
    const strip = document.getElementById('rmd-greeting');
    if (!strip) return;
    strip.hidden = true;
    while (strip.firstChild) strip.removeChild(strip.firstChild);
  }

  function turnOn(text, countdown) {
    customText = text;
    setThemeClass(true);
    const xmas = document.getElementById('xmas-greeting'); // RAMADAN (US-67, D-85 e): delete if Christmas is removed first (FU-78)
    if (xmas) xmas.hidden = true;
    renderGreeting();
    if (countdown && !withCountdown) {
      withCountdown = true;
      fetchIftar();
      tick = window.setInterval(updateCountdown, 60000);
    }
    if (!languageHooked && window.BrainRushI18n) {
      languageHooked = true;
      window.BrainRushI18n.onChange(() => {
        if (body.classList.contains(THEME_CLASS)) renderGreeting();
      });
    }
  }

  function turnOff() {
    setThemeClass(false);
    hideGreeting();
    window.clearInterval(tick);
    tick = null;
    withCountdown = false;
    iftar = null;
  }

  function loadSettings() {
    return fetch('api/settings.php', { headers: { Accept: 'application/json' }, cache: 'no-store' })
      .then((res) => {
        if (!res.ok) throw new Error('HTTP ' + res.status);
        return res.json();
      });
  }

  const domReady = new Promise((resolve) => {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', resolve, { once: true });
    else resolve();
  });

  // Self-check of the countdown arithmetic, only with ?debug in the address
  if (/[?&]debug\b/.test(window.location.search)) {
    console.assert(minutesUntil('16:00', '16:58') === 58, 'minutesUntil before Maghrib');
    console.assert(minutesUntil('16:58', '16:58') === 0, 'minutesUntil at Maghrib');
    console.assert(minutesUntil('17:10', '16:58') === -12, 'minutesUntil after Maghrib');
  }

  // Last known state first (no flash), then the server's answer decides
  if (savedOn()) setThemeClass(true);

  Promise.all([loadSettings().catch(() => null), domReady]).then((results) => {
    const settings = results[0];
    if (!settings || typeof settings !== 'object') {
      // Settings unreachable: keep the last known state, with the built-in greeting and no countdown
      if (savedOn()) turnOn('', false);
      return;
    }
    const on = settings.ramadan_theme === 1;
    save(on);
    if (on) {
      const text = typeof settings.ramadan_banner_text === 'string' ? settings.ramadan_banner_text.trim() : '';
      turnOn(text, true); // D-88: every player may have a countdown, with or without an Admin city
    } else {
      turnOff();
    }
  });
})();
