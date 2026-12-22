// End-of-game awards (US-71). Run: node tests/awards.test.js
'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');

const dir = path.join(__dirname, '..', 'js');
const file = fs.readdirSync(dir).find((f) => /^awards\.([0-9a-f]{8}\.)?js$/.test(f)); // the hook hashes the name
global.window = {};
require(path.join(dir, file));
const pick = window.BrainRushAwards.pick;

/** Rounds from [points, cat, marks]; the scores follow from the marks. */
function rounds(ids, list) {
  const total = {};
  ids.forEach((id) => { total[id] = 0; });
  return list.map(([points, cat, marks]) => {
    Object.keys(marks).forEach((id) => { total[id] += marks[id] === 'correct' ? points : -points; });
    return { points, cat, marks, scores: { ...total } };
  });
}
const C = 'correct';
const W = 'wrong';
const keys = (awards) => Object.values(awards).map((a) => a.key);

// Behind by 1000, then wins: the comeback; the other tried the 500s
let a = pick([1, 2], 1, rounds([1, 2], [[500, 'A', { 2: C }], [500, 'B', { 2: C }], [500, 'A', { 1: C }], [400, 'A', { 1: C }], [300, 'A', { 1: C }]]), 500);
assert.deepStrictEqual(keys(a), ['comeback', 'fearless']);
assert.strictEqual(a[1].n, 1000);

// 3 in a row beats the category title; an unanswered question does not break the run, a wrong one does
a = pick([1, 2], 1, rounds([1, 2], [[100, 'A', { 1: C }], [100, 'B', {}], [100, 'A', { 1: C }], [100, 'C', { 1: C }]]), 500);
assert.deepStrictEqual(keys(a), ['fire', 'snacks']);
a = pick([1, 2], 1, rounds([1, 2], [[100, 'A', { 1: C }], [100, 'A', { 1: W }], [100, 'A', { 1: C }], [100, 'C', { 1: C, 2: W }]]), 500);
assert.deepStrictEqual(keys(a), ['brain', 'sport']);
assert.strictEqual(a[1].cat, 'A');

// Not passed down: contestant 2 has no wrong answers but fewer right than 1, who already has a title
a = pick([1, 2], 1, rounds([1, 2], [[100, 'A', { 1: C }], [100, 'B', { 1: C }], [100, 'C', { 1: C }], [100, 'A', { 2: C }], [100, 'B', { 2: C }]]), 500);
assert.deepStrictEqual(keys(a), ['fire', 'sport']);

// Many wrong answers; no sole winner (a tie) never earns the comeback
a = pick([1, 2], null, rounds([1, 2], [[100, 'A', { 1: W, 2: W }], [100, 'B', { 1: W }], [100, 'C', { 1: W }]]), 100);
assert.ok(!keys(a).includes('comeback'));
a = pick([1, 2], 2, rounds([1, 2], [[100, 'A', { 1: W }], [100, 'B', { 1: W }], [100, 'C', { 1: W }]]), 500);
assert.deepStrictEqual(keys(a), ['hasty', 'snacks']);

console.log('awards: all tests passed');
