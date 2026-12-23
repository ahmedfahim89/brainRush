// Mokh Rush party games (US-72, D-90): the lists the controller's page (js/party.js) and the phones
// (js/party-play.js) both show: the step's title and buttons, the hold button of Who's the Faker? (US-73), the
// result of a round and the standings, from a view of api/party.php.
// Names, words and fakes are rendered with textContent.
'use strict';

window.PartyView = (function () {
  const i18n = window.BrainRushI18n;
  const t = i18n.t;
  const iso = i18n.iso;

  function h(tag, props, children) {
    const node = document.createElement(tag);
    Object.keys(props || {}).forEach((key) => {
      if (key === 'text') node.textContent = props[key];
      else if (key.indexOf('-') !== -1) node.setAttribute(key, props[key]);
      else node[key] = props[key];
    });
    (children || []).forEach((child) => { if (child) node.appendChild(child); });
    return node;
  }

  /** "X, Y and Z"; each name keeps its own direction in Arabic. */
  function joinNames(view, indexes) {
    const list = indexes.map((i) => iso(view.players[i].name));
    if (list.length < 2) return list.join('');
    return list.slice(0, -1).join(t('list.sep')) + t('list.and') + list[list.length - 1];
  }

  /** This player may still send something: at the last chance only the caught faker (the server checks it too). */
  function canSend(view) {
    if (view.you === null || !view.players[view.you].playing || view.mine !== null) return false;
    return ['write', 'pick', 'vote'].indexOf(view.phase) !== -1 || (view.phase === 'guess' && view.you === view.faker);
  }

  function stepTitle(view) {
    if (view.phase === 'end') return t('over.standings');
    if (view.phase !== 'guess') return t('party.title.' + view.phase);
    if (view.you === view.faker && view.players[view.you].playing) return t('party.title.guessYou');
    return t('party.title.guess', { name: iso(view.players[view.faker].name) });
  }

  /** The question, or the theme of Who's the Faker? inside a sentence of the interface language. */
  function showQuestion(node, view) {
    const lang = view.game === 'imposter' ? i18n.lang() : view.lang;
    node.hidden = view.phase === 'end';
    node.textContent = view.game === 'imposter' && view.question ? t('party.theme', { theme: iso(view.question) }) : view.question || '';
    node.lang = lang;
    node.dir = lang === 'ar' ? 'rtl' : 'ltr';
  }

  /** What can be tapped at this step: { value, text, own, name }. The vote leaves out the player themselves. */
  function choices(view) {
    if (view.phase === 'vote') return view.candidates.filter((i) => i !== view.you).map((i) => ({ value: i, text: view.players[i].name, name: true }));
    if (view.phase !== 'pick' && view.phase !== 'guess') return [];
    return (view.options || []).map((o, i) => ({ value: i, text: o.text, own: o.own }));
  }

  /** A button per choice; `send` gets the entry. */
  function choiceItems(view, locked, send) {
    return choices(view).map((o) => h('li', {}, [
      h('button', {
        type: 'button',
        className: 'btn play-option' + (view.mine === o.value ? ' is-picked' : ''),
        disabled: Boolean(locked || o.own),
        onclick: () => send({ option: o.value }),
      }, [
        h('span', { className: 'play-option-text', text: o.text, dir: 'auto', lang: o.name ? '' : view.lang }),
        o.own ? h('span', { className: 'play-option-tag', text: t('party.own') }) : null,
      ]),
    ]));
  }

  /**
   * The hold button (US-73): `out` shows the word, or that this player is the faker, only while `button` is held.
   * Until then nothing on the page depends on the role. A click without a press (a screen reader) shows it for 3 s.
   * getView gives the current view; returns the function that draws the part, to be called on every render.
   */
  function holdWord(box, button, out, getView) {
    const SHOW_MS = 3000;
    const CLICK_GAP_MS = 500; // a click this soon after a press belongs to it
    const VIRTUAL_MS = 100; // a screen reader lets go at once
    let pressedAt = 0;
    let virtual = false; // the last press came from a screen reader
    let timer = null;

    function hide() {
      window.clearTimeout(timer);
      out.textContent = '';
      button.classList.remove('is-held');
    }

    function show() {
      const view = getView();
      if (!view || !view.secret) return;
      window.clearTimeout(timer);
      out.lang = view.secret.faker ? i18n.lang() : view.lang;
      out.textContent = view.secret.faker ? t('party.youAreFaker') : view.secret.word;
      button.classList.add('is-held');
    }

    /** VoiceOver and TalkBack send a whole press before their click: a point without a size, or a mouse without pressure. */
    function isVirtual(event) {
      return (event.width === 0 && event.height === 0) ||
        (event.pointerType === 'mouse' && event.width === 1 && event.height === 1 && event.pressure === 0);
    }

    function onKey(event) {
      if (event.key !== ' ' && event.key !== 'Enter') return;
      event.preventDefault(); // no click after it
      virtual = false;
      pressedAt = Date.now();
      if (event.type === 'keyup') hide();
      else if (!event.repeat) show();
    }

    button.addEventListener('pointerdown', (event) => {
      if (event.button !== 0) return;
      // a touch is captured by the button: let it go, or sliding off it gives no pointerleave
      if (button.hasPointerCapture(event.pointerId)) button.releasePointerCapture(event.pointerId);
      pressedAt = Date.now();
      virtual = isVirtual(event);
      show();
    });
    button.addEventListener('pointerup', () => {
      // some phones give a finger no size either: a real hold must stay hidden after it
      if (Date.now() - pressedAt >= VIRTUAL_MS) virtual = false;
      pressedAt = Date.now();
      hide();
    });
    ['pointercancel', 'pointerleave', 'blur'].forEach((name) => button.addEventListener(name, hide));
    button.addEventListener('keydown', onKey);
    button.addEventListener('keyup', onKey);
    button.addEventListener('click', () => {
      if (!virtual && Date.now() - pressedAt < CLICK_GAP_MS) return;
      show();
      timer = window.setTimeout(hide, SHOW_MS);
    });
    box.addEventListener('contextmenu', (event) => event.preventDefault());
    window.addEventListener('blur', hide);
    window.addEventListener('pagehide', hide);
    document.addEventListener('visibilitychange', hide);

    return () => {
      const view = getView();
      box.hidden = !view || !view.secret;
      if (box.hidden) hide(); // the step can end while the button is held
    };
  }

  function optionItem(view, option, notes) {
    return h('li', { className: 'party-option' + (option.real ? ' is-real' : '') }, [
      h('span', { className: 'party-option-text', text: option.text, dir: 'auto', lang: option.name ? '' : view.lang }),
    ].concat(notes));
  }

  function resultOption(view, o) {
    const by = o.real ? t('party.real') : o.authors.length ? t('party.by', { names: joinNames(view, o.authors) }) : t('party.filler');
    const picked = o.pickers.length ? t('party.pickedBy', { names: joinNames(view, o.pickers) }) : t('party.pickedNone');
    return optionItem(view, o, [
      h('span', { className: 'party-option-note party-option-tag', text: by }),
      h('span', { className: 'party-option-note', text: picked }),
    ]);
  }

  /** The faker with how it went, the word, and who voted for whom. */
  function fakerItems(view) {
    const note = (text, tag) => h('span', { className: 'party-option-note' + (tag ? ' party-option-tag' : ''), text: text });
    const right = view.guess === view.word;
    const end = !view.caught ? t('party.escaped') : view.guess === null ? t('party.caughtNoGuess')
      : t(right ? 'party.caughtRight' : 'party.caughtWrong', { word: iso(view.guess) });
    const voted = view.players.map((p, i) => view.votes.map((vote, who) => (vote === i ? who : -1)).filter((who) => who !== -1));
    const items = voted.map((who, i) => (who.length ? optionItem(view, { text: view.players[i].name, name: true }, [note(t('party.votedBy', { names: joinNames(view, who) }))]) : null));
    return [
      optionItem(view, { text: view.players[view.faker].name, name: true, real: true }, [note(t('party.theFaker'), true), note(end)]),
      optionItem(view, { text: view.word }, [note(t('party.theWord'))]),
    ].concat(items.filter(Boolean), view.votes.every((vote) => vote === null) ? [h('li', { className: 'party-option', text: t('party.noVotes') })] : []);
  }

  function resultItems(view) {
    return view.game === 'imposter' ? fakerItems(view) : view.options.map((o) => resultOption(view, o));
  }

  /** A player under the round: in or not while it runs, the points gained and the total at the result. */
  function playerItem(view, p, i) {
    const done = view.phase === 'result';
    const idle = view.phase === 'talk' || view.phase === 'guess'; // nobody, or only the faker, has something to send
    const key = !p.joined ? 'party.noPhone' : !p.playing ? 'party.waits' : idle ? 'party.plays' : p.sent ? 'party.in' : 'party.thinking';
    const item = h('li', { className: 'party-player' + (p.playing && p.sent ? ' is-in' : '') }, [
      h('span', { className: 'party-player-name', text: p.name, dir: 'auto' }),
      h('span', { className: done ? 'party-player-total' : 'party-player-state', text: done ? t('party.sum', { total: p.score }) : t(key) }),
      done ? h('span', { className: 'party-player-gain' + (view.gains[i] > 0 ? ' is-up' : ''), text: t('party.gain', { gain: i18n.ltr('+' + view.gains[i]) }) }) : null,
    ]);
    item.style.borderInlineStartColor = p.color;
    return item;
  }

  const AWARD_ICONS = { // rocket, masks, magnifier, heart with arrow, fishing rod, flushed face, popcorn, handshake; dash, brain, magnifier, siren, compass
    comeback: 0x1f680, liar: 0x1f3ad, detector: 0x1f50d, fan: 0x1f498, gullible: 0x1f3a3, poker: 0x1f633, snacks: 0x1f37f, sport: 0x1f91d,
    escape: 0x1f4a8, thief: 0x1f9e0, detective: 0x1f50d, suspect: 0x1f6a8, astray: 0x1f9ed,
  };

  /** "🎭 Master of lies – times their fakes worked: 5" (the server picks it: bluff_awards, imposter_awards in api/party.php). */
  function awardLine(view, award) {
    const params = Object.assign({}, award, { name: award.of === null ? '' : iso(view.players[award.of].name) });
    const line = h('span', { className: 'result-award' }, [
      h('strong', { text: String.fromCodePoint(AWARD_ICONS[award.key]) + ' ' + t('party.award.' + award.key, params) }),
    ]);
    const own = view.game === 'imposter' && (award.key === 'snacks' || award.key === 'sport') ? '.imposter' : ''; // same title, other facts
    line.append(' \u2013 ' + t('party.award.' + award.key + '.fact' + own, params));
    return line;
  }

  function standingRows(view) {
    return view.players.map((p, i) => Object.assign({ award: view.awards && view.awards[i], me: i === view.you }, p)).sort((a, b) => a.place - b.place).map((p) => {
      const row = h('li', { className: 'jover-row' + (p.me ? ' is-me' : '') + (p.place === 1 ? ' is-winner' : '') }, [
        h('span', { className: 'jover-rank', text: p.place + '.' }),
        h('span', { className: 'party-standing' }, [
          h('span', { className: 'jover-name', text: p.name, dir: 'auto' }),
          p.award ? awardLine(view, p.award) : null,
        ]),
        h('span', { className: 'jover-score', text: String(p.score) }),
      ]);
      row.style.borderInlineStartColor = p.color;
      return row;
    });
  }

  return {
    h: h, canSend: canSend, stepTitle: stepTitle, showQuestion: showQuestion, choices: choices, choiceItems: choiceItems, holdWord: holdWord,
    optionItem: optionItem, resultItems: resultItems, playerItem: playerItem, standingRows: standingRows,
  };
})();
