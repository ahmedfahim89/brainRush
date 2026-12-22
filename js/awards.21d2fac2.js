// Mokh Rush end-of-game awards (US-71): one funny title per contestant, worked out from the closed board
// questions. No DOM and no texts here: game.js turns the keys into English or Arabic.
//   window.BrainRushAwards.pick(ids, winnerId, rounds, topPoints) -> { id: { key, n, cat, right, wrong } }
// rounds, in playing order: [{ points, cat, marks: { id: 'correct' | 'wrong' }, scores: { id: total after it } }]
// Test: node tests/awards.test.js
'use strict';

(function () {
  /** What one contestant did on the board. */
  function statsOf(id, rounds, topPoints) {
    const s = { right: 0, wrong: 0, streak: 0, brave: 0, best: 0, cat: '', behind: 0 };
    const perCat = new Map();
    let run = 0;
    rounds.forEach((r) => {
      s.behind = Math.max(s.behind, Math.max(...Object.values(r.scores)) - r.scores[id]);
      const mark = r.marks[id];
      if (!mark) return;
      if (r.points >= topPoints) s.brave += 1;
      if (mark === 'wrong') {
        s.wrong += 1;
        run = 0;
        return;
      }
      s.right += 1;
      run += 1;
      s.streak = Math.max(s.streak, run);
      const n = (perCat.get(r.cat) || 0) + 1;
      perCat.set(r.cat, n);
      if (n > s.best) {
        s.best = n;
        s.cat = r.cat;
      }
    });
    return s;
  }

  /**
   * Each award goes to whoever has the most of it (first in setup order on a tie), at most one each, the
   * rarest first. An award whose holder already has one is not passed down, so a title is always true.
   */
  function pick(ids, winnerId, rounds, topPoints) {
    const stats = new Map(ids.map((id) => [id, statsOf(id, rounds, topPoints)]));
    const rules = [
      { key: 'comeback', min: topPoints, value: (s, id) => (id === winnerId ? s.behind : 0) },
      { key: 'fire', min: 3, value: (s) => s.streak },
      { key: 'fearless', min: 2, value: (s) => s.brave },
      { key: 'brain', min: 2, value: (s) => s.best },
      { key: 'sharp', min: 2, value: (s) => (s.wrong === 0 ? s.right : 0) },
      { key: 'hasty', min: 3, value: (s) => s.wrong },
    ];
    const awards = {};
    const give = (id, key, n) => {
      const s = stats.get(id);
      awards[id] = { key: key, n: n, cat: s.cat, right: s.right, wrong: s.wrong };
    };
    rules.forEach((rule) => {
      const values = ids.map((id) => rule.value(stats.get(id), id));
      const top = Math.max(...values);
      if (top < rule.min) return;
      const id = ids.find((other, i) => values[i] === top && !awards[other]);
      if (id !== undefined) give(id, rule.key, top);
    });
    ids.forEach((id) => {
      const s = stats.get(id);
      if (!awards[id]) give(id, s.right + s.wrong === 0 ? 'snacks' : 'sport', 0);
    });
    return awards;
  }

  window.BrainRushAwards = { pick: pick };
})();
