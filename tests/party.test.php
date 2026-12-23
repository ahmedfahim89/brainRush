<?php
// Bluff rules (US-72, D-90): matching, tidying, options, scoring, places. No database needed.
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

echo "OK: $checks checks\n";
