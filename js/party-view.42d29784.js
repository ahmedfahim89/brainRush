// Mokh Rush party games (US-72, D-90): the lists the controller's page (js/party.js) and the phones
// (js/party-play.js) both show: the step's title and buttons, the hold button of Who's the Faker? (US-73), the
// bids and the counter of The Big Bid (US-74), the result of a round and the standings, from a view of api/party.php.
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

  /** A number with its sign, on its left in Arabic too; `plus`: also for a gain. */
  function signed(number, plus) {
    return i18n.ltr((number < 0 ? '\u2212' : plus ? '+' : '') + Math.abs(number));
  }

  /** This screen's own player when they are in this round, or null. */
  function activeSeat(view) {
    return view.you !== null && view.players[view.you].playing ? view.you : null;
  }

  function stepTitle(view) {
    if (view.phase === 'end') return t('over.standings');
    if (view.phase === 'deliver') {
      return t(view.bidder === activeSeat(view) ? 'party.title.deliverYou' : 'party.title.deliver', { name: iso(view.players[view.bidder].name), n: view.bid });
    }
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

  /**
   * The Big Bid (US-74): the top bid with the bid buttons, then the count with the judge's buttons. All of it is made
   * once and only relabelled: a poll neither takes the keyboard focus nor moves a button under a finger. A button
   * that does nothing now is aria-disabled, because a disabled one would lose the focus.
   * page: send(entry) for a bid, which may ignore it while another is on its way; submit(entry, step), which resolves
   * once the reply is applied, and refuse(err, step), which shows why not, for the count. Returns the function that
   * draws the part, to be called on every render and when the time is up (its argument).
   */
  function auctionPanel(box, getView, page) {
    const RAISES = [1, 2, 5];
    const BID_MAX = 30; // AUCTION_BID_MAX in api/party.php
    const HOST = -1; // AUCTION_HOST in api/party.php
    const SETTLE_MS = 500; // new numbers or new buttons: nobody has read them yet
    const TAP_GAP_MS = 200; // the second half of a double tap; a quick judge taps every 250 to 350 ms
    const RETRY_MS = 500;
    let shown = '';
    let settledAt = 0;
    let tappedAt = -TAP_GAP_MS;
    let wanted = null; // the judge's { step, count, gaveUp } while the server may not have it yet: shown instead of the view's count
    let saving = false;
    let late = false; // the time is up

    function button(className, act) {
      const node = h('button', { type: 'button', className: 'btn ' + className });
      node.addEventListener('click', (event) => {
        // timeStamp: when it was tapped, also when the page was busy and gets two taps at once
        if (node.getAttribute('aria-disabled') === 'true' || Date.now() < settledAt || event.timeStamp - tappedAt < TAP_GAP_MS) return;
        tappedAt = event.timeStamp;
        act(node);
      });
      return node;
    }

    function countNow() {
      return wanted ? wanted.count : getView().count;
    }

    function judge(count, gaveUp) {
      wanted = { step: getView().step, count: count, gaveUp: gaveUp };
      draw(late);
      save();
    }

    function giveUp() {
      const view = getView();
      if (window.confirm(t('party.gaveUpConfirm', { name: iso(view.players[view.bidder].name) }))) judge(countNow(), true);
    }

    /** Send the latest count until the server has it, one request at a time, then "Gave up". No answer: try again. */
    async function save() {
      if (saving) return;
      saving = true;
      let saved = getView().count; // null: not known
      while (wanted && (wanted.gaveUp || wanted.count !== saved)) {
        const { step, count } = wanted;
        const quit = wanted.gaveUp && count === saved;
        try {
          await page.submit(quit ? { gave_up: true } : { count: count }, step);
          saved = wanted && wanted.step === step ? count : null;
        } catch (err) {
          saved = null;
          if (wanted && !late && (err.status === 0 || err.status >= 500)) {
            await new Promise((resolve) => { window.setTimeout(resolve, RETRY_MS); });
          } else if (wanted) { // else the step is over, and the page shows it
            wanted = null;
            page.refuse(err, step);
          }
        }
      }
      wanted = null;
      saving = false;
      draw(late);
    }

    const status = h('p', { className: 'auction-status', 'aria-live': 'polite' });
    const bids = RAISES.map(() => button('auction-bid', (node) => page.send({ bid: Number(node.value) }))); // what the button says
    const bidLabel = h('p', { className: 'hint', id: box.id + '-label' });
    const bidRow = h('div', { className: 'auction-bids', 'aria-labelledby': bidLabel.id }, bids);
    bidRow.setAttribute('role', 'group');
    const bidPart = h('div', {}, [bidLabel, bidRow]);
    const count = h('p', { className: 'auction-count' });
    const plus = button('btn-primary auction-plus', () => judge(countNow() + 1, false));
    const minus = button('auction-minus', () => judge(countNow() - 1, false));
    const gaveUp = button('btn-danger', giveUp);
    const judgePart = h('div', { className: 'auction-judge' }, [plus, minus, gaveUp]);
    box.append(status, bidPart, count, judgePart);
    box.addEventListener('keydown', (event) => { if (event.repeat && event.key === 'Enter') event.preventDefault(); }); // held down, it is one tap

    function setText(node, text) {
      if (node.textContent !== text) node.textContent = text; // said once by a screen reader
    }

    function able(node, on) {
      node.setAttribute('aria-disabled', String(!on));
    }

    function statusText(view, leads, judging) {
      if (view.phase === 'bid') {
        if (view.bidder === null) return t('party.noBids');
        return leads ? t('party.youLead', { n: view.bid }) : t('party.topBid', { n: view.bid, name: iso(view.players[view.bidder].name) });
      }
      if (judging) return t('party.countingYou', { plus: signed(1, true) });
      if (view.judge === null) return '';
      return view.judge === HOST ? t('party.countingHost') : t('party.counting', { name: iso(view.players[view.judge].name) });
    }

    function draw(timeUp) {
      late = timeUp;
      const view = getView();
      const bidding = Boolean(view) && view.phase === 'bid';
      const delivering = Boolean(view) && view.phase === 'deliver';
      const judging = delivering && view.judge === (view.you === null ? HOST : view.you);
      if (wanted && (!judging || wanted.step !== view.step)) wanted = null;
      box.hidden = !bidding && !delivering;
      if (box.hidden) return;
      const me = activeSeat(view);
      const leads = bidding && me !== null && view.bidder === me;
      const now = [view.step, bidding ? view.bid : judging].join();
      if (now !== shown) {
        shown = now;
        if (!leads) settledAt = Date.now() + SETTLE_MS;
      }
      setText(status, statusText(view, leads, judging));
      bidPart.hidden = !bidding || me === null;
      if (!bidPart.hidden) {
        setText(bidLabel, t('party.yourBid'));
        bids.forEach((node, i) => {
          const bid = view.bid + RAISES[i];
          if (bid > BID_MAX && document.activeElement === node) bids[0].focus();
          node.hidden = bid > BID_MAX;
          node.value = String(bid);
          setText(node, String(bid));
          able(node, !leads && !timeUp);
        });
      }
      count.hidden = !delivering;
      judgePart.hidden = !judging;
      if (delivering) {
        count.setAttribute('aria-live', judging ? 'polite' : 'off');
        setText(count, t('party.countOf', { n: countNow(), total: view.bid }));
      }
      if (judging) {
        const open = !timeUp && countNow() < view.bid && !(wanted && wanted.gaveUp); // reached or given up: only the server is waited for
        setText(plus, signed(1, true));
        plus.setAttribute('aria-label', t('party.plusLabel', { plus: signed(1, true) }));
        able(plus, open);
        setText(minus, signed(-1));
        minus.setAttribute('aria-label', t('party.minusLabel', { minus: signed(-1) }));
        able(minus, open && countNow() > 0);
        setText(gaveUp, t('party.gaveUp'));
        able(gaveUp, open);
      }
    }

    return draw;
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

  /** The bidder with the bid, the count and how it went (US-74). */
  function auctionItems(view) {
    if (view.outcome === 'nobids') return [h('li', { className: 'party-option', text: t('party.nobodyBid') })];
    const note = (text, tag) => h('span', { className: 'party-option-note' + (tag ? ' party-option-tag' : ''), text: text });
    return [optionItem(view, { text: view.players[view.bidder].name, name: true, real: view.outcome === 'delivered' }, [
      note(t('party.outcome.' + view.outcome), true),
      note(t('party.bidResult', { bid: view.bid, count: view.count })),
    ])];
  }

  function resultItems(view) {
    if (view.game === 'auction') return auctionItems(view);
    return view.game === 'imposter' ? fakerItems(view) : view.options.map((o) => resultOption(view, o));
  }

  /** A player under the round: in or not while it runs, the points gained and the total at the result. */
  function playerItem(view, p, i) {
    const done = view.phase === 'result';
    const idle = ['talk', 'guess', 'bid', 'deliver'].indexOf(view.phase) !== -1; // not everyone has one thing to send
    const key = !p.joined ? 'party.noPhone' : !p.playing ? 'party.waits' : idle ? 'party.plays' : p.sent ? 'party.in' : 'party.thinking';
    const item = h('li', { className: 'party-player' + (p.playing && p.sent ? ' is-in' : '') }, [
      h('span', { className: 'party-player-name', text: p.name, dir: 'auto' }),
      h('span', { className: done ? 'party-player-total' : 'party-player-state', text: done ? t('party.sum', { total: signed(p.score) }) : t(key) }),
      done ? h('span', { className: 'party-player-gain' + (view.gains[i] > 0 ? ' is-up' : ''), text: t('party.gain', { gain: signed(view.gains[i], true) }) }) : null,
    ]);
    item.style.borderInlineStartColor = p.color;
    return item;
  }

  const AWARD_ICONS = { // rocket, masks, magnifier, heart with arrow, fishing rod, flushed face, popcorn, handshake; dash, brain, magnifier, siren, compass;
    // flexed arm, loudspeaker, grimace, money with wings, rising chart
    comeback: 0x1f680, liar: 0x1f3ad, detector: 0x1f50d, fan: 0x1f498, gullible: 0x1f3a3, poker: 0x1f633, snacks: 0x1f37f, sport: 0x1f91d,
    escape: 0x1f4a8, thief: 0x1f9e0, detective: 0x1f50d, suspect: 0x1f6a8, astray: 0x1f9ed,
    kept: 0x1f4aa, talk: 0x1f4e2, close: 0x1f62c, spender: 0x1f4b8, raiser: 0x1f4c8,
  };

  /** "🎭 Master of lies – times their fakes worked: 5" (the server picks it: bluff_awards, imposter_awards, auction_awards in api/party.php). */
  function awardLine(view, award) {
    const params = Object.assign({}, award, { name: award.of === null ? '' : iso(view.players[award.of].name) });
    const line = h('span', { className: 'result-award' }, [
      h('strong', { text: String.fromCodePoint(AWARD_ICONS[award.key]) + ' ' + t('party.award.' + award.key, params) }),
    ]);
    const own = view.game !== 'bluff' && (award.key === 'snacks' || award.key === 'sport') ? '.' + view.game : ''; // same title, other facts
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
        h('span', { className: 'jover-score', text: signed(p.score) }),
      ]);
      row.style.borderInlineStartColor = p.color;
      return row;
    });
  }

  return {
    h: h, canSend: canSend, stepTitle: stepTitle, showQuestion: showQuestion, choices: choices, choiceItems: choiceItems, holdWord: holdWord,
    signed: signed, auctionPanel: auctionPanel,
    optionItem: optionItem, resultItems: resultItems, playerItem: playerItem, standingRows: standingRows,
  };
})();
