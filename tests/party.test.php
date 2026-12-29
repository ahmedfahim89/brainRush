<?php
// Party game rules (US-72 to US-74, D-90, and US-77): matching, tidying, options, the vote, the judge, scoring, places. No database needed.
// Run: php tests/party.test.php
if (PHP_SAPI !== 'cli') {
    exit;
}
require __DIR__ . '/../api/party.php';

$checks = 0;
function same($expected, $actual, string $label): void
{
    global $checks;
    $checks++;
    if ($expected !== $actual) {
        fwrite(STDERR, "FAIL: $label\n  expected " . json_encode($expected, JSON_UNESCAPED_UNICODE) . "\n  got      " . json_encode($actual, JSON_UNESCAPED_UNICODE) . "\n");
        exit(1);
    }
}
function matches(string $a, string $b, bool $expected = true): void
{
    same($expected, match_key($a) === match_key($b), "\"$a\" / \"$b\"");
}

// Match key (D-90 e)
matches('Amazon', 'The Amazon');
matches('paris.', 'Paris');
matches('  An   Egg ', 'egg');
matches('Spider-Man', 'spider man');
matches('Pelé', 'Pele');
matches('Paris', "Par\u{200F}is");
matches('Paris', 'London', false);
matches('The', 'A', false);           // an article alone stays
matches('Theatre', 'atre', false);    // "the" only as a word
matches('Anchor', 'chor', false);
matches('أحمد', 'احمد');
matches('إسكندرية', 'اسكندريه');
matches('مصطفى', 'مصطفي');
matches('عُمَان', 'عمان');
matches('القاهرة', 'قاهره');
matches('ألمانيا', 'المانيا');
matches('الألماس', 'ألماس');
matches('الألعاب', 'ألعاب');
matches('١٩٩٨', '1998');
matches('القاهرة', 'الإسكندرية', false);
same(false, match_key('3.5') === match_key('35'), '3.5 is not 35');
same('', match_key(' ?!. '), 'only punctuation has no key');
same('c++', match_key('C++'), 'symbols stay');

// Tidying
same('Canberra', tidy_option(' canberra. '), 'capital first letter, no final full stop');
same('Big red bus', tidy_option("big \t red\u{202E}  bus.."), 'spaces and invisible marks');
same('Élan', tidy_option('élan'), 'accented first letter');
same('القاهرة', tidy_option('القاهرة.'), 'Arabic');
same('U.S.A', tidy_option('U.S.A.'), 'inner full stops stay');

// The real answer and its alternatives
$truth = truth_keys('Cairo (accept Al-Qahira, the City of a Thousand Minarets or Masr)', false);
foreach (['cairo', 'Al Qahira', 'City of a thousand minarets', 'masr.'] as $text) {
    same(true, in_array(match_key($text), $truth, true), "alternative $text");
}
same(false, in_array(match_key('Giza'), $truth, true), 'Giza is a fine fake');
same(false, in_array('', $truth, true), 'no empty key');
$truth = truth_keys('عين لندن (London Eye) (يُقبل: عجلة الألفية، العجلة أو عين التايمز)', true);
foreach (['عين لندن', 'london eye', 'عجلة الألفيه', 'عجلة', 'عين التايمز'] as $text) {
    same(true, in_array(match_key($text), $truth, true), "alternative $text");
}
same(true, in_array(match_key('Keanu Reeves'), truth_keys('Keanu Reeves (accept Reeves, Keanu)', false), true), 'as shown');
same(true, in_array(match_key('Reeves, Keanu'), truth_keys('Keanu Reeves (accept Reeves, Keanu)', false), true), 'uncut alternative');

// Options: merged fakes, missing fakes, fillers
$texts = fn (array $options): array => array_column($options, 'text');
$keys = truth_keys('Canberra', false);
$all = bluff_options('Canberra', $keys, [0 => 'Sydney', 1 => 'Melbourne', 2 => 'Perth', 3 => 'Darwin'], ['Hobart', 'Cairns'], 5);
same(['Canberra', 'Sydney', 'Melbourne', 'Perth', 'Darwin'], $texts($all), 'all fakes in: no filler');
$merged = bluff_options('Canberra', $keys, [0 => 'Sydney', 1 => 'Melbourne', 2 => 'The sydney.', 3 => 'Perth'], ['Hobart', 'Cairns'], 5);
same(['Canberra', 'Sydney', 'Melbourne', 'Perth', 'Hobart'], $texts($merged), 'equal fakes once, one filler');
same([0, 2], $merged[1]['authors'], 'both authors');
same(['Canberra', 'Hobart', 'Cairns'], $texts(bluff_options('Canberra', $keys, [], ['Hobart', 'Cairns'], 9)), 'no fakes: as far as the fillers go');
same(['Canberra', 'hobart', 'Cairns'], $texts(bluff_options('Canberra', $keys, [1 => 'hobart'], ['Hobart', 'Cairns'], 5)), 'a filler equal to a fake is left out');
same(['Canberra', 'Perth'], $texts(bluff_options('Canberra', $keys, [0 => 'canberra', 1 => 'Perth'], [], 5)), 'never two real answers');

// Scoring: the example of the plan (Sara 0, Omar 1, Mona 2, Ali 3)
$options = bluff_options('Canberra', $keys, [0 => 'Sydney', 1 => 'Melbourne', 2 => 'Perth', 3 => 'Kangaroo City'], [], 5);
$done = bluff_picked($options, [0 => 0, 1 => 1, 2 => 1, 3 => 3]);
same([400, 0, 100, 0], bluff_gains($done, 4), 'truth +200, each fooled player +100');
same([1, 2], $done[1]['pickers'], 'who picked Sydney');
same([0, 0, 0, 0], bluff_gains(bluff_picked($options, []), 4), 'no picks');
same([0, 0, 0, 0], bluff_gains(bluff_picked($options, [0 => 1, 1 => 9]), 4), 'an own fake or a wrong number does not count');
$done = bluff_picked($merged, [0 => 4, 1 => 1, 2 => 0, 3 => 1]);
same([200, 0, 400, 0], bluff_gains($done, 4), 'a merged fake pays every author, a filler nobody');

// Places
same([1, 3, 1, 4], party_places([300, 100, 300, -5]), 'ties share a place');
same([1, 1, 1], party_places([0, 0, 0]), 'all equal');

// Awards
$round = fn (array $scores, array ...$options): array => ['scores' => $scores, 'options' => array_map(fn (array $o): array => ['real' => $o[0], 'authors' => $o[1], 'pickers' => $o[2]], $options)];
$titles = fn (?array $awards): array => array_column($awards, 'key');
same(null, bluff_awards([], 3), 'no round, no awards');
$plain = $round([200, 100, 0, 0], [true, [], [0]], [false, [1], [2]], [false, [0], []], [false, [2], []]); // 0 finds it, 1 fools 2, 3 is away
$awards = bluff_awards([$plain, $plain, $plain], 4);
same(['detector', 'liar', 'fan', 'snacks'], $titles($awards), 'a title each');
same([3, 1], [$awards[2]['n'], $awards[2]['of']], 'the fan of 1, three times');
same(['sport', 'sport', 'sport', 'snacks'], $titles(bluff_awards([$plain], 4)), 'too little for a title');
$late = $round([900, 600, 0, 0], [true, [], [0]], [false, [0], [1, 2]]);
$awards = bluff_awards([$round([0, 600, 0, 0], [true, [], [1]]), $late], 4);
same(['comeback', 600], [$awards[0]['key'], $awards[0]['n']], 'behind by 600, then alone at the top');
$tied = $round([600, 600, 0, 0], [true, [], [0]]);
same(false, in_array('comeback', $titles(bluff_awards([$round([0, 600, 0, 0]), $tied], 4)), true), 'no comeback on a shared first place');
$sad = $round([0, 0, 0, 0], [false, [0], []], [false, [], [1]]); // a filler fools 1; nobody believes 0
same(['poker', 'gullible', 'snacks', 'snacks'], $titles(bluff_awards([$sad, $sad, $sad], 4)), 'poker face, and a filler has no fan club');
$both = $round([400, 100, 0, 0], [true, [], [0]], [false, [0], [1]], [false, [1], [2]]);
same(['liar', 'fan', 'gullible', 'snacks'], $titles(bluff_awards([$both, $both, $both], 4)), 'the lie detector is not passed down');

// ---------- Who's the Faker? (US-73) ----------

// The vote and the points: 0 is the faker
same(true, imposter_caught([1, 0, 0, null], 0), 'a clear catch');
same(true, imposter_caught([null, 0, null, null], 0), 'one vote is enough');
same(false, imposter_caught([1, 0, 1, 0], 0), 'a tie is an escape');
same(false, imposter_caught([1, 2, 1, 0], 0), 'someone else on top');
same(false, imposter_caught([null, null, null, null], 0), 'no votes');
same([0, 100, 100, 0], imposter_gains([1, 0, 0, null], 0, true, false), 'caught, no or a wrong guess');
same([100, 100, 100, 0], imposter_gains([1, 0, 0, null], 0, true, true), 'caught, the right word');
same([200, 100, 0, 100], imposter_gains([1, 0, 1, 0], 0, false, false), 'an escape pays the faker and the right votes');
same([0, 0, 200], imposter_gains([null, null, null], 2, false, false), 'nobody voted');

// Self-votes, votes for someone outside the round and guesses are refused before the points: tests/party-secrets.test.php

// Drawing a word
$words = [];
foreach (['Food' => 5, 'Places' => 4, 'Jobs' => 3] as $theme => $n) {
    for ($i = 1; $i <= $n; $i++) {
        $words[] = ['id' => (string) (count($words) + 1), 'text' => "$theme $i", 'theme' => $theme];
    }
}
$drawn = [];
for ($i = 0; $i < 300; $i++) {
    $q = imposter_draw($words, []);
    $drawn[$q['id']] = true;
    $good = count($q['choices']) === 4 && count(array_unique($q['choices'])) === 4 && in_array($q['word'], $q['choices'], true) &&
        array_filter($q['choices'], fn (string $w): bool => strpos($w, $q['text'] . ' ') !== 0) === [];
    if (!$good || $q['text'] === 'Jobs') {
        same(true, false, '4 different words of one theme with 4 or more: ' . json_encode($q));
    }
}
same(9, count($drawn), 'every word of the themes with 4 or more comes up');
$sorted = function (array $list): array { sort($list); return $list; };
for ($i = 0; $i < 50; $i++) { // Food 1 is played: it is not among the choices of the other four
    $q = imposter_draw($words, [1, 6, 7, 8, 9]);
    same(['Food 2', 'Food 3', 'Food 4', 'Food 5'], $sorted($q['choices']), 'no played word while the theme has enough others');
}
$q = imposter_draw($words, [1, 2, 3, 6, 7, 8, 9]);
same(true, in_array($q['word'], ['Food 4', 'Food 5'], true) && !array_diff(['Food 4', 'Food 5'], $q['choices']), 'played words only fill the gap');
same(null, imposter_draw($words, range(1, 9)), 'only a theme with 3 words is left');
same(null, imposter_draw([], []), 'no words at all');

// Awards. A round: faker, votes, caught, right, scores
$round = fn (int $faker, array $votes, bool $caught, ?bool $right, array $scores): array => compact('faker', 'votes', 'caught', 'right', 'scores');
same(null, imposter_awards([], 3), 'no round, no awards');
$got = imposter_awards([$round(0, [1, 0, 1, null], false, null, [200, 100, 0, 0])], 4);
same(['escape', 'sport', 'sport', 'snacks'], $titles($got), 'an escape, and the rest');
same(['key' => 'sport', 'n' => 0, 'of' => null, 'found' => 1, 'escaped' => 0], $got[1], 'the fields of an award');
$caught = $round(0, [1, 0, 1, 0], true, true, [100, 100, 0, 100]);
$got = imposter_awards([$caught, $caught, $caught], 4);
same(['thief', 'detective', 'astray', 'sport'], $titles($got), 'word thief, detective (the first name on a tie), led astray');
same([3, 3, 3], [$got[0]['n'], $got[1]['n'], $got[2]['n']], 'how often');
$framed = $round(0, [3, 3, 3, null], false, null, [200, 0, 0, 0]);
same(['escape', 'astray', 'sport', 'suspect'], $titles(imposter_awards([$framed, $framed, $framed], 4)), 'usual suspect; the faker\'s own votes are not astray');
$onlyFaker = $round(1, [null, 0, null], false, null, [0, 200, 0]);
same(['suspect', 'escape', 'snacks'], $titles(imposter_awards([$onlyFaker, $onlyFaker, $onlyFaker], 3)), 'the faker\'s votes make a suspect');
same('sport', imposter_awards([$round(0, [null, 0, null], true, false, [0, 100, 0])], 3)[0]['key'], 'a wrong guess is taking part');
$got = imposter_awards([$round(1, [2, 0, 0], false, null, [0, 300, 0]), $round(0, [1, 2, 1], false, null, [400, 300, 0])], 3);
same(['comeback', 300], [$got[0]['key'], $got[0]['n']], 'comeback before escape artist');
same('escape', $got[1]['key'], 'escape artist');

// ---------- The Big Bid (US-74) ----------

// Who counts: 0 is the controller when they play
same(AUCTION_HOST, auction_judge(false, 0, [0, 1, 2]), 'a controller who only runs the page always counts');
same(AUCTION_HOST, auction_judge(false, 2, []), 'also with every phone gone');
same(0, auction_judge(true, 2, [0, 1, 2]), 'the controller counts');
same(1, auction_judge(true, 0, [0, 1, 2]), 'the controller is the bidder: the next one');
same(3, auction_judge(true, 0, [0, 3, 4]), 'the next one who is still there');
same(1, auction_judge(true, 2, [1, 2, 3]), 'the controller is released');
same(3, auction_judge(true, 2, [2, 3]), 'never the bidder');
same(null, auction_judge(true, 0, [0]), 'only the bidder is left');
same(null, auction_judge(true, 0, []), 'nobody is left');

// Leaving a step
$at = fn (string $phase, bool $plays = true): array => ['phase' => $phase, 'deadline' => 1000, 'question' => ['plays' => $plays, 'bidder' => 0]];
same([false, true], [auction_ready($at('bid'), [0, 1], 1000), auction_ready($at('bid'), [0, 1], 1001)], 'the bidding ends at 0, without a grace');
same([false, true], [auction_ready($at('deliver'), [0, 1], 3000), auction_ready($at('deliver'), [0, 1], 3001)], 'the delivery has 2 s more');
same([true, false], [auction_ready($at('deliver'), [0], 0), auction_ready($at('deliver', false), [0], 0)], 'nobody left to count');

// Points: for the bidder alone
same([0, 70, 0], auction_gains(1, 7, 'delivered', 3), 'delivered');
same([0, -70, 0], auction_gains(1, 7, 'failed', 3), 'failed');
same([0, 0, 0], auction_gains(1, 7, 'nojudge', 3), 'nobody to count');
same([0, 0, 0], auction_gains(null, 0, 'nobids', 3), 'no bids');
same([3, 1, 2], party_places([-70, 0, -10]), 'places below 0');

// Awards. A round: bidder, bid, count, outcome, bids, scores
$round = fn (?int $bidder, int $bid, int $count, string $outcome, array $bids, array $scores): array => compact('bidder', 'bid', 'count', 'outcome', 'bids', 'scores');
same(null, auction_awards([], 3), 'no round, no awards');
$none = $round(null, 0, 0, 'nobids', [0, 0, 0], [0, 0, 0]);
same(['snacks', 'snacks', 'snacks'], $titles(auction_awards([$none], 3)), 'a round without bids');
$got = auction_awards([$round(0, 5, 5, 'delivered', [2, 1, 0], [50, 0, 0])], 3);
same(['sport', 'sport', 'snacks'], $titles($got), 'too little for a title');
same(['key' => 'sport', 'n' => 0, 'of' => null, 'won' => 1, 'kept' => 1], $got[0], 'the fields of an award');
$kept = $round(0, 5, 5, 'delivered', [2, 3, 0, 0], [50, 0, 0, 0]);
$failed = $round(2, 8, 2, 'failed', [0, 0, 1, 0], [50, 0, -80, 0]);
$got = auction_awards([$kept, $kept, $failed, $failed], 4);
same(['kept', 'raiser', 'talk', 'snacks'], $titles($got), 'keeps their word, just raising the price, all talk');
same([2, 6, 2], [$got[0]['n'], $got[1]['n'], $got[2]['n']], 'how often');
same('sport', auction_awards([$round(0, 5, 5, 'delivered', [1, 4, 0], [50, 0, 0])], 3)[1]['key'], '4 bids are not raising the price');
$close = $round(1, 6, 5, 'failed', [0, 1, 0], [0, -60, 0]);
$big = $round(2, 10, 10, 'delivered', [0, 0, 1], [0, -60, 100]);
same(['snacks', 'close', 'spender'], $titles(auction_awards([$close, $big], 3)), 'so close, big spender');
same('sport', auction_awards([$round(1, 9, 0, 'nojudge', [0, 1, 0], [0, 0, 0])], 3)[1]['key'], 'a bid of 9 is not big, and nobody to count is no failure');
$got = auction_awards([$round(1, 20, 1, 'failed', [0, 1], [100, -200]), $round(1, 30, 30, 'delivered', [0, 1], [100, 110])], 2);
same(['comeback', 300], [$got[1]['key'], $got[1]['n']], 'a comeback from below 0');

// ---------- Meen Fina? (US-75) ----------

same([1], fina_top([1, 1, 0, null]), 'one top choice');
same([1, 0], fina_top([1, 1, 0, 0]), 'a tie at the top');
same([], fina_top([1, 2, 0]), 'nobody has 2 votes');
same([], fina_top([null, null, 1]), 'one vote is not a majority');
same([], fina_top([null, null, null]), 'no votes');
same([0], fina_top([0, 0, null]), 'a vote for yourself counts');

// Awards. A round: votes, top, scores
$round = fn (array $votes, array $scores): array => ['votes' => $votes, 'top' => fina_top($votes), 'scores' => $scores];
same(null, fina_awards([], 3), 'no round, no awards');
$got = fina_awards([$round([1, 1, null], [100, 100, 0])], 3);
same(['sport', 'sport', 'snacks'], $titles($got), 'too little for a title');
same(['key' => 'sport', 'n' => 0, 'of' => null, 'found' => 1, 'got' => 2], $got[1], 'the fields of an award');
$same = $round([1, 2, 1, 3], [100, 0, 100, 0]);
$got = fina_awards([$same, $same, $same, $same], 4);
same(['knows', 'star', 'sport', 'ownfan'], $titles($got), 'knows us all (the first name on a tie), star of the show, own biggest fan');
same([4, 8, 4], [$got[0]['n'], $got[1]['n'], $got[3]['n']], 'how often');
$got = fina_awards([$same, $same, $same], 4);
same(['sport', 'star', 'sport', 'ownfan'], $titles($got), '3 votes for the top choice are not enough');
$odd = $round([1, 1, 0, 1], [100, 100, 0, 100]);
same('mind', fina_awards([$odd, $odd, $odd], 4)[2]['key'], 'a mind of their own');
$got = fina_awards([$round([null, null, 0], [0, 300, 0]), $round([1, 0, 1], [400, 300, 100])], 3);
same(['comeback', 300], [$got[0]['key'], $got[0]['n']], 'behind by 300, then alone at the top');

// ---------- Head to Head (US-77) ----------

$log = fn (array ...$rounds): array => array_map(fn (array $right): array => ['right' => $right], $rounds);
same(['scores' => [0, 0], 'hearts' => [3, 3]], duel_standing([], 2), 'the start');
same(['scores' => [2, 1], 'hearts' => [3, 2]], duel_standing($log([true, true], [true, false]), 2), 'a miss costs a heart');
same(['scores' => [3, 0], 'hearts' => [3, 0]], duel_standing($log([true, false], [true, false], [true, false]), 2), 'three misses');
$draw = duel_standing($log([false, false], [true, true], [false, false], [false, false]), 2);
same(['scores' => [1, 1], 'hearts' => [0, 0]], $draw, 'the last heart together');
same([1, 1], party_places($draw['scores']), 'is a draw');

echo "OK: $checks checks\n";
