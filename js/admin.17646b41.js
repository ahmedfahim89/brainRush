// Mokh Rush admin page: settings, point values, categories, questions, question reports, the Streak and Speed leaderboards and the game logs.
// Question bank (D-31 amended): every question has a point value, a category may have
// several questions per value, and it is playable when every enabled point value has one.
// All API/user text is rendered with textContent / DOM APIs (never innerHTML).
'use strict';

(function () {
  const API_BASE = 'api/';
  const LABEL_MAX = 60; // question text length used in confirms and button labels
  const BANNER_MAX = 150; // banner_text limit in api/settings.php
  const BANNER_DEFAULT = 'New questions added - try them now!'; // same as the seed in sql/schema.sql
  // AdSense IDs (D-41): same formats as api/settings.php; empty clears them.
  const ADS_CLIENT_PATTERN = /^(ca-pub-\d{10,20})?$/;
  const ADS_SLOT_PATTERN = /^\d{0,20}$/;
  // Picture questions: same rule as api/questions.php (a file under img/questions/).
  const IMAGE_PATTERN = /^img\/questions\/[a-z0-9][a-z0-9-]*\.(svg|jpg|jpeg|png|webp)$/;
  // "3 choices" helper (US-32): wrong-option fields, as in api/questions.php.
  const WRONG_FIELDS = ['wrong_1', 'wrong_2', 'wrong_1_ar', 'wrong_2_ar'];
  const CHECK = String.fromCharCode(0x2713); // check mark
  const EN_DASH = String.fromCharCode(0x2013); // "Category – 300"
  // Report reasons (US-42, D-45): the API values and their labels, in the game form's order (api/reports.php).
  const REPORT_REASONS = {
    wrong_answer: 'Wrong answer',
    typo: 'Typo',
    translation: 'Translation',
    outdated: 'Outdated',
    picture: 'Picture problem',
    other: 'Other',
  };
  // Difficulty stats (US-47, D-55). The "Check value" band of a point value comes from its rank among
  // the enabled values, never from the values themselves: the smallest expects BAND_TOP % correct, the
  // largest BAND_TOP - BAND_SPREAD, the ones between evenly in between (one enabled value: the middle),
  // each plus or minus BAND_HALF_WIDTH within 0-100. A question is marked from MIN_ATTEMPTS attempts on.
  const BAND_TOP = 80;
  const BAND_SPREAD = 40;
  const BAND_HALF_WIDTH = 20;
  const MIN_ATTEMPTS = 20;
  const MIDDOT = String.fromCharCode(0x00b7); // "100: 60–100% · 200: 50–90%"
  // Sortable stats columns: the direction of the first click (most attempts / lowest % correct first).
  const STATS_SORTS = { attempts: 'descending', percent: 'ascending' };
  // Mokh Bot accuracy (US-63, D-79): the API stores right tickets out of 10; a missing row is 3 (30%).
  const BOT_TICKETS = 10;
  const BOT_TICKETS_DEFAULT = 3;
  // "Reset all stats" (change request after Sprint 11): empties question_stats for every question.
  const STATS_RESET_PROMPT = 'Reset the stats of every question? All attempts and % correct go back to 0. This cannot be undone.';
  const STATS_RESET_EMPTY = 'Nothing to reset: no question has any attempts yet.';

  const state = {
    settings: null,    // { categories_per_game, timer_seconds, banner_enabled, banner_text, ..., ads_enabled, ads_client, ads_slot }
    points: [],        // [{ id, points, enabled, question_count }] ascending
    tournamentPoints: [], // US-61 (D-77 aa): the ticked tournament board values (numbers), saved with Save settings
    categories: [],    // [{ id, name, name_ar, question_count }] sorted by name; name_ar = Arabic name or null
    questions: [],     // [{ id, category_id, category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                       //    wrong_1, wrong_2, wrong_1_ar, wrong_2_ar, attempts, percent_correct,
                       //    stats: {correct, wrong, nobody, timeout} }]; the stats fields are null without
                       //    the question_stats table (US-47), percent_correct also with 0 attempts; an
                       //    older api/questions.php leaves them out (undefined), handled like null
    statsSort: null,   // { key: 'attempts' | 'percent', dir: 'ascending' | 'descending' }, or null (list order)
    statsResetting: false, // a "Reset all stats" request is running
    reports: [],       // open reports per question, most reported first (US-42): [{ question: {id, category_id,
                       //    category_name, points, question, answer, image}, count, reasons: {reason: count},
                       //    reports: [{ id, reason, note, created_at }] newest first, last_at }]
    runs: { streaks: [], speed: [] }, // per leaderboard (RUN_BOARDS): [{ id, name, streak, created_at }] newest first (US-34, US-60)
    logs: [],          // [{ name, size, modified }] newest first
    openLog: null,     // name of the log file shown in the viewer, or null
    renamingId: null,  // category currently being renamed inline
    renameDraft: '',
    renameDraftAr: '', // the Arabic name being typed in the rename row
    editing: null,     // question being edited, or null when the form is in "add" mode
    filtersDefaulted: false, // question filters start on the first category and lowest points, once
  };

  const byId = (id) => document.getElementById(id);
  const dom = {
    globalMsg: byId('global-msg'),
    authBanner: byId('auth-banner'),
    authText: byId('auth-text'),
    authRetry: byId('auth-retry'),
    settingsForm: byId('settings-form'),
    settingCategories: byId('setting-categories'),
    settingTimer: byId('setting-timer'),
    settingBannerEnabled: byId('setting-banner-enabled'),
    settingBannerText: byId('setting-banner-text'),
    settingChristmasTheme: byId('setting-christmas-theme'), // CHRISTMAS (US-55)
    settingAdminUnslop: byId('setting-admin-unslop'), // Admin redesign toggle (unslop)
    settingChristmasText: byId('setting-christmas-text'), // CHRISTMAS (US-55)
    settingRamadanTheme: byId('setting-ramadan-theme'), // RAMADAN (US-67, D-85)
    settingRamadanText: byId('setting-ramadan-text'), // RAMADAN (US-67, D-85)
    settingRamadanCity: byId('setting-ramadan-city'), // RAMADAN (US-67, D-85)
    settingRamadanCountry: byId('setting-ramadan-country'), // RAMADAN (US-67, D-85)
    settingStartHidden: byId('setting-start-hidden'),
    settingHelpersEnabled: byId('setting-helpers-enabled'),
    settingPhoneHelpers: byId('setting-phone-helpers'), // US-64 (owner): helpers in Phone buzzer games
    settingFinalRound: byId('setting-final-round'),
    settingDaily: byId('setting-daily'), // D-74
    settingCrossword: byId('setting-crossword'), // US-58
    settingSpeed: byId('setting-speed'), // US-59
    settingDeadOrbit: byId('setting-dead-orbit'), // US-76
    settingParty: byId('setting-party'), // US-72
    settingTournamentList: byId('setting-tournament-list'), // US-61: tournament board point values
    tournamentPointsForm: byId('tournament-points-form'), // US-61: under Point values, saved on its own
    tournamentPointsMsg: byId('tournament-points-msg'),
    botAccuracyForm: byId('bot-accuracy-form'), // US-63: Mokh Bot accuracy, saved on its own
    settingBotAccuracy: byId('setting-bot-accuracy'),
    settingBotAccuracyOut: byId('setting-bot-accuracy-out'),
    settingBotAccuracyHint: byId('setting-bot-accuracy-hint'),
    botAccuracyMsg: byId('bot-accuracy-msg'),
    settingAdsEnabled: byId('setting-ads-enabled'),
    settingAdsClient: byId('setting-ads-client'),
    settingAdsSlot: byId('setting-ads-slot'),
    settingsMsg: byId('settings-msg'),
    togglesForm: byId('toggles-form'), // Feature toggles panel
    togglesMsg: byId('toggles-msg'),
    pointsForm: byId('points-form'),
    pointNew: byId('point-new'),
    pointsMsg: byId('points-msg'),
    pointsList: byId('points-list'),
    categoryForm: byId('category-form'),
    categoryNew: byId('category-new'),
    categoryNewAr: byId('category-new-ar'),
    categoriesMsg: byId('categories-msg'),
    categoriesSummary: byId('categories-summary'),
    categoriesBody: byId('categories-body'),
    qForm: byId('question-form'),
    qFormTitle: byId('question-form-title'),
    qCategory: byId('question-category'),
    qPoints: byId('question-points'),
    qText: byId('question-text'),
    qAnswer: byId('question-answer'),
    qTextAr: byId('question-text-ar'),
    qAnswerAr: byId('question-answer-ar'),
    qWrong1: byId('question-wrong-1'),
    qWrong2: byId('question-wrong-2'),
    qWrong1Ar: byId('question-wrong-1-ar'),
    qWrong2Ar: byId('question-wrong-2-ar'),
    qImage: byId('question-image'),
    qImagePreview: byId('question-image-preview'),
    qImageCredit: byId('question-image-credit'),
    qSave: byId('question-save'),
    qCancel: byId('question-cancel'),
    questionsMsg: byId('questions-msg'),
    qFilter: byId('question-filter'),
    qPointsFilter: byId('question-points-filter'),
    qCount: byId('question-count'),
    questionsBody: byId('questions-body'),
    qStatsRow: byId('question-stats-row'),
    qStatsHint: byId('question-stats-hint'),
    qStatsReset: byId('question-stats-reset'),
    qStatsMsg: byId('question-stats-msg'),
    qStatsResetMsg: byId('question-stats-reset-msg'),
    sortButtons: Array.prototype.slice.call(document.querySelectorAll('.sort-btn[data-sort]')),
    qTable: byId('questions-table'),
    qColsToggle: byId('question-cols-toggle'),
    reportsReload: byId('reports-reload'),
    reportsCount: byId('reports-count'),
    reportsMsg: byId('reports-msg'),
    reportsBody: byId('reports-body'),
    logsReload: byId('logs-reload'),
    logsMsg: byId('logs-msg'),
    logsBody: byId('logs-body'),
    logViewer: byId('log-viewer'),
    logViewerTitle: byId('log-viewer-title'),
    logViewerNote: byId('log-viewer-note'),
    logContent: byId('log-content'),
  };

  // ---------- Generic helpers ----------

  /** Create an element. props: text -> textContent, "a-b" keys -> attributes, others -> properties. */
  function h(tag, props, children) {
    const node = document.createElement(tag);
    Object.keys(props || {}).forEach((key) => {
      const value = props[key];
      if (key === 'text') {
        node.textContent = value;
      } else if (key.indexOf('-') !== -1) {
        node.setAttribute(key, value);
      } else {
        node[key] = value;
      }
    });
    (children || []).forEach((child) => {
      if (child) node.appendChild(child);
    });
    return node;
  }

  function clear(node) {
    while (node.firstChild) node.removeChild(node.firstChild);
  }

  /**
   * FU-59: give each cell its column name (data-label) for the card layout on narrow screens, where the
   * header row is hidden and CSS shows the name above the value. Rows with fewer cells (the "empty" row)
   * and the action buttons get none.
   */
  function labelCells(tbody) {
    const heads = Array.from(tbody.parentNode.tHead.rows[0].cells).map((th) => th.textContent.trim());
    Array.from(tbody.rows).forEach((tr) => {
      if (tr.cells.length !== heads.length) return;
      Array.from(tr.cells).forEach((td, i) => {
        if (!td.classList.contains('row-actions')) td.setAttribute('data-label', heads[i]);
      });
    });
  }

  function plural(count, word, pluralWord) {
    return count + ' ' + (count === 1 ? word : (pluralWord || word + 's'));
  }

  /** Shorten long text for confirms and labels (questions have no other short name). */
  function shortText(text) {
    return text.length > LABEL_MAX ? text.slice(0, LABEL_MAX - 3) + '...' : text;
  }

  class ApiError extends Error {
    constructor(message, status) {
      super(message);
      this.status = status;
    }
  }

  /** Readable text for an error response without a JSON `error` (e.g. a web-server error page). */
  function fallbackErrorText(status) {
    if (status === 401) return 'Login required to change content.';
    if (status === 403) return 'Access denied: changes are not allowed here.';
    return 'Request failed (HTTP ' + status + ').';
  }

  /** Call the JSON API. Resolves with the parsed body; rejects with ApiError carrying the API's `error` text. */
  async function api(path, method, body) {
    const init = { method: method || 'GET', headers: { Accept: 'application/json' } };
    if (body !== undefined) {
      init.headers['Content-Type'] = 'application/json';
      init.body = JSON.stringify(body);
    }
    let response;
    try {
      response = await fetch(API_BASE + path, init);
    } catch (err) {
      throw new ApiError('Could not reach the server. Check that it is running.', 0);
    }
    let data = null;
    try {
      data = await response.json();
    } catch (err) {
      data = null; // non-JSON body (e.g. PHP not running): never show it raw
    }
    if (!response.ok) {
      const message = data && typeof data.error === 'string' && data.error
        ? data.error
        : fallbackErrorText(response.status);
      throw new ApiError(message, response.status);
    }
    if (data === null) {
      throw new ApiError('The server sent an unexpected response.', response.status);
    }
    return data;
  }

  function showMessage(node, text, kind) {
    node.textContent = text;
    node.className = 'msg msg-' + kind;
    node.hidden = false;
  }

  function showError(node, text) {
    showMessage(node, text, 'error');
  }

  function showSuccess(node, text) {
    showMessage(node, text, 'success');
  }

  function clearMessage(node) {
    node.textContent = '';
    node.hidden = true;
  }

  function errorText(err) {
    return err && err.message ? err.message : 'Something went wrong.';
  }

  /**
   * Run an API action for a panel: clears the panel message, disables the given
   * buttons while busy and shows any error inline. On 404/409 the data is reloaded,
   * because the page was probably showing stale data. 401/403 also update the
   * login notice; a successful change proves the login works, so it is hidden.
   */
  async function runAction(msgNode, buttons, action) {
    clearMessage(msgNode);
    buttons.forEach((b) => { b.disabled = true; });
    try {
      await action();
      hideAuthProblem();
    } catch (err) {
      showError(msgNode, errorText(err));
      if (isAuthError(err)) {
        showAuthProblem(err);
      } else if (err instanceof ApiError && (err.status === 404 || err.status === 409)) {
        refreshData().catch(() => {});
      }
    } finally {
      buttons.forEach((b) => { b.disabled = false; });
    }
  }

  /** Read a whole number from a number input, using its min/max attributes as the allowed range. */
  function readIntField(input, label) {
    const raw = input.value.trim();
    const min = Number(input.min);
    const max = Number(input.max);
    const rangeError = label + ' must be a whole number between ' + min + ' and ' + max + '.';
    if (input.validity.badInput || !/^\d+$/.test(raw)) return { error: rangeError };
    const value = Number(raw);
    if (value < min || value > max) return { error: rangeError };
    return { value: value };
  }

  function ensureArray(data, what) {
    if (!Array.isArray(data)) throw new ApiError('The server sent an unexpected ' + what + ' list.', 200);
    return data;
  }

  // ---------- Admin login (US-29) ----------
  // The page loads its data only after the admin login (or this computer when no login
  // is configured). The browser shows its own login prompt on a 401 and then re-sends
  // the login with every later API request.

  function isAuthError(err) {
    return err instanceof ApiError && (err.status === 401 || err.status === 403);
  }

  /** Show the login notice for a failed check or change; the page stays usable read-only. */
  function showAuthProblem(err) {
    let text;
    if (isAuthError(err) && err.status === 401) {
      text = errorText(err) + ' Click "Log in" to enter the admin user name and password.';
      dom.authRetry.textContent = 'Log in';
    } else if (isAuthError(err)) {
      text = errorText(err);
      dom.authRetry.textContent = 'Check again';
    } else {
      text = 'Could not check the admin login: ' + errorText(err);
      dom.authRetry.textContent = 'Try again';
    }
    dom.authText.textContent = text;
    dom.authBanner.hidden = false;
  }

  function hideAuthProblem() {
    dom.authBanner.hidden = true;
    dom.authText.textContent = '';
  }

  /** Ask the API whether changes are allowed; a 401 makes the browser show its login prompt. */
  async function checkAuth() {
    dom.authRetry.disabled = true;
    try {
      await api('auth.php');
      hideAuthProblem();
      return true;
    } catch (err) {
      showAuthProblem(err);
      return false;
    } finally {
      dom.authRetry.disabled = false;
    }
  }

  /** Log in again from the banner; once it works, load the data that was held back. */
  async function onAuthRetry() {
    if (await checkAuth()) {
      loadSettings();
      loadReports();
      loadAllRuns();
      loadLogs();
      await loadData();
    }
  }

  // ---------- Data loading ----------

  /** Reload point values, categories and questions, then re-render every data panel. */
  async function refreshData() {
    const results = await Promise.all([api('points.php'), api('categories.php'), api('questions.php')]);
    state.points = ensureArray(results[0], 'point value');
    state.categories = ensureArray(results[1], 'category');
    state.questions = ensureArray(results[2], 'question');
    syncEditingQuestion();
    if (state.renamingId !== null && !findCategory(state.renamingId)) state.renamingId = null;
    clearMessage(dom.globalMsg);
    renderAll();
    // Reports load on their own; once listed, redraw them so their Arabic category names (FU-56) follow.
    if (state.reports.length) renderReports();
  }

  function renderAll() {
    renderPoints();
    renderCategories();
    renderQuestionSelects();
    renderQuestions();
  }

  function findCategory(id) {
    return state.categories.find((c) => c.id === id) || null;
  }

  /** The Arabic name of a listed category, or '' (none set, or the category list is not loaded yet). */
  function arabicNameOf(categoryId) {
    const c = findCategory(categoryId);
    return c && c.name_ar ? c.name_ar : '';
  }

  /** Right-to-left span with a category's Arabic name, for the Questions and Reports lists (FU-56). */
  function arabicNameSpan(nameAr) {
    return h('span', { className: 'cat-ar', dir: 'rtl', lang: 'ar', text: nameAr });
  }

  // ---------- Settings (US-18) ----------

  /** unslop: body.unslop switches the Admin page to the new design. The last value is remembered on this
      device so the page opens in the right design before the settings arrive. */
  function applyAdminDesign(on) {
    document.body.classList.toggle('unslop', on);
    try { localStorage.setItem('admin_unslop', on ? '1' : '0'); } catch (e) { /* storage blocked: no early apply */ }
  }
  try { document.body.classList.toggle('unslop', localStorage.getItem('admin_unslop') === '1'); } catch (e) { /* see above */ }

  function fillSettings(settings) {
    state.settings = settings;
    dom.settingCategories.value = settings.categories_per_game === null ? '' : String(settings.categories_per_game);
    dom.settingTimer.value = settings.timer_seconds === null ? '' : String(settings.timer_seconds);
    dom.settingBannerEnabled.checked = settings.banner_enabled === 1;
    dom.settingStartHidden.checked = settings.start_game_hidden === 1;
    dom.settingHelpersEnabled.checked = settings.helpers_enabled !== 0; // a missing row means on
    dom.settingPhoneHelpers.checked = settings.phone_helpers_enabled === 1; // US-64: a missing row means off
    dom.settingFinalRound.checked = settings.final_round_enabled === 1; // US-44: a missing row means off
    dom.settingDaily.checked = settings.daily_enabled !== 0; // D-74: a missing row means on
    dom.settingCrossword.checked = settings.crossword_enabled === 1; // US-58: a missing row means off
    dom.settingSpeed.checked = settings.speed_enabled === 1; // US-59: a missing row means off
    dom.settingDeadOrbit.checked = settings.dead_orbit_enabled === 1; // US-76: a missing row means off
    dom.settingParty.checked = settings.party_enabled === 1; // US-72: a missing row means off
    dom.settingBannerText.value = typeof settings.banner_text === 'string' ? settings.banner_text : BANNER_DEFAULT;
    dom.settingAdsEnabled.checked = settings.ads_enabled === 1; // a missing row means off
    // CHRISTMAS (US-55): a missing row means off / empty greeting
    dom.settingChristmasTheme.checked = settings.christmas_theme === 1;
    dom.settingAdminUnslop.checked = settings.admin_unslop === 1; // unslop: a missing row means the old UI
    applyAdminDesign(settings.admin_unslop === 1);
    dom.settingChristmasText.value = typeof settings.christmas_banner_text === 'string' ? settings.christmas_banner_text : '';
    fillRamadan(settings); // RAMADAN (US-67, D-85)
    dom.settingAdsClient.value = typeof settings.ads_client === 'string' ? settings.ads_client : '';
    dom.settingAdsSlot.value = typeof settings.ads_slot === 'string' ? settings.ads_slot : '';
    state.tournamentPoints = parsePointList(settings.tournament_points); // US-61: "" or missing = none ticked
    renderTournamentPoints();
    setBotAccuracy(settings.bot_accuracy); // US-63
    renderCategorySummary();
  }

  /** US-63 (D-79): the slider shows the API's right tickets (0..10) as 0..100%; anything else is 30%. */
  function setBotAccuracy(tickets) {
    const valid = Number.isInteger(tickets) && tickets >= 0 && tickets <= BOT_TICKETS;
    dom.settingBotAccuracy.value = String((valid ? tickets : BOT_TICKETS_DEFAULT) * 10);
    renderBotAccuracy();
  }

  /** The slider's right tickets (0..10). */
  function botAccuracyTickets() {
    return Math.round(Number(dom.settingBotAccuracy.value) / 10);
  }

  /** Live "70%" and "Out of 10 answers: 7 right, 2 wrong, 1 I don't know." (wrong gets the larger half). */
  function renderBotAccuracy() {
    const right = botAccuracyTickets();
    const wrong = Math.ceil((BOT_TICKETS - right) / 2);
    const percent = right * 10 + '%';
    dom.settingBotAccuracyOut.textContent = percent;
    dom.settingBotAccuracy.setAttribute('aria-valuetext', percent);
    dom.settingBotAccuracyHint.textContent = 'Out of 10 answers: ' + right + ' right, ' + wrong + ' wrong, ' +
      (BOT_TICKETS - right - wrong) + " I don't know.";
  }

  /** US-63 (D-79): "Save bot accuracy" saves only bot_accuracy (right tickets out of 10). */
  function onBotAccuracySubmit(event) {
    event.preventDefault();
    const submit = dom.botAccuracyForm.querySelector('button[type="submit"]');
    runAction(dom.botAccuracyMsg, [submit], async () => {
      const saved = await api('settings.php', 'PUT', { bot_accuracy: botAccuracyTickets() });
      state.settings = saved;
      setBotAccuracy(saved.bot_accuracy);
      showSuccess(dom.botAccuracyMsg, 'Mokh Bot accuracy saved: ' + dom.settingBotAccuracyOut.textContent +
        '. New tournament matches and AI Roulette games use it.');
    });
  }

  /** US-61: "200,400,500" -> [200, 400, 500]; anything else is skipped. */
  function parsePointList(text) {
    if (typeof text !== 'string') return [];
    return text.split(',').map((part) => Number(part.trim())).filter((n) => Number.isInteger(n) && n > 0);
  }

  /**
   * US-61 (D-77 aa): one checkbox per point value for the tournament board. A disabled value can be
   * ticked (it is used again once enabled). The ticks are kept across a re-render of the point values.
   */
  function renderTournamentPoints() {
    const list = dom.settingTournamentList;
    clear(list);
    if (!state.points.length) {
      list.appendChild(h('p', { className: 'hint', text: 'No point values yet.' }));
      return;
    }
    state.points.forEach((p) => {
      const input = h('input', { type: 'checkbox', value: String(p.points) });
      input.checked = state.tournamentPoints.indexOf(p.points) !== -1;
      input.addEventListener('change', () => {
        state.tournamentPoints = state.tournamentPoints.filter((n) => n !== p.points);
        if (input.checked) state.tournamentPoints.push(p.points);
      });
      list.appendChild(h('label', { className: 'check-label' + (p.enabled ? '' : ' is-disabled') }, [
        input,
        h('span', { text: String(p.points) + (p.enabled ? '' : ' (disabled)') }),
      ]));
    });
  }

  /** The ticked values that still exist, ascending, as the API's comma list ("" = none). */
  function tournamentPointsValue() {
    return state.points.map((p) => p.points).filter((n) => state.tournamentPoints.indexOf(n) !== -1).join(',');
  }

  /** US-61 (D-77 aa): "Save tournament board" under Point values saves only tournament_points. */
  function onTournamentPointsSubmit(event) {
    event.preventDefault();
    const submit = dom.tournamentPointsForm.querySelector('button[type="submit"]');
    runAction(dom.tournamentPointsMsg, [submit], async () => {
      const saved = await api('settings.php', 'PUT', { tournament_points: tournamentPointsValue() });
      state.settings = saved;
      state.tournamentPoints = parsePointList(saved.tournament_points);
      renderTournamentPoints();
      showSuccess(dom.tournamentPointsMsg, saved.tournament_points
        ? 'Tournament board saved: ' + saved.tournament_points.split(',').join(', ') + '.'
        : 'Tournament board saved: none ticked, so matches use the 3 lowest enabled values.');
    });
  }

  async function loadSettings() {
    try {
      fillSettings(await api('settings.php'));
    } catch (err) {
      showError(dom.settingsMsg, 'Could not load settings: ' + errorText(err));
    }
  }

  function onSettingsSubmit(event) {
    event.preventDefault();
    clearMessage(dom.settingsMsg);
    const perGame = readIntField(dom.settingCategories, 'Max categories per game');
    const timer = readIntField(dom.settingTimer, 'Timer');
    const bannerText = dom.settingBannerText.value.trim();
    let bannerError = '';
    if (!bannerText) bannerError = 'Banner text is required.';
    // Array.from counts characters like the server does (an emoji is one, not two)
    else if (Array.from(bannerText).length > BANNER_MAX) bannerError = 'Banner text must be at most ' + BANNER_MAX + ' characters.';
    const adsEnabled = dom.settingAdsEnabled.checked;
    const adsClient = dom.settingAdsClient.value.trim();
    const adsSlot = dom.settingAdsSlot.value.trim();
    let adsError = '';
    if (!ADS_CLIENT_PATTERN.test(adsClient)) adsError = 'The publisher ID must look like ca-pub-1234567890123456.';
    else if (!ADS_SLOT_PATTERN.test(adsSlot)) adsError = 'The ad unit slot ID must be digits only.';
    else if (adsEnabled && (!adsClient || !adsSlot)) adsError = 'To show ads, enter the publisher ID and the ad unit slot ID.';
    const errors = [perGame.error, timer.error, bannerError, adsError].filter(Boolean);
    if (errors.length) {
      showError(dom.settingsMsg, errors.join('\n'));
      return;
    }
    const submit = dom.settingsForm.querySelector('button[type="submit"]');
    runAction(dom.settingsMsg, [submit], async () => {
      const saved = await api('settings.php', 'PUT', {
        categories_per_game: perGame.value,
        timer_seconds: timer.value,
        banner_enabled: dom.settingBannerEnabled.checked ? 1 : 0,
        banner_text: bannerText,
        start_game_hidden: dom.settingStartHidden.checked ? 1 : 0,
        helpers_enabled: dom.settingHelpersEnabled.checked ? 1 : 0,
        phone_helpers_enabled: dom.settingPhoneHelpers.checked ? 1 : 0, // US-64
        final_round_enabled: dom.settingFinalRound.checked ? 1 : 0,
        daily_enabled: dom.settingDaily.checked ? 1 : 0, // D-74
        crossword_enabled: dom.settingCrossword.checked ? 1 : 0, // US-58
        speed_enabled: dom.settingSpeed.checked ? 1 : 0, // US-59
        party_enabled: dom.settingParty.checked ? 1 : 0, // US-72
        ads_enabled: adsEnabled ? 1 : 0,
        ads_client: adsClient,
        ads_slot: adsSlot,
      });
      fillSettings(saved);
      showSuccess(dom.settingsMsg, 'Settings saved.');
    });
  }

  // RAMADAN (US-67, D-85): a missing row means off / empty text
  function fillRamadan(settings) {
    const text = (name) => (typeof settings[name] === 'string' ? settings[name] : '');
    dom.settingRamadanTheme.checked = settings.ramadan_theme === 1;
    dom.settingRamadanText.value = text('ramadan_banner_text');
    dom.settingRamadanCity.value = text('ramadan_city');
    dom.settingRamadanCountry.value = text('ramadan_country');
  }

  /** Feature toggles panel: saves only the Admin design, Dead Orbit, Christmas and Ramadan theme settings. */
  function onTogglesSubmit(event) {
    event.preventDefault();
    clearMessage(dom.togglesMsg);
    // CHRISTMAS (US-55): the greeting may be empty (the game then shows its built-in one)
    const christmasText = dom.settingChristmasText.value.trim();
    if (Array.from(christmasText).length > BANNER_MAX) {
      showError(dom.togglesMsg, 'Christmas greeting must be at most ' + BANNER_MAX + ' characters.');
      return;
    }
    // RAMADAN (US-67, D-85): same limits as api/settings.php (greeting 150, city and country 60)
    const ramadanText = dom.settingRamadanText.value.trim();
    const ramadanCity = dom.settingRamadanCity.value.trim();
    const ramadanCountry = dom.settingRamadanCountry.value.trim();
    if (Array.from(ramadanText).length > BANNER_MAX) {
      showError(dom.togglesMsg, 'Ramadan greeting must be at most ' + BANNER_MAX + ' characters.');
      return;
    }
    if (Array.from(ramadanCity).length > 60 || Array.from(ramadanCountry).length > 60) {
      showError(dom.togglesMsg, 'Iftar city and country must be at most 60 characters.');
      return;
    }
    const submit = dom.togglesForm.querySelector('button[type="submit"]');
    runAction(dom.togglesMsg, [submit], async () => {
      const saved = await api('settings.php', 'PUT', {
        admin_unslop: dom.settingAdminUnslop.checked ? 1 : 0,
        dead_orbit_enabled: dom.settingDeadOrbit.checked ? 1 : 0, // US-76
        christmas_theme: dom.settingChristmasTheme.checked ? 1 : 0, // CHRISTMAS (US-55)
        christmas_banner_text: christmasText, // CHRISTMAS (US-55)
        ramadan_theme: dom.settingRamadanTheme.checked ? 1 : 0, // RAMADAN (US-67, D-85)
        ramadan_banner_text: ramadanText, // RAMADAN (US-67, D-85)
        ramadan_city: ramadanCity, // RAMADAN (US-67, D-85)
        ramadan_country: ramadanCountry, // RAMADAN (US-67, D-85)
      });
      state.settings = saved;
      dom.settingAdminUnslop.checked = saved.admin_unslop === 1;
      applyAdminDesign(saved.admin_unslop === 1);
      dom.settingDeadOrbit.checked = saved.dead_orbit_enabled === 1; // US-76
      dom.settingChristmasTheme.checked = saved.christmas_theme === 1;
      dom.settingChristmasText.value = saved.christmas_banner_text;
      fillRamadan(saved); // RAMADAN (US-67, D-85)
      showSuccess(dom.togglesMsg, 'Feature toggles saved.');
    });
  }

  // ---------- Point values (US-19) ----------

  function renderPoints() {
    renderTournamentPoints(); // US-61: the tournament board ticks follow the point values
    clear(dom.pointsList);
    if (!state.points.length) {
      dom.pointsList.appendChild(h('li', { className: 'hint', text: 'No point values yet. Add one to build the board.' }));
      return;
    }
    state.points.forEach((p) => {
      const meta = plural(p.question_count, 'question') + (p.enabled ? '' : ' - disabled, not on the board');
      dom.pointsList.appendChild(h('li', { className: p.enabled ? '' : 'is-disabled' }, [
        h('span', { className: 'point-label', text: String(p.points) }),
        h('span', { className: 'item-meta', text: meta }),
        h('button', {
          type: 'button',
          className: 'btn btn-small',
          text: p.enabled ? 'Disable' : 'Enable',
          'aria-label': (p.enabled ? 'Disable' : 'Enable') + ' point value ' + p.points,
          onclick: () => togglePoint(p),
        }),
        h('button', {
          type: 'button',
          className: 'btn btn-small btn-danger',
          text: 'Delete',
          'aria-label': 'Delete point value ' + p.points,
          onclick: () => deletePoint(p),
        }),
      ]));
    });
  }

  function onPointSubmit(event) {
    event.preventDefault();
    clearMessage(dom.pointsMsg);
    const parsed = readIntField(dom.pointNew, 'Point value');
    if (parsed.error) {
      showError(dom.pointsMsg, parsed.error);
      return;
    }
    const submit = dom.pointsForm.querySelector('button[type="submit"]');
    runAction(dom.pointsMsg, [submit], async () => {
      await api('points.php', 'POST', { points: parsed.value });
      dom.pointNew.value = '';
      await refreshData();
      showSuccess(dom.pointsMsg, 'Point value ' + parsed.value + ' added. Categories need at least one ' +
        parsed.value + ' question to stay playable.');
    });
  }

  /** Show or hide a value on the board; its questions are kept either way. */
  function togglePoint(p) {
    const enable = !p.enabled;
    runAction(dom.pointsMsg, [], async () => {
      await api('points.php?id=' + encodeURIComponent(p.id), 'PUT', { enabled: enable });
      await refreshData();
      showSuccess(dom.pointsMsg, enable
        ? 'Point value ' + p.points + ' enabled. It is back on the board for the next game.'
        : 'Point value ' + p.points + ' disabled. The next game\'s board leaves it out; its questions are kept.');
    });
  }

  function deletePoint(p) {
    if (!window.confirm('Delete point value ' + p.points + '?')) return;
    runAction(dom.pointsMsg, [], async () => {
      await api('points.php?id=' + encodeURIComponent(p.id), 'DELETE');
      await refreshData();
      showSuccess(dom.pointsMsg, 'Point value ' + p.points + ' deleted.');
    });
  }

  // ---------- Categories (US-20) ----------

  /** Enabled point values: the board rows. Disabled values are not needed to play. */
  function enabledPoints() {
    return state.points.filter((p) => p.enabled);
  }

  /** Enabled point values (ascending) that have no question in the category yet. */
  function missingPoints(categoryId) {
    const used = {};
    state.questions.forEach((q) => {
      if (q.category_id === categoryId) used[q.points] = true;
    });
    return enabledPoints().map((p) => p.points).filter((p) => !used[p]);
  }

  function isPlayable(category) {
    return enabledPoints().length > 0 && missingPoints(category.id).length === 0;
  }

  function renderCategorySummary() {
    const total = state.categories.length;
    const playable = state.categories.filter(isPlayable).length;
    let text = playable + ' of ' + plural(total, 'category', 'categories') +
      (total === 1 ? ' is' : ' are') + ' playable (at least one question for every enabled point value).';
    if (state.settings && state.settings.categories_per_game !== null) {
      text += ' A game can use up to ' + state.settings.categories_per_game + '.';
    }
    dom.categoriesSummary.textContent = text;
  }

  /** Render the category table; returns the inline rename input if a rename is in progress. */
  function renderCategories() {
    renderCategorySummary();
    clear(dom.categoriesBody);
    if (!state.categories.length) {
      dom.categoriesBody.appendChild(h('tr', {}, [
        h('td', { className: 'empty-row', colSpan: 5, text: 'No categories yet.' }),
      ]));
      return null;
    }
    let renameInput = null;
    state.categories.forEach((c) => {
      if (c.id === state.renamingId) {
        const row = renameRow(c);
        renameInput = row.input;
        dom.categoriesBody.appendChild(row.tr);
      } else {
        dom.categoriesBody.appendChild(categoryRow(c));
      }
    });
    return renameInput;
  }

  /** Count cell "M questions" and a status badge: "Playable" or "Not playable: missing V1, V2". */
  function categoryCells(c) {
    const missing = missingPoints(c.id);
    let status;
    if (isPlayable(c)) {
      status = h('span', { className: 'badge badge-ok', text: 'Playable' });
    } else if (!enabledPoints().length) {
      status = h('span', { className: 'badge badge-missing', text: 'Not playable: no enabled point values' });
    } else {
      status = h('span', { className: 'badge badge-missing', text: 'Not playable: missing ' + missing.join(', ') });
    }
    return [
      h('td', { className: 'num', text: plural(c.question_count, 'question') }),
      h('td', {}, [status]),
    ];
  }

  /** The Arabic name cell: right to left, or "-" when the category has none. */
  function arabicNameCell(c) {
    return c.name_ar
      ? h('td', { className: 'name-cell', dir: 'rtl', lang: 'ar', text: c.name_ar })
      : h('td', { className: 'name-cell', text: '-' });
  }

  function categoryRow(c) {
    return h('tr', {}, [
      h('td', { className: 'name-cell', text: c.name }),
      arabicNameCell(c),
    ].concat(categoryCells(c), [
      h('td', { className: 'row-actions' }, [
        h('button', {
          type: 'button',
          className: 'btn btn-small',
          text: 'Rename',
          'aria-label': 'Rename category ' + c.name,
          onclick: () => startRename(c),
        }),
        h('button', {
          type: 'button',
          className: 'btn btn-small btn-danger',
          text: 'Delete',
          'aria-label': 'Delete category ' + c.name,
          onclick: () => deleteCategory(c),
        }),
      ]),
    ]));
  }

  function renameRow(c) {
    const input = h('input', {
      type: 'text',
      className: 'rename-input',
      value: state.renameDraft,
      maxLength: 100,
      'aria-label': 'New name for category ' + c.name,
    });
    const inputAr = h('input', {
      type: 'text',
      className: 'rename-input',
      value: state.renameDraftAr,
      maxLength: 100,
      dir: 'rtl',
      lang: 'ar',
      autocomplete: 'off',
      placeholder: 'Arabic name (optional)',
      'aria-label': 'Arabic name for category ' + c.name + ' (optional)',
    });
    const save = h('button', { type: 'button', className: 'btn btn-small btn-primary', text: 'Save' });
    const cancel = h('button', { type: 'button', className: 'btn btn-small', text: 'Cancel', onclick: cancelRename });
    save.onclick = () => saveRename(c, input, inputAr, save);
    input.addEventListener('input', () => { state.renameDraft = input.value; });
    inputAr.addEventListener('input', () => { state.renameDraftAr = inputAr.value; });
    [input, inputAr].forEach((field) => field.addEventListener('keydown', (event) => {
      if (event.key === 'Enter') {
        event.preventDefault();
        saveRename(c, input, inputAr, save);
      } else if (event.key === 'Escape') {
        cancelRename();
      }
    }));
    const tr = h('tr', { className: 'is-editing' }, [
      h('td', { className: 'name-cell' }, [input]),
      h('td', { className: 'name-cell' }, [inputAr]),
    ].concat(categoryCells(c), [
      h('td', { className: 'row-actions' }, [save, cancel]),
    ]));
    return { tr: tr, input: input };
  }

  function startRename(c) {
    clearMessage(dom.categoriesMsg);
    state.renamingId = c.id;
    state.renameDraft = c.name;
    state.renameDraftAr = c.name_ar || '';
    const input = renderCategories();
    if (input) {
      input.focus();
      input.select();
    }
  }

  function cancelRename() {
    state.renamingId = null;
    clearMessage(dom.categoriesMsg);
    renderCategories();
  }

  /** Save the rename row: the English name (required) and the optional Arabic name. */
  function saveRename(c, input, inputAr, saveButton) {
    const name = input.value.trim();
    const nameAr = inputAr.value.trim();
    if (!name) {
      showError(dom.categoriesMsg, 'Category name is required.');
      input.focus();
      return;
    }
    const renamed = name !== c.name;
    if (!renamed && nameAr === (c.name_ar || '')) {
      cancelRename();
      return;
    }
    runAction(dom.categoriesMsg, [saveButton], async () => {
      await api('categories.php?id=' + encodeURIComponent(c.id), 'PUT', { name: name, name_ar: nameAr });
      state.renamingId = null;
      await refreshData();
      showSuccess(dom.categoriesMsg, renamed
        ? 'Category renamed to "' + name + '".'
        : 'Arabic name of "' + name + '" saved.');
    });
  }

  function onCategorySubmit(event) {
    event.preventDefault();
    clearMessage(dom.categoriesMsg);
    const name = dom.categoryNew.value.trim();
    if (!name) {
      showError(dom.categoriesMsg, 'Category name is required.');
      return;
    }
    const submit = dom.categoryForm.querySelector('button[type="submit"]');
    runAction(dom.categoriesMsg, [submit], async () => {
      await api('categories.php', 'POST', { name: name, name_ar: dom.categoryNewAr.value.trim() });
      dom.categoryNew.value = '';
      dom.categoryNewAr.value = '';
      await refreshData();
      showSuccess(dom.categoriesMsg, 'Category "' + name + '" added.');
    });
  }

  function deleteCategory(c) {
    const warning = c.question_count > 0
      ? 'Delete category "' + c.name + '"?\n\nIts ' + plural(c.question_count, 'question') +
        ' will also be deleted. This cannot be undone.'
      : 'Delete category "' + c.name + '"?';
    if (!window.confirm(warning)) return;
    runAction(dom.categoriesMsg, [], async () => {
      await api('categories.php?id=' + encodeURIComponent(c.id), 'DELETE');
      await refreshData();
      loadReports(); // its questions' reports were deleted with them
      showSuccess(dom.categoriesMsg, 'Category "' + c.name + '" deleted.');
    });
  }

  // ---------- Questions (US-21) ----------

  /** Keep the edited question in sync after a reload; leave edit mode if it was deleted. */
  function syncEditingQuestion() {
    if (!state.editing) return;
    const fresh = state.questions.find((q) => q.id === state.editing.id);
    if (fresh) {
      state.editing = fresh;
    } else {
      resetQuestionForm();
    }
  }

  function fillCategoryOptions(select, firstLabel) {
    const previous = select.value;
    clear(select);
    select.appendChild(h('option', { value: '', text: firstLabel }));
    state.categories.forEach((c) => {
      select.appendChild(h('option', { value: String(c.id), text: c.name }));
    });
    select.value = findCategory(Number(previous)) ? previous : '';
  }

  /** All point values (no free-slot filtering: a value may hold several questions). */
  function fillPointOptions() {
    const previous = dom.qPoints.value;
    clear(dom.qPoints);
    const firstLabel = state.points.length ? 'Choose points' : 'Add a point value first';
    dom.qPoints.appendChild(h('option', { value: '', text: firstLabel }));
    state.points.forEach((p) => {
      // Disabled values still take questions; they are just not on the board.
      const text = String(p.points) + (p.enabled ? '' : ' (disabled)');
      dom.qPoints.appendChild(h('option', { value: String(p.points), text: text }));
    });
    dom.qPoints.value = state.points.some((p) => String(p.points) === previous) ? previous : '';
  }

  /** Points filter of the question list: "All points" plus every point value. */
  function fillPointFilterOptions() {
    const previous = dom.qPointsFilter.value;
    clear(dom.qPointsFilter);
    dom.qPointsFilter.appendChild(h('option', { value: '', text: 'All points' }));
    state.points.forEach((p) => {
      dom.qPointsFilter.appendChild(h('option', { value: String(p.points), text: String(p.points) }));
    });
    dom.qPointsFilter.value = state.points.some((p) => String(p.points) === previous) ? previous : '';
  }

  function renderQuestionSelects() {
    fillCategoryOptions(dom.qFilter, 'All categories');
    fillPointFilterOptions();
    fillCategoryOptions(dom.qCategory, 'Choose a category');
    fillPointOptions();
    // On the first load show one category at one point value (e.g. "AI - 100"), not the whole bank.
    // Later reloads (after a save or delete) keep whatever the admin picked.
    if (!state.filtersDefaulted && state.categories.length && state.points.length) {
      state.filtersDefaulted = true;
      dom.qFilter.value = String(state.categories[0].id);
      dom.qPointsFilter.value = String(state.points[0].points);
      preselectFormFromFilters();
    }
  }

  function renderQuestions() {
    const filterId = Number(dom.qFilter.value);
    const filterPoints = Number(dom.qPointsFilter.value);
    const rows = sortedByStats(state.questions.filter((q) =>
      (!filterId || q.category_id === filterId) && (!filterPoints || q.points === filterPoints)));
    const bands = valueBands();
    dom.qCount.textContent = 'Showing ' + rows.length + ' of ' + state.questions.length;
    renderStatsHint(bands);
    clearStatsResetSuccess();
    renderSortButtons();
    clear(dom.questionsBody);
    if (!rows.length) {
      const text = filterId || filterPoints ? 'No questions match this filter.' : 'No questions yet.';
      dom.questionsBody.appendChild(h('tr', {}, [
        h('td', { className: 'empty-row', colSpan: 10, text: text }),
      ]));
      return;
    }
    rows.forEach((q) => {
      const isEditing = state.editing !== null && state.editing.id === q.id;
      const label = '"' + shortText(q.question) + '" (' + q.category_name + ' - ' + q.points + ')';
      const nameAr = arabicNameOf(q.category_id);
      dom.questionsBody.appendChild(h('tr', { className: isEditing ? 'is-editing' : '' }, [
        h('td', { className: 'name-cell' }, [
          document.createTextNode(q.category_name),
          nameAr ? arabicNameSpan(nameAr) : null,
        ]),
        h('td', { className: 'num', text: String(q.points) }),
        h('td', { className: 'text-cell card-wide', text: q.question }),
        h('td', { className: 'text-cell card-wide', text: q.answer }),
        h('td', { className: 'text-cell col-extra', text: q.question_ar ? 'Yes' : '-' }),
        h('td', { className: 'text-cell col-extra', text: q.image ? 'Yes' : '-' }),
        h('td', { className: 'text-cell col-extra', text: choicesLabel(q) }),
        attemptsCell(q),
        percentCell(q, bands),
        h('td', { className: 'row-actions' }, [
          h('button', {
            type: 'button',
            className: 'btn btn-small',
            text: 'Edit',
            'aria-label': 'Edit question ' + label,
            onclick: () => startEdit(q),
          }),
          h('button', {
            type: 'button',
            className: 'btn btn-small btn-danger',
            text: 'Delete',
            'aria-label': 'Delete question ' + label,
            onclick: () => deleteQuestion(q),
          }),
        ]),
      ]));
    });
    labelCells(dom.questionsBody);
  }

  /** FU-44: show or hide the Arabic, Picture? and Choices columns (the button is shown only above 800px, up to 1365px, FU-61). */
  function onColsToggle() {
    const show = dom.qColsToggle.getAttribute('aria-pressed') !== 'true';
    dom.qColsToggle.setAttribute('aria-pressed', String(show));
    dom.qColsToggle.textContent = (show ? 'Hide' : 'Show') + ' Arabic, Picture and Choices columns';
    dom.qTable.classList.toggle('show-extra', show);
  }

  // ---------- Difficulty stats (US-47, D-55) ----------

  /**
   * The "Check value" band of each enabled point value, keyed by points: { low, high } in % correct.
   * Rank r (1 = smallest) of n enabled values: centre = round(BAND_TOP - BAND_SPREAD * (r - 1) / (n - 1)),
   * the middle of that range when n = 1; band = centre +/- BAND_HALF_WIDTH within 0-100, ends included.
   * Disabled values have no rank, so no band (D-55 c). Follows the point values loaded with the page.
   */
  function valueBands() {
    const values = enabledPoints().map((p) => p.points).sort((a, b) => a - b);
    const bands = {};
    values.forEach((points, i) => {
      const centre = values.length === 1
        ? Math.round(BAND_TOP - BAND_SPREAD / 2)
        : Math.round(BAND_TOP - BAND_SPREAD * i / (values.length - 1));
      bands[points] = { low: Math.max(0, centre - BAND_HALF_WIDTH), high: Math.min(100, centre + BAND_HALF_WIDTH) };
    });
    return bands;
  }

  function bandText(band) {
    return band.low + EN_DASH + band.high + '%';
  }

  /**
   * The question has its stats fields. They are null without the question_stats table, and missing
   * (undefined) when an older api/questions.php answers (seen live during a deploy): both show "-".
   */
  function hasStats(q) {
    return q.attempts != null && !!q.stats;
  }

  /** Some question has no stats fields: the table is missing (or the API is older), see hasStats(). */
  function statsMissing() {
    return state.questions.some((q) => !hasStats(q));
  }

  /** D-55 b: marked from MIN_ATTEMPTS attempts when the shown whole % is outside its value's band. */
  function needsCheck(q, bands) {
    const band = bands[q.points];
    return !!band && hasStats(q) && q.attempts >= MIN_ATTEMPTS && q.percent_correct != null &&
      (q.percent_correct < band.low || q.percent_correct > band.high);
  }

  /** D-55 j: "Check value: 20+ attempts and % correct outside 100: 60–100% · 200: 50–90% · …". */
  function renderStatsHint(bands) {
    const values = Object.keys(bands).map(Number).sort((a, b) => a - b);
    dom.qStatsRow.hidden = !state.points.length; // nothing loaded yet (or no point values at all)
    clear(dom.qStatsHint);
    if (values.length) {
      // Each "200: 50–90%" is a no-wrap span, so a line never breaks inside a band.
      const parts = [document.createTextNode('Check value: ' + MIN_ATTEMPTS + '+ attempts and % correct outside ')];
      values.forEach((p, i) => {
        if (i) parts.push(document.createTextNode(' ' + MIDDOT + ' '));
        parts.push(h('span', { className: 'band', text: p + ': ' + bandText(bands[p]) }));
      });
      parts.push(document.createTextNode('. Attempts and % correct come from board and Streak games.'));
      parts.forEach((node) => dom.qStatsHint.appendChild(node));
    } else {
      dom.qStatsHint.textContent = 'Check value: no point value is enabled, so no question is marked.';
    }
    // Without the question_stats table the list still loads; only the stats are missing (FU-19 rule).
    if (statsMissing()) {
      showMessage(dom.qStatsMsg, 'Attempts and % correct are not set up on this database yet: run sql/migrate-add-question-stats.sql.', 'warning');
    } else {
      clearMessage(dom.qStatsMsg);
    }
    renderStatsReset();
  }

  /**
   * "Reset all stats": hidden while the stats are missing (the "-" / migration-note state), disabled
   * with a tooltip when no question has any attempts, and while a reset is running.
   */
  function renderStatsReset() {
    const button = dom.qStatsReset;
    button.hidden = statsMissing();
    const nothing = !state.questions.some((q) => hasStats(q) && q.attempts > 0);
    button.disabled = nothing || state.statsResetting;
    if (nothing) {
      button.title = STATS_RESET_EMPTY;
    } else {
      button.removeAttribute('title');
    }
  }

  /**
   * BUG-CR-01: "Stats reset: …" only confirms the reset just done, so the next render of the list
   * (reload, add, edit, delete, filter or sort) clears it. An error stays until the next reset.
   */
  function clearStatsResetSuccess() {
    if (dom.qStatsResetMsg.classList.contains('msg-success')) clearMessage(dom.qStatsResetMsg);
  }

  /** Confirm (D-18), then empty question_stats and reload the list; the button is off while it runs. */
  async function onStatsResetClick() {
    if (state.statsResetting || !window.confirm(STATS_RESET_PROMPT)) return;
    state.statsResetting = true;
    renderStatsReset();
    await runAction(dom.qStatsResetMsg, [], async () => {
      const result = await api('question-stats.php', 'DELETE');
      await refreshData();
      showSuccess(dom.qStatsResetMsg, typeof result.deleted === 'number'
        ? 'Stats reset: ' + plural(result.deleted, 'question') + ' cleared.'
        : 'Stats reset.');
    });
    state.statsResetting = false;
    renderStatsReset();
  }

  /** Attempts, with the four outcomes in the tooltip ("12 correct · 5 wrong · 2 nobody · 1 time's up"). */
  function attemptsCell(q) {
    if (!hasStats(q)) return h('td', { className: 'num hint', text: '-' });
    const s = q.stats;
    const detail = [s.correct + ' correct', s.wrong + ' wrong', s.nobody + ' nobody', s.timeout + " time's up"]
      .join(' ' + MIDDOT + ' ');
    return h('td', { className: 'num', text: String(q.attempts), title: detail });
  }

  /** % correct ("-" with no attempts) and the "Check value" mark, its tooltip naming the band. */
  function percentCell(q, bands) {
    if (!hasStats(q) || q.percent_correct == null) return h('td', { className: 'num hint', text: '-' });
    const children = [h('span', { text: q.percent_correct + '%' })];
    if (needsCheck(q, bands)) {
      const tip = 'Expected ' + bandText(bands[q.points]) + ' for ' + q.points;
      children.push(h('span', { className: 'badge badge-check', text: 'Check value', title: tip }));
      children.push(h('span', { className: 'visually-hidden', text: ' (' + tip + ')' }));
    }
    return h('td', { className: 'num stats-cell' }, children);
  }

  /** The rows in the chosen stats order; no attempts always last; equal values keep the list order. */
  function sortedByStats(rows) {
    const sort = state.statsSort;
    if (!sort) return rows;
    const field = sort.key === 'attempts' ? 'attempts' : 'percent_correct';
    const sign = sort.dir === 'ascending' ? 1 : -1;
    const noValue = (q) => !hasStats(q) || q[field] == null || (field === 'attempts' && q.attempts === 0);
    return rows.slice().sort((a, b) => {
      if (noValue(a) || noValue(b)) return Number(noValue(a)) - Number(noValue(b));
      return sign * (a[field] - b[field]);
    });
  }

  /** Column header state: aria-sort and an arrow on the sorted column. */
  function renderSortButtons() {
    dom.sortButtons.forEach((button) => {
      const key = button.getAttribute('data-sort');
      const active = state.statsSort && state.statsSort.key === key ? state.statsSort.dir : 'none';
      button.parentElement.setAttribute('aria-sort', active);
      button.classList.toggle('is-sorted', active !== 'none');
      button.setAttribute('data-dir', active);
    });
  }

  /** A click on a stats header: its first direction, then the other one, then back to the list order. */
  function onSortClick(event) {
    const key = event.currentTarget.getAttribute('data-sort');
    const first = STATS_SORTS[key];
    const sort = state.statsSort;
    if (!sort || sort.key !== key) {
      state.statsSort = { key: key, dir: first };
    } else if (sort.dir === first) {
      state.statsSort = { key: key, dir: first === 'ascending' ? 'descending' : 'ascending' };
    } else {
      state.statsSort = null;
    }
    renderQuestions();
  }

  /** "Choices" column: whether the "3 choices" helper has its wrong options (US-32), to track the backfill. */
  function choicesLabel(q) {
    if (!q.wrong_1) return '-';
    return q.question_ar && !q.wrong_1_ar ? CHECK + ' (no Arabic)' : CHECK;
  }

  function setFormMode() {
    const editing = state.editing !== null;
    dom.qFormTitle.textContent = editing
      ? 'Edit question (' + state.editing.category_name + ' - ' + state.editing.points + ')'
      : 'Add question';
    dom.qSave.textContent = editing ? 'Save changes' : 'Add question';
    dom.qCancel.hidden = !editing;
    dom.qForm.classList.toggle('editing', editing);
  }

  /** Back to "add" mode with empty text fields (category selection is kept). */
  function resetQuestionForm() {
    state.editing = null;
    dom.qText.value = '';
    dom.qAnswer.value = '';
    dom.qTextAr.value = '';
    dom.qAnswerAr.value = '';
    dom.qImage.value = '';
    dom.qImageCredit.value = '';
    wrongInputs().forEach((input) => { input.value = ''; });
    updateImagePreview();
    setFormMode();
  }

  /** The 4 wrong-option inputs, in the API's field order (WRONG_FIELDS). */
  function wrongInputs() {
    return [dom.qWrong1, dom.qWrong2, dom.qWrong1Ar, dom.qWrong2Ar];
  }

  /** Thumbnail of the image path; hidden while the path is empty or invalid (or fails to load). */
  function updateImagePreview() {
    const path = dom.qImage.value.trim();
    if (path && IMAGE_PATTERN.test(path)) {
      dom.qImagePreview.src = path;
      dom.qImagePreview.hidden = false;
    } else {
      hideImagePreview();
    }
  }

  function hideImagePreview() {
    dom.qImagePreview.hidden = true;
    dom.qImagePreview.removeAttribute('src');
  }

  function focusQuestionForm() {
    dom.qForm.scrollIntoView({ behavior: 'smooth', block: 'start' });
    dom.qText.focus({ preventScroll: true });
  }

  function startEdit(q) {
    clearMessage(dom.questionsMsg);
    state.editing = q;
    dom.qCategory.value = String(q.category_id);
    dom.qPoints.value = String(q.points);
    dom.qText.value = q.question;
    dom.qAnswer.value = q.answer;
    dom.qTextAr.value = q.question_ar || '';
    dom.qAnswerAr.value = q.answer_ar || '';
    dom.qImage.value = q.image || '';
    dom.qImageCredit.value = q.image_credit || '';
    wrongInputs().forEach((input, i) => { input.value = q[WRONG_FIELDS[i]] || ''; });
    updateImagePreview();
    setFormMode();
    renderQuestions();
    focusQuestionForm();
  }

  function cancelEdit() {
    clearMessage(dom.questionsMsg);
    resetQuestionForm();
    renderQuestions();
  }

  function validateQuestionForm() {
    const errors = [];
    const categoryId = Number(dom.qCategory.value);
    const points = Number(dom.qPoints.value);
    if (!categoryId) errors.push('Choose a category.');
    if (!points) errors.push(state.points.length ? 'Choose a point value.' : 'Add a point value first.');
    if (!dom.qText.value.trim()) errors.push('Question is required.');
    if (!dom.qAnswer.value.trim()) errors.push('Answer is required.');
    if (!dom.qTextAr.value.trim() !== !dom.qAnswerAr.value.trim()) {
      errors.push('Fill in both the Arabic question and the Arabic answer, or leave both empty.');
    }
    const image = dom.qImage.value.trim();
    if (image && (image.length > 255 || !IMAGE_PATTERN.test(image))) {
      errors.push('Image path must look like img/questions/flag-japan.svg (lowercase letters, digits and hyphens; .svg, .jpg, .jpeg, .png or .webp), or be empty.');
    }
    const imageCredit = dom.qImageCredit.value.trim();
    if (imageCredit.length > 255) errors.push('Image credit must be at most 255 characters.');
    const wrong = wrongInputs().map((input) => input.value.trim());
    const hasArabic = dom.qTextAr.value.trim() !== '';
    checkWrongOptions(errors, wrong.slice(0, 2), dom.qAnswer.value, 'wrong options', false);
    checkWrongOptions(errors, wrong.slice(2), dom.qAnswerAr.value, 'Arabic wrong options', true);
    if (wrong[2] && !hasArabic) errors.push('Arabic wrong options need the Arabic question and answer.');
    if (wrong[2] && !wrong[0]) errors.push('Fill in the English wrong options too.');
    if (wrong[0] && hasArabic && !wrong[2]) errors.push('This question has an Arabic version: fill in the Arabic wrong options too.');
    const body = {
      category_id: categoryId,
      points: points,
      question: dom.qText.value.trim(),
      answer: dom.qAnswer.value.trim(),
      question_ar: dom.qTextAr.value.trim(),
      answer_ar: dom.qAnswerAr.value.trim(),
      image: image, // '' = no picture
      image_credit: imageCredit, // '' = no caption
    };
    WRONG_FIELDS.forEach((field, i) => { body[field] = wrong[i]; }); // '' = no choices
    return { errors: errors, body: body };
  }

  /** A text as the game shows it as a choice: cut at its first bracket (choice_text() in api/questions.php). */
  function choiceText(text, arabic) {
    const at = text.indexOf(arabic ? '(' : ' (');
    return (at === -1 ? text : text.slice(0, at)).trim() || text.trim();
  }

  /**
   * Same rules as api/questions.php: both or neither, at most 255, different from each other
   * and from the answer, both as typed and as the game shows them.
   */
  function checkWrongOptions(errors, pair, answer, label, arabic) {
    if (!pair[0] && !pair[1]) return;
    if (!pair[0] || !pair[1]) {
      errors.push('Fill in both ' + label + ', or leave both empty.');
      return;
    }
    if (pair.some((text) => text.length > 255)) errors.push('Each of the ' + label + ' must be at most 255 characters.');
    const fold = (text) => text.trim().toLowerCase();
    const shown = (text) => fold(choiceText(text, arabic));
    if (fold(pair[0]) === fold(pair[1]) || shown(pair[0]) === shown(pair[1])) {
      errors.push('The two ' + label + ' must be different.');
    }
    const correct = [fold(answer), shown(answer)];
    if (pair.some((text) => correct.indexOf(fold(text)) !== -1 || correct.indexOf(shown(text)) !== -1)) {
      errors.push('The ' + label + ' must not be the answer itself.');
    }
  }

  function onQuestionSubmit(event) {
    event.preventDefault();
    clearMessage(dom.questionsMsg);
    const form = validateQuestionForm();
    if (form.errors.length) {
      showError(dom.questionsMsg, form.errors.join('\n'));
      return;
    }
    const editing = state.editing;
    const category = findCategory(form.body.category_id);
    const where = (category ? category.name : 'category') + ' - ' + form.body.points;
    runAction(dom.questionsMsg, [dom.qSave, dom.qCancel], async () => {
      if (editing) {
        await api('questions.php?id=' + encodeURIComponent(editing.id), 'PUT', form.body);
      } else {
        await api('questions.php', 'POST', form.body);
      }
      resetQuestionForm();
      await refreshData();
      showSuccess(dom.questionsMsg, (editing ? 'Question updated (' : 'Question added (') + where + ').');
    });
  }

  function deleteQuestion(q) {
    const prompt = 'Delete this ' + q.points + ' question from "' + q.category_name + '"?\n\n' + shortText(q.question);
    if (!window.confirm(prompt)) return;
    runAction(dom.questionsMsg, [], async () => {
      await api('questions.php?id=' + encodeURIComponent(q.id), 'DELETE');
      if (state.editing && state.editing.id === q.id) resetQuestionForm();
      await refreshData();
      loadReports(); // its reports were deleted with it (US-42)
      showSuccess(dom.questionsMsg, 'Question deleted (' + q.category_name + ' - ' + q.points + ').');
    });
  }

  function onFilterChange() {
    renderQuestions();
    preselectFormFromFilters();
  }

  /** In add mode, preselect the filtered category and points in the form for faster entry. */
  function preselectFormFromFilters() {
    if (state.editing) return;
    if (dom.qFilter.value) dom.qCategory.value = dom.qFilter.value;
    if (dom.qPointsFilter.value) dom.qPoints.value = dom.qPointsFilter.value;
  }

  // ---------- Reports (US-42, D-45) ----------
  // Open reports from the game, grouped by question. Loaded on its own, so a database without
  // the question_reports table (migration not run yet) only breaks this panel.

  async function loadReports() {
    dom.reportsReload.disabled = true;
    try {
      state.reports = ensureArray(await api('reports.php?all=1'), 'report');
      renderReports();
    } catch (err) {
      // Only the error: an empty list here would read as "no reports" (BUG-7-01).
      state.reports = [];
      clear(dom.reportsBody);
      dom.reportsCount.textContent = '';
      showError(dom.reportsMsg, 'Could not load the reports: ' + errorText(err));
    } finally {
      dom.reportsReload.disabled = false;
    }
  }

  function onReportsReload() {
    clearMessage(dom.reportsMsg);
    loadReports();
  }

  function reasonLabel(reason) {
    return Object.prototype.hasOwnProperty.call(REPORT_REASONS, reason) ? REPORT_REASONS[reason] : String(reason);
  }

  /** "Geography (جغرافيا) – 300" (+ " – picture") over the question text and its answer; no brackets without an Arabic name. */
  function reportQuestionCell(q) {
    const nameAr = arabicNameOf(q.category_id);
    const rest = ' ' + EN_DASH + ' ' + q.points + (q.image ? ' ' + EN_DASH + ' picture' : '');
    const meta = nameAr
      ? [document.createTextNode(q.category_name + ' ('), arabicNameSpan(nameAr), document.createTextNode(')' + rest)]
      : [document.createTextNode(q.category_name + rest)];
    return h('td', { className: 'text-cell card-wide' }, [
      h('div', { className: 'report-q-meta' }, meta),
      h('div', { text: q.question }),
      h('div', { className: 'hint', text: 'Answer: ' + q.answer }),
    ]);
  }

  /** One line per reason, in the game form's order: "Wrong answer: 2". */
  function reportReasonsCell(group) {
    const items = Object.keys(REPORT_REASONS)
      .concat(Object.keys(group.reasons).filter((r) => !Object.prototype.hasOwnProperty.call(REPORT_REASONS, r)))
      .filter((r) => group.reasons[r] > 0)
      .map((r) => h('li', { text: reasonLabel(r) + ': ' + group.reasons[r] }));
    return h('td', {}, [h('ul', { className: 'cell-list' }, items)]);
  }

  /** The reports that have a note, newest first: "Typo · 2026-11-02 09:45:55" and the note. */
  function reportNotesCell(group) {
    const withNote = group.reports.filter((r) => r.note !== '');
    if (!withNote.length) return h('td', { className: 'hint card-wide', text: '-' });
    return h('td', { className: 'text-cell card-wide' }, [
      h('ul', { className: 'cell-list' }, withNote.map((r) => h('li', {}, [
        h('span', { className: 'hint', text: reasonLabel(r.reason) + ' ' + String.fromCharCode(0x00b7) + ' ' + r.created_at }),
        h('div', { text: r.note, dir: 'auto' }), // an Arabic note reads right to left
      ]))),
    ]);
  }

  function renderReports() {
    clear(dom.reportsBody);
    const total = state.reports.reduce((sum, g) => sum + g.count, 0);
    dom.reportsCount.textContent = total
      ? '(' + plural(total, 'open report') + ' on ' + plural(state.reports.length, 'question') + ')'
      : '';
    if (!state.reports.length) {
      dom.reportsBody.appendChild(h('tr', {}, [
        h('td', { className: 'empty-row', colSpan: 5, text: 'No open reports.' }),
      ]));
      return;
    }
    state.reports.forEach((group) => {
      const q = group.question;
      const label = '"' + shortText(q.question) + '" (' + q.category_name + ' - ' + q.points + ')';
      dom.reportsBody.appendChild(h('tr', {}, [
        reportQuestionCell(q),
        h('td', { className: 'num', text: String(group.count) }),
        reportReasonsCell(group),
        reportNotesCell(group),
        h('td', { className: 'row-actions' }, [
          h('button', {
            type: 'button',
            className: 'btn btn-small',
            text: 'Edit question',
            'aria-label': 'Edit question ' + label,
            onclick: () => editReportedQuestion(q),
          }),
          h('button', {
            type: 'button',
            className: 'btn btn-small btn-primary',
            text: 'Resolve',
            'aria-label': 'Resolve the reports on question ' + label,
            onclick: () => closeReports(group, 'resolve'),
          }),
          h('button', {
            type: 'button',
            className: 'btn btn-small btn-danger',
            text: 'Dismiss',
            'aria-label': 'Dismiss the reports on question ' + label,
            onclick: () => closeReports(group, 'dismiss'),
          }),
        ]),
      ]));
    });
    labelCells(dom.reportsBody);
  }

  /** Open the question in the Questions panel's edit form, with the list filtered to its category and points. */
  function editReportedQuestion(reported) {
    clearMessage(dom.reportsMsg);
    const q = state.questions.find((item) => item.id === reported.id);
    if (!q) {
      showError(dom.reportsMsg, 'This question is not in the question list. Reload the page and try again.');
      return;
    }
    dom.qFilter.value = String(q.category_id);
    dom.qPointsFilter.value = String(q.points);
    startEdit(q); // renders the filtered list with the row highlighted and scrolls to the form
  }

  /** Resolve (PUT) or Dismiss (DELETE) every open report of one question, after a confirm (D-18). */
  function closeReports(group, action) {
    const q = group.question;
    const what = plural(group.count, 'open report');
    const prompt = action === 'resolve'
      ? 'Resolve the ' + what + ' on this question?\n\n' + shortText(q.question) +
        '\n\nDo this once the question is fixed. The reports leave this list.'
      : 'Dismiss the ' + what + ' on this question?\n\n' + shortText(q.question) +
        '\n\nUse this for junk or for reports that are not right. The reports leave this list.';
    if (!window.confirm(prompt)) return;
    runAction(dom.reportsMsg, [], async () => {
      try {
        await api('reports.php?question_id=' + encodeURIComponent(q.id), action === 'resolve' ? 'PUT' : 'DELETE');
      } finally {
        await loadReports(); // also after a 404: the reports were already closed
      }
      showSuccess(dom.reportsMsg, (action === 'resolve' ? 'Resolved ' : 'Dismissed ') + what + ' (' +
        q.category_name + ' - ' + q.points + ').');
    });
  }

  // ---------- Leaderboards: Streak (US-34) and Beat the Clock (US-60) ----------
  // Every saved run of each leaderboard, newest first, with Delete, so junk or offensive names can be
  // removed. Each is loaded on its own, so a database without its table (migration not run yet) only
  // breaks that panel. `streak` is the run's score: the streak, or the Beat the Clock's correct answers.
  const RUN_BOARDS = {
    streaks: {
      api: 'streaks.php',
      run: 'streak run',
      empty: 'No streak runs yet.',
      score: (n) => plural(n, 'question'),
      reload: byId('streaks-reload'),
      msg: byId('streaks-msg'),
      body: byId('streaks-body'),
    },
    speed: {
      api: 'speed-scores.php',
      run: 'Beat the Clock run',
      empty: 'No Beat the Clock runs yet.',
      score: (n) => n + ' correct',
      reload: byId('speed-runs-reload'),
      msg: byId('speed-runs-msg'),
      body: byId('speed-runs-body'),
    },
  };

  function loadAllRuns() {
    Object.keys(RUN_BOARDS).forEach(loadRuns);
  }

  async function loadRuns(key) {
    const board = RUN_BOARDS[key];
    board.reload.disabled = true;
    try {
      state.runs[key] = ensureArray(await api(board.api + '?all=1'), board.run);
      renderRuns(key);
    } catch (err) {
      showError(board.msg, 'Could not load the ' + board.run + 's: ' + errorText(err));
    } finally {
      board.reload.disabled = false;
    }
  }

  function onRunsReload(key) {
    clearMessage(RUN_BOARDS[key].msg);
    loadRuns(key);
  }

  function renderAllRuns() {
    Object.keys(RUN_BOARDS).forEach(renderRuns);
  }

  function renderRuns(key) {
    const board = RUN_BOARDS[key];
    clear(board.body);
    if (!state.runs[key].length) {
      board.body.appendChild(h('tr', {}, [
        h('td', { className: 'empty-row', colSpan: 4, text: board.empty }),
      ]));
      return;
    }
    state.runs[key].forEach((run) => {
      board.body.appendChild(h('tr', {}, [
        h('td', { className: 'name-cell', text: run.name }),
        h('td', { className: 'num', text: board.score(run.streak) }),
        h('td', { className: 'num', text: String(run.created_at) }),
        h('td', { className: 'row-actions' }, [
          h('button', {
            type: 'button',
            className: 'btn btn-small btn-danger',
            text: 'Delete',
            'aria-label': 'Delete the ' + board.run + ' of ' + run.name + ' (' + run.created_at + ')',
            onclick: () => deleteRun(key, run),
          }),
        ]),
      ]));
    });
    labelCells(board.body);
  }

  /** Delete one run (confirm first, D-18); the leaderboard then shows the person's next best run, if any. */
  function deleteRun(key, run) {
    const board = RUN_BOARDS[key];
    const prompt = 'Delete the ' + board.run + ' of "' + run.name + '" (' + board.score(run.streak) +
      ', ' + run.created_at + ')?';
    if (!window.confirm(prompt)) return;
    runAction(board.msg, [], async () => {
      try {
        await api(board.api + '?id=' + encodeURIComponent(run.id), 'DELETE');
      } finally {
        await loadRuns(key); // also after a 404: the run was already gone
      }
      const label = board.run.charAt(0).toUpperCase() + board.run.slice(1);
      showSuccess(board.msg, label + ' of ' + run.name + ' deleted.');
    });
  }

  // ---------- Game logs ----------
  // Read-only: the list of .log/.txt files in the logs folder; a click shows one file's content.

  /** File size for the list: bytes, KB or MB. */
  function fileSize(bytes) {
    if (bytes < 1024) return plural(bytes, 'byte');
    if (bytes < 1048576) return (bytes / 1024).toFixed(1) + ' KB';
    return (bytes / 1048576).toFixed(1) + ' MB';
  }

  async function loadLogs() {
    dom.logsReload.disabled = true;
    try {
      state.logs = ensureArray(await api('logs.php'), 'log file');
      renderLogs();
      // Keep the open file current (a log grows while games are played); close it if it is gone.
      if (state.openLog !== null) {
        if (state.logs.some((log) => log.name === state.openLog)) {
          await openLog(state.openLog);
        } else {
          closeLog();
        }
      }
    } catch (err) {
      showError(dom.logsMsg, 'Could not load the log files: ' + errorText(err));
    } finally {
      dom.logsReload.disabled = false;
    }
  }

  function onLogsReload() {
    clearMessage(dom.logsMsg);
    loadLogs();
  }

  function renderLogs() {
    clear(dom.logsBody);
    if (!state.logs.length) {
      dom.logsBody.appendChild(h('tr', {}, [
        h('td', { className: 'empty-row', colSpan: 3, text: 'No log files yet.' }),
      ]));
      return;
    }
    state.logs.forEach((log) => {
      dom.logsBody.appendChild(h('tr', { className: log.name === state.openLog ? 'is-open' : '' }, [
        h('td', { className: 'name-cell card-wide' }, [
          h('button', {
            type: 'button',
            className: 'link-btn',
            text: log.name,
            'aria-label': 'View ' + log.name,
            onclick: () => {
              clearMessage(dom.logsMsg);
              openLog(log.name);
            },
          }),
        ]),
        h('td', { className: 'num', text: fileSize(log.size) }),
        h('td', { className: 'num', text: String(log.modified) }),
      ]));
    });
    labelCells(dom.logsBody);
  }

  /** Fetch one file and show it in the viewer below the list. */
  async function openLog(name) {
    try {
      const data = await api('logs.php?file=' + encodeURIComponent(name));
      state.openLog = name;
      dom.logViewerTitle.textContent = name;
      dom.logContent.textContent = data.content || '(empty file)';
      dom.logViewerNote.hidden = !data.truncated;
      dom.logViewerNote.textContent = data.truncated
        ? 'This file is ' + fileSize(data.size) + '; only its last 1 MB (the newest lines) is shown.'
        : '';
      dom.logViewer.hidden = false;
      renderLogs();
    } catch (err) {
      showError(dom.logsMsg, 'Could not open ' + name + ': ' + errorText(err));
      if (err instanceof ApiError && err.status === 404) loadLogs(); // the file is gone: refresh the list
    }
  }

  function closeLog() {
    state.openLog = null;
    dom.logViewer.hidden = true;
    clear(dom.logContent);
    renderLogs();
  }

  // ---------- Startup ----------

  function bindEvents() {
    dom.settingsForm.addEventListener('submit', onSettingsSubmit);
    dom.togglesForm.addEventListener('submit', onTogglesSubmit);
    dom.pointsForm.addEventListener('submit', onPointSubmit);
    dom.tournamentPointsForm.addEventListener('submit', onTournamentPointsSubmit); // US-61
    dom.botAccuracyForm.addEventListener('submit', onBotAccuracySubmit); // US-63
    dom.settingBotAccuracy.addEventListener('input', renderBotAccuracy);
    dom.categoryForm.addEventListener('submit', onCategorySubmit);
    dom.qForm.addEventListener('submit', onQuestionSubmit);
    dom.qCancel.addEventListener('click', cancelEdit);
    dom.qImage.addEventListener('input', updateImagePreview);
    dom.qImagePreview.addEventListener('error', hideImagePreview);
    dom.qFilter.addEventListener('change', onFilterChange);
    dom.qPointsFilter.addEventListener('change', onFilterChange);
    dom.sortButtons.forEach((button) => button.addEventListener('click', onSortClick));
    dom.qStatsReset.addEventListener('click', onStatsResetClick);
    dom.authRetry.addEventListener('click', onAuthRetry);
    dom.reportsReload.addEventListener('click', onReportsReload);
    Object.keys(RUN_BOARDS).forEach((key) => {
      RUN_BOARDS[key].reload.addEventListener('click', () => onRunsReload(key));
    });
    dom.logsReload.addEventListener('click', onLogsReload);
    dom.qColsToggle.addEventListener('click', onColsToggle);
  }

  async function loadData() {
    try {
      await refreshData();
    } catch (err) {
      showError(dom.globalMsg, 'Could not load admin data: ' + errorText(err));
    }
  }

  async function init() {
    bindEvents();
    setFormMode();
    renderAll();
    // Reports: the table stays empty until loaded, so a failed load shows only its error (BUG-7-01).
    renderAllRuns();
    renderLogs();
    // Log in first: nothing (questions and answers included) is loaded until it succeeds.
    if (await checkAuth()) {
      loadSettings();
      loadReports();
      loadAllRuns();
      loadLogs();
      await loadData();
    }
  }

  init();
})();
