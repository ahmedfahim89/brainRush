// Mokh Rush party games (US-72, D-90): the lists the controller's page (js/party.js) and the phones
// (js/party-play.js) both show: the result of a round and the standings, from a view of api/party.php.
// Names and fakes are rendered with textContent.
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

  function optionItem(view, option, notes) {
    return h('li', { className: 'party-option' + (option.real ? ' is-real' : '') }, [
      h('span', { className: 'party-option-text', text: option.text, dir: 'auto', lang: view.lang }),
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

  /** A player under the round: in or not while it runs, the points gained and the total at the result. */
  function playerItem(view, p, i) {
    const done = view.phase === 'result';
    const key = !p.joined ? 'party.noPhone' : !p.playing ? 'party.waits' : p.sent ? 'party.in' : 'party.thinking';
    const item = h('li', { className: 'party-player' + (p.playing && p.sent ? ' is-in' : '') }, [
      h('span', { className: 'party-player-name', text: p.name, dir: 'auto' }),
      h('span', { className: done ? 'party-player-total' : 'party-player-state', text: done ? t('party.sum', { total: p.score }) : t(key) }),
      done ? h('span', { className: 'party-player-gain' + (view.gains[i] > 0 ? ' is-up' : ''), text: t('party.gain', { gain: i18n.ltr('+' + view.gains[i]) }) }) : null,
    ]);
    item.style.borderInlineStartColor = p.color;
    return item;
  }

  const AWARD_ICONS = { // rocket, masks, magnifier, heart with arrow, fishing rod, flushed face, popcorn, handshake
    comeback: 0x1f680, liar: 0x1f3ad, detector: 0x1f50d, fan: 0x1f498, gullible: 0x1f3a3, poker: 0x1f633, snacks: 0x1f37f, sport: 0x1f91d,
  };

  /** "🎭 Master of lies – times their fakes worked: 5" (the server picks it: bluff_awards in api/party.php). */
  function awardLine(view, award) {
    const params = Object.assign({}, award, { name: award.of === null ? '' : iso(view.players[award.of].name) });
    const line = h('span', { className: 'result-award' }, [
      h('strong', { text: String.fromCodePoint(AWARD_ICONS[award.key]) + ' ' + t('party.award.' + award.key, params) }),
    ]);
    line.append(' \u2013 ' + t('party.award.' + award.key + '.fact', params));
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

  return { h: h, optionItem: optionItem, resultOption: resultOption, playerItem: playerItem, standingRows: standingRows };
})();
