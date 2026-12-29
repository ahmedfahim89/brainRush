// Mokh Rush party games, the game controller's page (US-72, D-90): the names, the room with its QR code, the game
// choice, the rounds and the standings. The server (api/party.php) runs the game and keeps its secrets: this
// page only shows the view it gets, about once a second, and asks to move on (party_advance) when the server
// says the step is `ready` or the host taps. The step it names is left once, however often it is asked.
// The room is kept in localStorage, so a refreshed page goes on; the newest tab wins, as in Phone buzzer.
// party.html?game=imposter (the card of Who's the Faker?, US-73) opens it with that game chosen, ?game=auction The Big Bid (US-74), ?game=fina Meen Fina? (US-75), ?game=duel Head to Head (US-77).
// Every text comes from js/i18n.js; names, questions, words and fakes are rendered with textContent.
'use strict';

(function () {
  const i18n = window.BrainRushI18n;
  const t = i18n.t;
  const iso = i18n.iso;
  const { h, avatarName, canSend, isDuel, duelOver, rivalText, inOwnLang, langButton, roundText, stepTitle, showQuestion, choiceItems, holdWord, auctionPanel, optionItem, resultItems, playerItem, standingRows } = window.PartyView;
  const API = 'api/rooms.php?action=';
  const STORE_KEY = 'brainrush.party'; // { code, token }: the room this device hosts; seat: the device token of a controller who plays
  const SESSION = Array.from(window.crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, '0')).join('');
  const GRACE_MS = 2000; // PARTY_GRACE_MS in api/party.php
  const GAME_MIN = { bluff: 2, imposter: 3, auction: 2, fina: 3, duel: 2 }; // PARTY_GAMES and PARTY_MAX in api/party.php
  const NAMES_MAX = 8;
  const DUEL_NAMES = 2; // US-77: exactly
  const NAME_MAX = 30; // ROOM_NAME_MAX in api/rooms.php
  const POLL_MS = 1000;
  const TAP_GAP_MS = 800;
  const REFUSALS = ['few', 'few3', 'pair', 'running', 'questions', 'words', 'prompts']; // the 409 reasons this page has a text for
  const ENTRY_REFUSALS = ['late', 'sent', 'wait', 'truth', 'own', 'outbid', 'leading', 'judge']; // and those of party_submit
  // ds-allow-hardcode: FULL_PALETTE of js/game.js, the contestant colours
  const COLORS = ['#e5484d', '#3e7bfa', '#2fb36d', '#f08c2e', '#9b5de5', '#22b8cf', '#f06bb5', '#a3d13c'];
  // AVATARS and AVATAR_NAMES of js/game.js: more than there are name rows, so one is always free
  const AVATARS = [0x1f436, 0x1f431, 0x1f42d, 0x1f439, 0x1f430, 0x1f98a, 0x1f43b, 0x1f43c, 0x1f428, 0x1f42f,
    0x1f981, 0x1f42e, 0x1f437, 0x1f438, 0x1f435, 0x1f414, 0x1f427, 0x1f989, 0x1f984, 0x1f422, 0x1f419,
    0x1f42c, 0x1f988, 0x1f995, 0x1f4a9].map((cp) => String.fromCodePoint(cp));
  const AVATAR_NAMES = { [String.fromCodePoint(0x1f4a9)]: 'Ramy' }; // picking one of these fills in the name

  const byId = (id) => document.getElementById(id);
  const dom = {};
  ['net', 'msg', 'setup', 'setup-hint', 'form', 'names', 'add', 'create', 'stage', 'round', 'title', 'question', 'lang', 'secret', 'hold', 'word', 'auction', 'timer', 'timer-value',
    'count', 'options', 'players', 'standings', 'next', 'pick', 'start-form', 'start', 'need', 'room', 'room-title', 'qr',
    'code', 'link', 'joined', 'close', 'taken', 'taken-use', 'mine', 'mine-name',
    'mine-title', 'mine-question', 'mine-lang', 'mine-timer', 'mine-form', 'mine-input', 'mine-send', 'mine-options', 'mine-rival', 'mine-players', 'mine-msg', 'mine-end', 'end'].forEach((id) => { dom[id] = byId('party-' + id); });
  const langBtns = Array.from(document.querySelectorAll('[data-ui-lang]'));
  const gameRadios = Array.from(document.querySelectorAll('input[name="game"]'));
  const langRadios = Array.from(document.querySelectorAll('input[name="qlang"]'));

  let rows = [];          // the name rows of the players: { input, error, item, avatar, color }
  let controller = null;  // the first name row: empty when the controller does not play
  let picking = null;     // the name row whose avatar grid is open
  let refused = null;     // the text key of the last refusal of the controller's own entry
  let room = loadRoom();  // { code, token } or null
  let view = null;        // the last view of the server
  let seen = '';          // that view as text without its clock: nothing is drawn again while it is the same
  let offset = 0;         // server time minus this device's clock (ms)
  let message = null;     // a function that gives the error text, so it follows the interface language
  let busy = false;       // a create, start, advance, release or close is in flight
  const asked = new URLSearchParams(window.location.search).get('game');
  let game = Object.keys(GAME_MIN).indexOf(asked) !== -1 ? asked : 'bluff'; // the chosen one
  let langChosen = false; // the host picked the question language; until then it follows the interface
  let movedAt = 0;        // when the step last changed: a second tap must not skip the next step
  let timer = null;
  const renderSecret = holdWord(dom.secret, dom.hold, dom.word, () => view);
  const renderLangs = [dom.lang, dom['mine-lang']].map((node) => langButton(node, () => view, (next) => { view = next; render(); }));
  const renderAuction = auctionPanel(dom.auction, () => view, { // a count doesn't set `busy`: the page goes on polling and moving the game
    send: sendMine, refuse: refuseMine, submit: (entry, step) => submitMine(entry, step).then((next) => { refused = null; apply(next); }),
  });

  // ---------- Helpers ----------

  function loadRoom() {
    try {
      const saved = JSON.parse(window.localStorage.getItem(STORE_KEY));
      return saved && typeof saved.code === 'string' && typeof saved.token === 'string' ? saved : null;
    } catch (err) {
      return null; // storage disabled or corrupt: no room
    }
  }

  function saveRoom(next) {
    room = next;
    try {
      if (next) window.localStorage.setItem(STORE_KEY, JSON.stringify(next));
      else window.localStorage.removeItem(STORE_KEY);
    } catch (err) {
      // storage disabled: the room lasts until this page is closed
    }
  }

  // ---------- API ----------

  async function call(action, body) {
    const options = body
      ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(Object.assign({ session: SESSION }, body)) }
      : { headers: Object.assign({ 'X-Host-Token': room.token }, room.seat ? { 'X-Device-Token': room.seat } : {}), cache: 'no-store' };
    let response;
    let data;
    try {
      response = await fetch(API + action, options);
      data = await response.json();
    } catch (err) {
      throw Object.assign(new Error('network'), { status: 0, data: {} });
    }
    if (!response.ok) throw Object.assign(new Error('http'), { status: response.status, data: data || {} });
    return data;
  }

  function hostCall(action, more) {
    return call(action, Object.assign({ code: room.code, host_token: room.token, device_token: room.seat }, more));
  }

  function errorText(err) {
    if (err.status === 0) return t('err.network');
    if (REFUSALS.indexOf(err.data.reason) !== -1) return t('party.refused.' + err.data.reason);
    return typeof err.data.error === 'string' ? err.data.error : t('err.http', { status: err.status });
  }

  /** A failed call: the room is gone, another tab has it, or a message. */
  function onError(err) {
    if ((err.status === 404 || err.status === 403) && room) { // 403: the code is someone else's room by now
      leaveRoom();
      message = () => t('party.gone');
    } else if (err.data.other_tab) {
      window.clearTimeout(timer);
      dom.taken.hidden = false;
      renderMine();
      dom['taken-use'].focus();
      return;
    } else {
      message = () => errorText(err);
    }
    render();
  }

  /** One host action at a time; `work` may return a view. */
  async function act(work) {
    if (busy) return;
    busy = true;
    message = null;
    render();
    try {
      const next = await work();
      busy = false;
      if (next) apply(next);
      else render();
    } catch (err) {
      busy = false;
      onError(err);
    }
  }

  // ---------- Following the game ----------

  async function poll() {
    window.clearTimeout(timer);
    if (!room || !dom.taken.hidden) return;
    const code = room.code;
    try {
      const next = await call('party_state&code=' + code + '&session=' + SESSION);
      if (!room || room.code !== code) return;
      dom.net.hidden = true;
      apply(next);
    } catch (err) {
      if (!room || room.code !== code) return;
      if (err.status === 404 || err.data.other_tab) {
        onError(err);
        return;
      }
      dom.net.textContent = t('join.offline');
      dom.net.hidden = false;
    }
    window.clearTimeout(timer); // sendMine() may have started another
    timer = window.setTimeout(poll, POLL_MS); // also while the tab is hidden: the phones wait for this page
  }

  function apply(next) {
    if (view && (next.step < view.step || next.now < view.now)) return; // an older answer
    if (!view) message = null; // the room is back after a failed claim
    offset = next.now - Date.now();
    const moved = view !== null && view.step !== next.step;
    if (moved) {
      movedAt = Date.now();
      refused = null;
      dom['mine-input'].value = '';
    }
    const shown = JSON.stringify(Object.assign({}, next, { now: 0 }));
    view = inOwnLang(next);
    if (shown !== seen) {
      seen = shown;
      render();
      if (moved) focusStep();
    }
    if (view.ready && !busy) advance(); // everyone is in, or the time is up
  }

  function advance() {
    const step = view.step;
    act(() => hostCall('party_advance', { step: step }));
  }

  /** A new step: keyboard and screen reader users start at its heading. */
  function focusStep() {
    if (view.phase !== 'lobby' && dom.mine.hidden) dom.title.focus();
  }

  /** A refreshed page takes the room over. */
  function openRoom() {
    hostCall('claim').then(poll, (err) => {
      onError(err);
      if (room && !view) timer = window.setTimeout(openRoom, POLL_MS); // the phones wait for this page: keep trying
    });
  }

  function leaveRoom() {
    window.clearTimeout(timer);
    saveRoom(null);
    view = null;
    seen = '';
    dom.joined.replaceChildren();
    dom.net.hidden = true;
  }

  // ---------- Names ----------

  function allRows() {
    return (controller ? [controller] : []).concat(rows);
  }

  function makeRow() {
    const taken = allRows().map((r) => r.avatar);
    const input = h('input', { type: 'text', maxLength: NAME_MAX, autocomplete: 'off', dir: 'auto' });
    const error = h('p', { className: 'field-error', hidden: true });
    const row = { input: input, error: error, label: h('label', { className: 'entry-label' }), remove: h('button', { type: 'button', className: 'btn btn-small' }) };
    row.avatar = AVATARS.find((a) => taken.indexOf(a) === -1);
    row.swatch = h('button', { type: 'button', className: 'swatch', onclick: () => togglePicker(row) });
    row.pop = h('div', { className: 'avatar-pop', hidden: true });
    row.pop.setAttribute('role', 'group');
    row.item = h('li', { className: 'entry-row' }, [row.label, row.swatch, input, row.remove, error, row.pop]);
    row.remove.addEventListener('click', () => {
      rows = rows.filter((r) => r !== row);
      row.item.remove();
      renderRows();
      dom.add.focus();
    });
    input.addEventListener('input', () => setRowError(row, ''));
    dom.names.appendChild(row.item);
    return row;
  }

  function togglePicker(row) {
    picking = picking === row ? null : row;
    renderRows();
    row.swatch.focus();
  }

  function pickAvatar(row, avatar) {
    row.avatar = avatar;
    if (AVATAR_NAMES[avatar]) {
      row.input.value = AVATAR_NAMES[avatar];
      setRowError(row, '');
    }
    togglePicker(row);
  }

  /** The circle on the player's colour, and its grid when open: the avatars of the others are disabled. */
  function renderAvatar(row, label) {
    row.swatch.textContent = row.avatar;
    row.swatch.style.backgroundColor = row.color;
    row.swatch.title = t('entry.avatarTitle');
    row.swatch.setAttribute('aria-label', t('entry.avatarLabel', { label: label }));
    row.swatch.setAttribute('aria-expanded', String(picking === row));
    row.pop.hidden = picking !== row;
    row.pop.setAttribute('aria-label', t('entry.avatarTitle'));
    const taken = allRows().filter((r) => r !== row).map((r) => r.avatar);
    row.pop.replaceChildren(...(row.pop.hidden ? [] : AVATARS.map((a) => h('button', {
      type: 'button', className: 'avatar-opt' + (a === row.avatar ? ' is-picked' : ''), text: a,
      disabled: taken.indexOf(a) !== -1, 'aria-pressed': String(a === row.avatar), onclick: () => pickAvatar(row, a),
    }))));
  }

  function addRow(focus) {
    const row = makeRow();
    rows.push(row);
    renderRows();
    if (focus) row.input.focus();
  }

  /** The rows that count: an empty controller name is a controller who does not play. */
  function nameRows() {
    return controller.input.value.trim() ? [controller].concat(rows) : rows;
  }

  function namesMax() {
    return game === 'duel' ? DUEL_NAMES : NAMES_MAX;
  }

  function renderRows() {
    [controller].concat(rows).forEach((row, i) => {
      const label = row === controller ? t('party.controller') : t('entry.label.players', { n: i });
      row.label.textContent = label;
      row.color = COLORS[i % COLORS.length]; // a 9th row only without a controller, whose colour is free then
      renderAvatar(row, label);
      row.input.id = 'party-name-' + i;
      row.label.htmlFor = row.input.id;
      row.error.id = 'party-name-error-' + i;
      row.input.setAttribute('aria-describedby', row.error.id);
      row.remove.textContent = t('entry.remove');
      row.remove.setAttribute('aria-label', t('entry.removeLabel', { label: label }));
      row.remove.hidden = row === controller || rows.length < GAME_MIN[game];
      if (row.errorKey) row.error.textContent = t(row.errorKey);
    });
    dom.add.hidden = nameRows().length >= namesMax();
  }

  /** Choose a game: the setup has room for the names it needs. */
  function setGame(next) {
    game = next;
    while (rows.length < GAME_MIN[game] - 1) addRow(false);
  }

  function setRowError(row, key) {
    row.errorKey = key;
    row.error.textContent = key ? t(key) : '';
    row.error.hidden = !key;
    if (key) row.input.setAttribute('aria-invalid', 'true');
    else row.input.removeAttribute('aria-invalid');
  }

  function onCreate(event) {
    event.preventDefault();
    const list = nameRows();
    const names = list.map((row) => row.input.value.trim());
    const keys = names.map((name) => name.toLowerCase());
    setRowError(controller, list.length < GAME_MIN[game] ? 'party.fewNames.' + game : list.length > namesMax() ? (game === 'duel' ? 'party.manyNames.duel' : 'party.manyNames') : '');
    list.forEach((row, i) => {
      if (row === controller && row.errorKey) return;
      if (!names[i]) setRowError(row, names.filter(Boolean).length < GAME_MIN[game] ? 'party.fewNames.' + game : 'entry.required');
      else setRowError(row, keys.indexOf(keys[i]) !== keys.lastIndexOf(keys[i]) ? 'entry.unique' : '');
    });
    const bad = [controller].concat(rows).find((row) => row.errorKey);
    if (bad) {
      bad.input.focus();
      return;
    }
    act(async () => {
      const made = await call('party_create', { controller: list[0] === controller, contestants: list.map((row, i) => ({ name: names[i], color: row.color, avatar: row.avatar })) });
      saveRoom({ code: made.code, token: made.host_token, seat: made.device_token });
      poll();
      return null;
    });
  }

  // ---------- Rendering ----------

  function render() {
    i18n.apply(document);
    document.title = t('party.name') + ' | ' + t('app.name');
    langBtns.forEach((btn) => btn.setAttribute('aria-pressed', String(btn.getAttribute('data-ui-lang') === i18n.lang())));
    const error = message ? message() : refused && view && view.game === 'auction' ? t(refused) : ''; // the other games have it in the popup
    dom.msg.hidden = error === '';
    if (error && dom.msg.textContent !== error) dom.msg.textContent = error;
    dom.setup.hidden = room !== null;
    dom.create.disabled = busy;
    dom['setup-hint'].textContent = t(game === 'duel' ? 'party.setupHint.duel' : 'party.setupHint', { min: GAME_MIN[game] });
    renderRows();
    const phase = view ? view.phase : null;
    const between = phase === 'lobby' || phase === 'end'; // no round is running
    dom.stage.hidden = !view || phase === 'lobby';
    dom.pick.hidden = !between;
    renderLangs.forEach((draw) => draw());
    renderMine();
    renderSecret(); // also without a view: a closed room leaves no word behind
    renderAuction(Boolean(view) && isTimeUp());
    if (!view) {
      dom.room.hidden = true;
      return;
    }
    if (!dom.stage.hidden) renderStage(phase);
    if (between) renderPick(phase);
    renderRoom(phase);
  }

  /** The server takes nothing after this. A bid has no grace (D-90 ag). */
  function isTimeUp() {
    return Date.now() + offset > view.deadline + (view.phase === 'bid' ? 0 : GRACE_MS);
  }

  /** The controller plays too: a popup for their fake, pick, vote or guess, until it is sent or the time is up. */
  function renderMine() {
    const open = Boolean(view) && dom.taken.hidden && canSend(view) && !isTimeUp();
    const changed = dom.mine.hidden === open;
    const write = open && view.phase === 'write';
    dom.mine.hidden = !open;
    document.querySelectorAll('body > header, body > main, body > footer').forEach((node) => { node.inert = open; });
    if (!open) {
      if (changed) dom.title.focus();
      return;
    }
    dom['mine-name'].textContent = t('join.you', { name: iso(avatarName(view.players[view.you])) });
    dom['mine-title'].textContent = stepTitle(view);
    showQuestion(dom['mine-question'], view);
    dom['mine-form'].hidden = !write;
    dom['mine-send'].disabled = busy;
    dom['mine-end'].disabled = busy;
    dom['mine-options'].hidden = write;
    const shown = [i18n.lang(), view.lang, view.step, busy].join();
    if (dom['mine-options'].dataset.shown !== shown) { // keeps the keyboard focus while others send
      dom['mine-options'].dataset.shown = shown;
      dom['mine-options'].replaceChildren(...choiceItems(view, busy, sendMine));
    }
    dom['mine-rival'].hidden = !isDuel(view);
    dom['mine-rival'].textContent = rivalText(view);
    dom['mine-players'].hidden = !isDuel(view);
    dom['mine-players'].replaceChildren(...(isDuel(view) ? view.players.map((p, i) => playerItem(view, p, i)) : []));
    dom['mine-msg'].hidden = !refused;
    dom['mine-msg'].textContent = refused ? t(refused) : '';
    renderTimer();
    if (changed) (write ? dom['mine-input'] : dom['mine-title']).focus();
  }

  function submitMine(entry, step) {
    const who = view.you === null ? { host_token: room.token } : { device_token: room.seat };
    return call('party_submit', Object.assign({ code: room.code, step: step }, who, entry));
  }

  /** The server did not take an entry of `step`. */
  function refuseMine(err, step) {
    if (err.status === 404) {
      onError(err);
      return;
    }
    if (view && view.step === step) {
      refused = ENTRY_REFUSALS.indexOf(err.data.reason) !== -1 ? 'party.refused.' + err.data.reason
        : err.status === 400 ? 'jq.empty' : 'jq.failed'; // 400: nothing but punctuation
      if (err.data.reason === 'outbid') poll(); // the new top bid at once
    }
    render();
    if (refused && !dom['mine-form'].hidden) dom['mine-input'].focus();
  }

  /** The controller's entry, sent as a phone sends it. One who doesn't play has no device token: the count of US-74 goes with the host's. */
  async function sendMine(entry) {
    if (busy) return;
    busy = true;
    refused = null;
    render();
    const step = view.step;
    try {
      const next = await submitMine(entry, step);
      busy = false;
      apply(next);
      render();
    } catch (err) {
      busy = false;
      refuseMine(err, step);
    }
  }

  function onMine(event) {
    event.preventDefault();
    if (dom['mine-input'].value.trim() !== '') {
      sendMine({ text: dom['mine-input'].value });
      return;
    }
    refused = 'jq.empty';
    render();
    dom['mine-input'].focus();
  }

  function renderStage(phase) {
    const input = ['write', 'pick', 'vote'].indexOf(phase) !== -1; // everyone has something to send
    dom.round.textContent = roundText(view);
    dom.title.textContent = stepTitle(view);
    showQuestion(dom.question, view);
    dom.timer.hidden = !view.deadline;
    const playing = view.players.filter((p) => p.playing);
    dom.count.textContent = input ? t('party.inCount', { n: playing.filter((p) => p.sent).length, total: playing.length }) : '';
    renderTimer();
    dom.options.hidden = phase !== 'pick' && phase !== 'result';
    dom.options.replaceChildren(...(phase === 'result' ? resultItems(view) : phase === 'pick' ? view.options.map((o) => optionItem(view, o, [])) : []));
    dom.players.hidden = phase === 'end';
    dom.players.replaceChildren(...view.players.map((p, i) => playerItem(view, p, i)));
    dom.standings.hidden = phase !== 'end';
    dom.standings.replaceChildren(...(phase === 'end' ? standingRows(view) : []));
    dom.next.hidden = ['end', 'bid', 'deliver'].indexOf(phase) !== -1 || (isDuel(view) && phase === 'pick'); // US-74: nobody ends the bidding early, only the judge the delivery; US-77: nor cuts the rival off
    dom.end.hidden = phase === 'end';
    dom.end.disabled = busy;
    dom.next.disabled = busy;
    dom.next.classList.toggle('btn-primary', phase === 'result');
    const more = isDuel(view) ? !duelOver(view) : view.round < view.rounds;
    dom.next.textContent = t(phase === 'talk' ? 'party.toVote' : phase !== 'result' ? 'party.skip' : !more ? 'party.toStandings' : isDuel(view) ? 'party.duel.next' : 'party.next');
  }

  function renderTimer() {
    if (!view || !view.deadline) return;
    const left = Math.max(0, Math.ceil((view.deadline - offset - Date.now()) / 1000));
    [dom['timer-value'], dom['mine-timer']].forEach((node) => {
      node.textContent = String(left);
      node.classList.toggle('is-low', left <= 5);
    });
    renderAuction(isTimeUp());
    if (!dom.mine.hidden && isTimeUp()) render();
  }

  function renderPick(phase) {
    const joined = view.players.filter((p) => p.joined).length;
    const min = GAME_MIN[game];
    const few = joined < min;
    const crowd = game === 'duel' && view.players.length !== DUEL_NAMES;
    gameRadios.forEach((radio) => { radio.checked = radio.value === game; });
    if (!langChosen) langRadios.forEach((radio) => { radio.checked = radio.value === i18n.lang(); });
    dom.start.textContent = t(phase === 'end' && view.game === game ? 'party.again' : 'party.start', { game: t('party.' + game) });
    dom.start.disabled = few || crowd || busy;
    dom.need.textContent = crowd ? t('party.refused.pair') : view.players.length < min ? t('party.needRoom') : few ? t('party.need.' + game, { n: joined }) : '';
  }

  function renderRoom(phase) {
    const joined = view.players.filter((p) => p.joined).length;
    const link = new URL('join.html?room=' + room.code, window.location.href).href;
    if (dom.room.dataset.phase !== phase) dom.room.open = phase === 'lobby'; // the host may open or fold it after that
    dom.room.dataset.phase = phase;
    dom.room.hidden = false;
    dom['room-title'].textContent = t('party.roomTitle', { code: i18n.ltr(room.code), n: joined, total: view.players.length });
    dom.code.textContent = room.code;
    dom.link.textContent = link;
    dom.link.href = link;
    if (dom.qr.dataset.code !== room.code) {
      dom.qr.replaceChildren(window.BrainRushQR.svg(link, t('room.qrLabel')));
      dom.qr.dataset.code = room.code;
    }
    const shown = i18n.lang() + view.players.map((p) => p.joined).join();
    if (dom.joined.dataset.shown === shown && dom.joined.firstChild) return; // keeps the focus on a Release button
    dom.joined.dataset.shown = shown;
    dom.joined.replaceChildren(...view.players.map((p, i) => {
      const dot = h('span', { className: 'room-player-dot', 'aria-hidden': 'true' });
      dot.style.backgroundColor = p.color;
      return h('li', { className: 'room-player' + (p.joined ? ' is-joined' : '') }, [
        dot,
        h('span', { className: 'room-player-name', text: avatarName(p), dir: 'auto' }),
        h('span', { className: 'room-player-state', text: t(p.joined ? 'room.joined' : 'room.waiting') }),
        p.joined && i !== view.you ? h('button', { // the controller's own name stays with this page
          type: 'button', className: 'btn btn-small', text: t('room.release'), onclick: () => onRelease(i),
          'aria-label': t('room.releaseLabel', { name: iso(p.name) }),
        }) : null,
      ]);
    }));
  }

  // ---------- Actions ----------

  function onRelease(index) {
    if (!window.confirm(t('room.releaseConfirm', { name: iso(view.players[index].name) }))) return;
    act(async () => {
      await hostCall('release', { contestant: index });
      return null; // the next poll shows it
    });
  }

  function onEnd() {
    if (!window.confirm(t('party.endConfirm'))) return;
    act(() => hostCall('party_end'));
  }

  function onClose() {
    if (!window.confirm(t('party.closeConfirm'))) return;
    act(async () => {
      await hostCall('close');
      leaveRoom();
      return null;
    });
  }

  function onStart(event) {
    event.preventDefault();
    const lang = langRadios.find((radio) => radio.checked).value;
    act(() => hostCall('party_start', { game: game, lang: lang }));
  }

  dom.form.addEventListener('submit', onCreate);
  dom.add.addEventListener('click', () => addRow(true));
  dom['start-form'].addEventListener('submit', onStart);
  dom['mine-form'].addEventListener('submit', onMine);
  dom.next.addEventListener('click', () => { if (Date.now() - movedAt > TAP_GAP_MS) advance(); });
  dom.end.addEventListener('click', onEnd);
  dom['mine-end'].addEventListener('click', onEnd);
  dom.close.addEventListener('click', onClose);
  dom['taken-use'].addEventListener('click', () => window.location.reload()); // the reload claims the room
  gameRadios.forEach((radio) => radio.addEventListener('change', () => { setGame(radio.value); render(); }));
  langRadios.forEach((radio) => radio.addEventListener('change', () => { langChosen = true; }));
  langBtns.forEach((btn) => btn.addEventListener('click', () => i18n.setLang(btn.getAttribute('data-ui-lang'))));
  i18n.onChange(render);
  window.setInterval(renderTimer, 250);
  controller = makeRow();
  controller.input.addEventListener('input', renderRows); // one more name or one less: is there room to add?
  setGame(game);
  render();
  if (room) openRoom();
})();
