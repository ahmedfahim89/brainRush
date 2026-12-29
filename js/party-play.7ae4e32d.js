// Mokh Rush party games, a player's phone (US-72, D-90). join.html comes first: it picks the name and keeps this
// phone's place in localStorage (brainrush.phone), which this page reads. Whenever the place is not good any more
// (none, released, room closed), join.html takes over again and says why.
// The server (api/party.php) decides everything; this page shows its view, about once a second while it is looked
// at, and sends one entry per step (a fake, a pick, a vote or a guess), or bids and counts (US-74). Every text comes from js/i18n.js; names,
// questions, words and fakes are rendered with textContent.
'use strict';

(function () {
  const i18n = window.BrainRushI18n;
  const t = i18n.t;
  const iso = i18n.iso;
  const { avatarName, canSend, isDuel, rivalText, inOwnLang, langButton, roundText, stepTitle, showQuestion, choices, choiceItems, holdWord, signed, auctionPanel, resultItems, playerItem, standingRows } = window.PartyView;
  const API = 'api/rooms.php?action=';
  const STORE_KEY = 'brainrush.phone'; // { "<CODE>": { token, at } }, written by js/join.js
  const POLL_MS = 1000;
  const REFUSALS = ['late', 'sent', 'wait', 'truth', 'own', 'outbid', 'leading', 'judge']; // the 409 reasons of party_submit

  const byId = (id) => document.getElementById('play-' + id);
  const dom = {};
  ['net', 'you', 'total', 'stage', 'round', 'title', 'question', 'lang', 'timer', 'timer-value', 'form', 'input', 'send', 'options',
    'secret', 'hold', 'word', 'auction', 'msg', 'players', 'standings', 'leave'].forEach((id) => { dom[id] = byId(id); });
  const langBtns = Array.from(document.querySelectorAll('[data-ui-lang]'));

  const code = String(new URLSearchParams(window.location.search).get('room') || '');
  const token = loadToken();
  let view = null;    // the last view of the server
  let seen = '';      // that view as text without its clock: nothing is drawn again while it is the same
  let offset = 0;     // server time minus this phone's clock (ms)
  let refused = null; // the text key of the last refusal at this step
  let sending = false;
  let timeUp = false; // this step's time is over and the controller's page has not moved on yet
  let timer = null;
  const renderSecret = holdWord(dom.secret, dom.hold, dom.word, () => view);
  const renderLang = langButton(dom.lang, () => view, (next) => { view = next; render(); });
  const renderAuction = auctionPanel(dom.auction, () => view, {
    send: send, refuse: refuse, submit: (entry, step) => submit(entry, step).then((next) => { refused = null; apply(next); }),
  });

  // shortcut: with storage disabled the phone can't leave join.html with its place, add a hand-over if players report it
  function loadToken() {
    try {
      return JSON.parse(window.localStorage.getItem(STORE_KEY))[code].token || null;
    } catch (err) {
      return null;
    }
  }

  function backToJoin() {
    window.location.replace('join.html' + (code ? '?room=' + encodeURIComponent(code) : ''));
  }

  async function call(action, options) {
    let response;
    let data;
    try {
      response = await fetch(API + action, Object.assign({ cache: 'no-store' }, options));
      data = await response.json();
    } catch (err) {
      throw Object.assign(new Error('network'), { status: 0, data: {} });
    }
    if (!response.ok) throw Object.assign(new Error('http'), { status: response.status, data: data || {} });
    return data;
  }

  async function poll() {
    window.clearTimeout(timer);
    if (document.hidden) return;
    try {
      const next = await call('party_state&code=' + encodeURIComponent(code), { headers: { 'X-Device-Token': token } });
      dom.net.hidden = true;
      apply(next);
    } catch (err) {
      if ([400, 401, 403, 404, 409].indexOf(err.status) !== -1) { // released, closed, or not a party room
        backToJoin();
        return;
      }
      dom.net.textContent = t('join.offline');
      dom.net.hidden = false;
    }
    window.clearTimeout(timer);
    timer = window.setTimeout(poll, POLL_MS);
  }

  function apply(next) {
    if (view && (next.step < view.step || next.now < view.now)) return; // an older answer
    offset = next.now - Date.now();
    const moved = view !== null && view.step !== next.step;
    if (moved) { // a new step: an empty box and no old message
      refused = null;
      dom.input.value = '';
    }
    const shown = JSON.stringify(Object.assign({}, next, { now: 0 }));
    view = inOwnLang(next);
    if (shown === seen) return;
    seen = shown;
    render();
    if (moved) dom.title.focus();
  }

  function submit(entry, step) {
    return call('party_submit', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(Object.assign({ code: code, device_token: token, step: step }, entry)),
    });
  }

  /** The server did not take an entry of `step`. */
  function refuse(err, step) {
    if (err.status === 403 || err.status === 404) {
      backToJoin();
      return;
    }
    if (view.step === step) {
      refused = REFUSALS.indexOf(err.data.reason) !== -1 ? 'party.refused.' + err.data.reason
        : err.status === 400 ? 'jq.empty' : 'jq.failed'; // 400: nothing but punctuation
      if (err.data.reason === 'outbid') poll(); // the new top bid at once
    }
    render();
    if (refused && !dom.form.hidden) dom.input.focus(); // "Try another"
  }

  async function send(entry) {
    if (sending) return;
    sending = true;
    refused = null;
    render();
    const step = view.step;
    try {
      const next = await submit(entry, step);
      sending = false;
      apply(next);
      render();
    } catch (err) {
      sending = false;
      refuse(err, step);
    }
  }

  function onSend(event) {
    event.preventDefault();
    if (dom.input.value.trim() === '') {
      refused = 'jq.empty';
      render();
      dom.input.focus();
      return;
    }
    send({ text: dom.input.value });
  }

  // ---------- Rendering ----------

  function render() {
    i18n.apply(document);
    document.title = t('party.name') + ' | ' + t('app.name');
    langBtns.forEach((btn) => btn.setAttribute('aria-pressed', String(btn.getAttribute('data-ui-lang') === i18n.lang())));
    if (!view) return;
    const me = view.players[view.you];
    const phase = view.phase;
    timeUp = isTimeUp();
    const open = canSend(view) && !timeUp;
    dom.you.textContent = t('join.you', { name: iso(avatarName(me)) });
    dom.total.textContent = phase === 'lobby' ? t('party.phoneLobby') : t(isDuel(view) ? 'party.duel.total' : 'party.total', { n: signed(me.score) });
    dom.stage.hidden = phase === 'lobby';
    if (phase === 'lobby') return;
    dom.round.textContent = roundText(view);
    dom.title.textContent = stepTitle(view);
    showQuestion(dom.question, view);
    renderLang();
    dom.timer.hidden = !view.deadline;
    renderSecret();
    renderAuction(timeUp);
    renderTimer();
    dom.form.hidden = phase !== 'write' || !open;
    dom.input.disabled = sending;
    dom.send.disabled = sending;
    renderOptions(phase, open);
    renderMessage(phase, me);
    const list = phase === 'result' || (phase === 'pick' && isDuel(view)); // US-77: the rival's answer, hearts and score all the time
    dom.players.hidden = !list;
    dom.players.replaceChildren(...(list ? view.players.map((p, i) => playerItem(view, p, i)) : []));
    dom.standings.hidden = phase !== 'end';
    dom.leave.hidden = phase !== 'end'; // a phone that stays plays on when the host starts again
    dom.standings.replaceChildren(...(phase === 'end' ? standingRows(view) : []));
  }

  /** A button per option, player or word; at the result how the round went. */
  function renderOptions(phase, open) {
    const shown = [i18n.lang(), view.lang, view.step, view.mine, open, sending].join();
    if (dom.options.dataset.shown === shown) return; // keeps the keyboard focus while others send
    dom.options.dataset.shown = shown;
    dom.options.replaceChildren(...(phase === 'result' ? resultItems(view) : choiceItems(view, !open || sending, send)));
    dom.options.hidden = !dom.options.firstChild;
  }

  function renderMessage(phase, me) {
    let text = '';
    let kind = 'warning';
    if (phase === 'result') {
      const gain = view.gains[view.you];
      text = isDuel(view) ? t(gain > 0 ? 'party.duel.gotIt' : 'party.duel.missed') : t('party.phoneGain', { gain: signed(gain, true) });
      kind = gain > 0 ? 'success' : 'warning';
    } else if (phase !== 'end' && !me.playing) {
      text = t('party.refused.wait');
    } else if (phase !== 'end' && view.mine !== null) {
      text = t(isDuel(view) ? 'party.sent.duel' : 'party.sent.' + phase, { text: iso(phase === 'write' ? view.mine : choices(view).find((o) => o.value === view.mine).text) });
      kind = 'success';
    } else if (phase !== 'end' && sending && view.game !== 'auction') { // a bid or a count shows by itself
      text = t('jq.sending');
    } else if (phase !== 'end' && timeUp) {
      text = t('party.timeUp');
    } else if (phase !== 'end' && refused) {
      text = t(refused);
      kind = 'error';
    } else {
      text = rivalText(view);
    }
    if (dom.msg.textContent !== text) dom.msg.textContent = text; // said once by a screen reader
    dom.msg.className = 'msg msg-' + kind;
    dom.msg.hidden = text === '';
  }

  /** The server takes nothing after this (PARTY_GRACE_MS in api/party.php, none for a bid); the controller's page moves the game on. */
  function isTimeUp() {
    return Boolean(view.deadline) && Date.now() + offset > view.deadline + (view.phase === 'bid' ? 0 : 2000);
  }

  function renderTimer() {
    if (!view || !view.deadline) return;
    const left = Math.max(0, Math.ceil((view.deadline - offset - Date.now()) / 1000));
    dom['timer-value'].textContent = String(left);
    dom['timer-value'].classList.toggle('is-low', left <= 5);
    if (!timeUp && isTimeUp()) render();
  }

  langBtns.forEach((btn) => btn.addEventListener('click', () => i18n.setLang(btn.getAttribute('data-ui-lang'))));
  i18n.onChange(render);
  render();
  if (!token) {
    backToJoin();
    return;
  }
  dom.form.addEventListener('submit', onSend);
  document.addEventListener('visibilitychange', poll);
  window.setInterval(renderTimer, 250);
  poll();
})();
