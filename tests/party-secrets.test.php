<?php
// Bluff over HTTP (US-72): plays full games as a host with 3 and 8 phones and checks every reply at every step.
// Fails if the real answer or an author of a fake reaches anyone before the result.
// Run: php tests/party-secrets.test.php http://localhost:8024 [http://localhost:8025]
//   The second address (another server on the same database) lets two party_advance calls run at the same time;
//   php -S answers one request at a time, so with one address that check is only one call after the other.
// Needs the same database as the server: it reads game_rooms.party to know the secrets, and moves a deadline.
if (PHP_SAPI !== 'cli') {
    exit;
}
require __DIR__ . '/../api/party.php';
restore_exception_handler(); // db.php's handler would turn a failure into a JSON reply

const VIEW = ['now', 'you', 'players', 'game', 'phase', 'step', 'round', 'rounds', 'lang'];
const VIEW_OF = [
    'lobby' => [],
    'write' => ['question', 'deadline', 'ready', 'mine'],
    'pick' => ['question', 'deadline', 'ready', 'mine', 'options'],
    'result' => ['question', 'options', 'gains'],
    'end' => ['awards'],
];
const PLAYER = ['name', 'color', 'joined', 'score', 'place', 'playing', 'sent'];

$bases = array_map(fn (string $url): string => rtrim($url, '/') . '/api/rooms.php?action=', array_slice($argv, 1));
if (!$bases) {
    fwrite(STDERR, "Usage: php tests/party-secrets.test.php <base URL> [<second base URL>]\n");
    exit(2);
}
$checks = 0;
$dumps = 0;
$codes = [];
$places = []; // where the real answer was listed, round by round
register_shutdown_function(function () use (&$codes): void { // also after a failure: no room is left behind
    foreach ($codes as $code) {
        db()->prepare('DELETE FROM game_rooms WHERE code = ?')->execute([$code]);
    }
});

function ok(bool $true, string $label, $data = null): void
{
    global $checks;
    $checks++;
    if (!$true) {
        fwrite(STDERR, "FAIL: $label\n" . ($data === null ? '' : '  ' . json_encode($data, JSON_UNESCAPED_UNICODE) . "\n"));
        exit(1);
    }
}

function request(string $action, ?array $body, array $headers = [], int $server = 0)
{
    global $bases;
    $curl = curl_init($bases[$server % count($bases)] . $action);
    curl_setopt_array($curl, [CURLOPT_RETURNTRANSFER => true, CURLOPT_HTTPHEADER => $headers, CURLOPT_TIMEOUT => 20]);
    if ($body !== null) {
        curl_setopt_array($curl, [CURLOPT_POSTFIELDS => json_encode($body), CURLOPT_HTTPHEADER => array_merge($headers, ['Content-Type: application/json'])]);
    }
    return $curl;
}

/** [status, decoded body] */
function call(string $action, ?array $body = null, array $headers = []): array
{
    $curl = request($action, $body, $headers);
    $raw = curl_exec($curl);
    ok(is_string($raw), "$action: no answer from the server");
    return [curl_getinfo($curl, CURLINFO_HTTP_CODE), json_decode($raw, true)];
}

function expect(int $status, array $reply, string $label, ?string $reason = null): array
{
    ok($reply[0] === $status && ($reason === null || ($reply[1]['reason'] ?? null) === $reason), "$label: expected $status $reason", $reply);
    return $reply[1];
}

function secrets(array $room): array
{
    $stmt = db()->prepare('SELECT party FROM game_rooms WHERE code = ?');
    $stmt->execute([$room['code']]);
    return json_decode($stmt->fetchColumn(), true);
}

function host(array $room, array $more = []): array
{
    return ['code' => $room['code'], 'host_token' => $room['token'], 'session' => $room['session'], 'device_token' => $room['seat'] ?? null] + $more;
}

function new_room(int $names, bool $controller = false): array
{
    global $codes;
    $contestants = [];
    for ($i = 0; $i < $names; $i++) {
        $contestants[] = ['name' => "Guest $i", 'color' => '#e5484d'];
    }
    $session = bin2hex(random_bytes(16));
    $made = expect(201, call('party_create', ['contestants' => $contestants, 'session' => $session, 'controller' => $controller]), 'party_create');
    ok(array_keys($made) === array_merge(['code', 'host_token'], $controller ? ['device_token'] : []), 'party_create reply', $made);
    $codes[] = $made['code'];
    return ['code' => $made['code'], 'token' => $made['host_token'], 'session' => $session, 'names' => $names, 'phones' => $controller ? [$made['device_token']] : []] + ($controller ? ['seat' => $made['device_token']] : []);
}

function join_phone(array &$room, int $i): void
{
    $room['phones'][$i] = expect(200, call('join', ['code' => $room['code'], 'contestant' => $i]), "join $i")['device_token'];
}

function host_view(array $room): array
{
    return expect(200, call("party_state&code={$room['code']}&session={$room['session']}", null, array_merge(['X-Host-Token: ' . $room['token']], isset($room['seat']) ? ['X-Device-Token: ' . $room['seat']] : [])), 'host view');
}

function phone_view(array $room, int $i): array
{
    return expect(200, call("party_state&code={$room['code']}", null, ['X-Device-Token: ' . $room['phones'][$i]]), "phone $i view");
}

/** Every text in a reply, without the question (it may mention the answer by itself). */
function texts(array $reply): array
{
    unset($reply['question']);
    $all = [];
    array_walk_recursive($reply, function ($value) use (&$all): void {
        if (is_string($value)) {
            $all[] = match_key($value);
        }
    });
    return $all;
}

/** One party view, whoever got it. */
function check_view(array $view, ?int $you, array $party, array $fakes): void
{
    $phase = $party['phase'];
    $who = $you === null ? 'host' : "phone $you";
    ok(array_keys($view) === array_merge(VIEW, VIEW_OF[$phase]), "$who gets only the known fields at $phase", array_keys($view));
    ok($view['you'] === $you && $view['phase'] === $phase && $view['step'] === $party['step'], "$who is at the current step", $view);
    foreach ($view['players'] as $i => $player) {
        ok(array_keys($player) === PLAYER, "$who gets only the known player fields", $player);
        ok($player['score'] === $party['scores'][$i], "$who sees the totals", $view['players']);
    }
    if ($phase === 'end') {
        ok(count($view['awards']) === count($view['players']), "$who gets one award each", $view['awards']);
    }
    if ($phase === 'write') {
        $seen = texts($view);
        ok(!array_intersect($seen, $party['question']['truth']), "$who must not get the real answer while writing", $view);
        foreach ($fakes as $i => $fake) {
            $same = $i !== $you && $view['mine'] !== null && match_key($view['mine']) === match_key($fake); // both wrote it
            ok($i === $you ? $view['mine'] === $fake : $same || !in_array(match_key($fake), $seen, true), "$who gets only their own fake", $view);
        }
    }
    if ($phase === 'pick') {
        ok(count($view['options']) === count($party['options']), "$who gets every option");
        foreach ($view['options'] as $n => $option) {
            ok(array_keys($option) === ['text', 'own'], "$who gets no author and no truth", $option);
            ok($option['text'] === $party['options'][$n]['text'], "$who gets the same order");
            ok($option['own'] === ($you !== null && $view['players'][$you]['playing'] && in_array($you, $party['options'][$n]['authors'], true)), "$who learns only which one is their own", $view);
        }
    }
}

/** What everybody can get at this moment, through the new and the old calls. */
function dump(array $room, array $fakes = []): array
{
    global $dumps;
    $dumps++;
    $party = secrets($room);
    check_view(host_view($room), isset($room['seat']) ? 0 : null, $party, $fakes);
    $lobby = expect(200, call("lobby&code={$room['code']}&session={$room['session']}"), 'lobby');
    ok(!array_diff(array_keys($lobby), ['version', 'mode', 'players', 'other_tab', 'helpers']) && $lobby['mode'] === 'party', 'lobby reply', $lobby);
    ok(array_keys($lobby['players'][0]) === ['name', 'color', 'joined'], 'lobby players', $lobby);
    foreach (array_keys($room['phones']) as $i) {
        check_view(phone_view($room, $i), $i, $party, $fakes);
        $old = expect(200, call("state&code={$room['code']}", null, ['X-Device-Token: ' . $room['phones'][$i]]), 'old state call');
        ok(array_keys($old['state']) === ['mode', 'contestants'] && $old['question'] === null && $old['mine'] === null && $old['bet'] === null && $old['helpers'] === null,
            'the old state call has no game data', $old);
        ok(array_keys($old['state']['contestants'][0]) === ['name', 'color', 'score'], 'old state contestants', $old);
    }
    for ($seq = max(1, $party['step'] - 1); $seq <= $party['step']; $seq++) {
        expect(409, call("answers&code={$room['code']}&seq=$seq&session={$room['session']}", null, ['X-Host-Token: ' . $room['token']]), 'the old answers call is refused');
    }
    return $party;
}

function submit(array $room, int $i, array $entry): array
{
    return call('party_submit', ['code' => $room['code'], 'device_token' => $room['phones'][$i], 'step' => secrets($room)['step']] + $entry);
}

function advance(array $room, int $step): array
{
    return expect(200, call('party_advance', host($room, ['step' => $step])), 'party_advance');
}

/** Move the deadline to $ms from now, instead of waiting for it. */
function set_deadline(array $room, int $ms): void
{
    db()->prepare("UPDATE game_rooms SET party = JSON_SET(party, '$.deadline', ?) WHERE code = ?")->execute([now_test() + $ms, $room['code']]);
}
function now_test(): int
{
    return (int) floor(microtime(true) * 1000);
}

/** Pick for everyone in $picks (contestant => option number), score the round and check the points. */
function pick_and_score(array $room, array $picks): void
{
    global $bases, $places;
    $before = secrets($room);
    $real = array_search(true, array_column($before['options'], 'real'), true);
    $places[] = $real;
    foreach ($picks as $i => $n) {
        $view = expect(201, submit($room, $i, ['option' => $n]), "pick of $i");
        check_view($view, $i, $before, []);
        ok($view['mine'] === $n, 'the pick is kept');
        expect(409, submit($room, $i, ['option' => $n]), 'a second pick', 'sent');
        dump($room);
    }
    $points = array_fill(0, $room['names'], 0);
    foreach ($picks as $i => $n) {
        $points[$i] += $n === $real ? 200 : 0;
        foreach ($before['options'][$n]['authors'] as $author) {
            $points[$author] += 100;
        }
    }
    // The double tap: the same step twice, at the same time when there are two servers
    $multi = curl_multi_init();
    $calls = [];
    for ($n = 0; $n < 4; $n++) {
        $calls[$n] = request('party_advance', host($room, ['step' => $before['step']]), [], $n);
        curl_multi_add_handle($multi, $calls[$n]);
    }
    do {
        curl_multi_exec($multi, $running);
        curl_multi_select($multi, 0.05);
    } while ($running);
    foreach ($calls as $curl) {
        ok(curl_getinfo($curl, CURLINFO_HTTP_CODE) === 200, 'a repeated advance is harmless', curl_multi_getcontent($curl));
    }
    $after = secrets($room);
    ok($after['phase'] === 'result' && $after['step'] === $before['step'] + 1, 'four advances leave one step', $after['step']);
    ok($after['gains'] === $points, 'points of the round', [$after['gains'], $points]);
    foreach ($points as $i => $gain) {
        ok($after['scores'][$i] === $before['scores'][$i] + $gain, 'the round is scored once', [$before['scores'], $after['scores']]);
    }
    dump($room);
}

/** An option of the picking step this contestant may pick: the real answer or someone else's. */
function option_for(array $room, int $i, bool $real): int
{
    foreach (secrets($room)['options'] as $n => $option) {
        if ($option['real'] === $real && !in_array($i, $option['authors'], true)) {
            return $n;
        }
    }
    ok(false, 'no option to pick');
}

function own_option(array $room, int $i): int
{
    foreach (secrets($room)['options'] as $n => $option) {
        if (in_array($i, $option['authors'], true)) {
            return $n;
        }
    }
    ok(false, 'no own option');
}

function write_fakes(array $room, array $who, int $round): array
{
    $fakes = [];
    foreach ($who as $i) {
        $fakes[$i] = "Zq fake $round by nobody " . chr(65 + $i);
        expect(201, submit($room, $i, ['text' => strtolower($fakes[$i]) . '.']), "fake of $i");
        $fakes[$i] = 'Zq fake ' . $round . ' by nobody ' . chr(97 + $i); // as it is tidied
        dump($room, $fakes);
    }
    return $fakes;
}

// ---------------------------------------------------------------------------
// 3 phones, English: the whole evening
// ---------------------------------------------------------------------------
$session = bin2hex(random_bytes(16));
$two = [['name' => 'A', 'color' => '#e5484d'], ['name' => 'B', 'color' => '#e5484d']];
expect(400, call('party_create', ['contestants' => [$two[0]], 'session' => $session]), 'one name');
expect(400, call('party_create', ['contestants' => array_merge($two, [['name' => ' a ', 'color' => '#e5484d']]), 'session' => $session]), 'a duplicate name');
expect(400, call('party_create', ['contestants' => array_merge($two, [['name' => ' ', 'color' => '#e5484d']]), 'session' => $session]), 'an empty name');
expect(400, call('party_create', ['contestants' => array_fill(0, 9, $two[0]), 'session' => $session]), 'nine names');

$room = new_room(3);

// The clean-up of idle rooms runs on every request: it must not touch a room in play, or the two can deadlock.
$other = new_room(3);
db()->prepare('UPDATE game_rooms SET seen_at = NOW() - INTERVAL 359 MINUTE WHERE code = ?')->execute([$room['code']]); // the next to go is the one it locked
db()->beginTransaction();
db()->prepare('SELECT id FROM game_rooms WHERE code = ? FOR UPDATE')->execute([$room['code']]);
host_view($other); // no answer here: the clean-up waits for the lock on the other room
db()->rollBack();
db()->prepare('UPDATE game_rooms SET seen_at = NOW() - INTERVAL 7 HOUR WHERE code = ?')->execute([$other['code']]);
host_view($room);
$left = db()->prepare('SELECT COUNT(*) FROM game_rooms WHERE code = ?');
$left->execute([$other['code']]);
ok((int) $left->fetchColumn() === 0, 'a room idle for 7 hours is deleted');

// Everyone scans the code at the same moment (needs the second address, as above).
for ($n = 0; $n < 15; $n++) {
    $crowd = new_room(8);
    $multi = curl_multi_init();
    $joins = [];
    for ($i = 0; $i < 8; $i++) {
        $joins[$i] = request('join', ['code' => $crowd['code'], 'contestant' => $i], [], $i);
        curl_multi_add_handle($multi, $joins[$i]);
    }
    do {
        curl_multi_exec($multi, $running);
        curl_multi_select($multi, 0.05);
    } while ($running);
    foreach ($joins as $i => $join) {
        ok(curl_getinfo($join, CURLINFO_HTTP_CODE) === 200, "phone $i of 8 joining at once", curl_multi_getcontent($join));
    }
    expect(200, call('close', host($crowd)), 'close');
}

$start = ['game' => 'bluff', 'lang' => 'en'];
join_phone($room, 0);
expect(409, call('party_start', host($room, $start)), 'a start with 1 phone', 'few');
join_phone($room, 1);
join_phone($room, 2);
dump($room);
expect(400, call('party_start', host($room, ['game' => 'auction', 'lang' => 'en'])), 'an unknown game');
expect(400, call('party_start', host($room, ['game' => 'bluff', 'lang' => 'fr'])), 'an unknown language');

// Wrong tokens
$bad = str_repeat('0', 64);
$state = "party_state&code={$room['code']}&session={$room['session']}";
expect(401, call($state), 'no token');
expect(403, call($state, null, ["X-Host-Token: $bad"]), 'a wrong host token');
expect(403, call($state, null, ['X-Host-Token: ' . $room['phones'][0]]), 'a phone token as the host token');
expect(403, call($state, null, ["X-Device-Token: $bad"]), 'a wrong phone token');
expect(403, call('party_start', ['host_token' => $bad] + host($room, $start)), 'a start with a wrong token');
expect(403, call('party_advance', ['host_token' => $room['phones'][0]] + host($room, ['step' => 0])), 'a phone can\'t advance');
expect(401, call('party_submit', ['code' => $room['code'], 'step' => 1, 'text' => 'x']), 'an entry without a token');
expect(403, call('party_submit', ['code' => $room['code'], 'device_token' => $bad, 'step' => 1, 'text' => 'x']), 'an entry with a wrong token');

$view = expect(200, call('party_start', host($room, $start)), 'party_start');
check_view($view, null, secrets($room), []);
expect(409, call('party_start', host($room, $start)), 'a second start', 'running');

// The old calls can't touch the round
foreach ([['open_question', ['question' => []]], ['update_question', ['seq' => 1]], ['close_question', ['seq' => 1]], ['push', ['state' => []]],
    ['start_bets', []], ['close_bets', ['seq' => 1]], ['reveal_bets', ['seq' => 1]]] as [$action, $more]) {
    expect(409, call($action, host($room, $more)), "the old $action call");
}
foreach (['answer' => ['text' => 'x'], 'bet' => ['amount' => 1], 'helper' => ['kind' => 'double']] as $action => $more) {
    expect(409, call($action, ['code' => $room['code'], 'device_token' => $room['phones'][0], 'seq' => 1] + $more), "the old $action call");
}

// Round 1: everyone writes and picks
$party = dump($room);
ok($party['round'] === 1 && $party['phase'] === 'write', 'round 1');
expect(400, submit($room, 0, ['text' => ' . ']), 'an empty fake');
expect(400, submit($room, 0, ['text' => str_repeat('x', 41)]), 'a fake of 41 characters');
$short = fn (string $text): bool => text_length($text) <= 40; // a longer one is refused for its length
foreach (array_filter($party['question']['truth'], $short) as $key) {
    expect(409, submit($room, 0, ['text' => $key]), 'a fake equal to the real answer', 'truth');
}
$near = 'the ' . strtoupper((string) preg_replace('/^(the|an?) /i', '', $party['question']['answer']));
if ($short($near)) {
    expect(409, submit($room, 0, ['text' => " $near ."]), 'nearly the real answer', 'truth');
}
ok(!host_view($room)['ready'], 'not ready: nobody is in');
write_fakes($room, [0, 1, 2], 1);
expect(409, submit($room, 0, ['text' => $party['question']['answer']]), 'no more guessing once a fake is in', 'sent');
ok(host_view($room)['ready'], 'ready: everybody is in');
expect(409, call('party_submit', ['code' => $room['code'], 'device_token' => $room['phones'][0], 'step' => 0, 'text' => 'x']), 'an old step', 'late');
check_view(advance($room, $party['step']), null, secrets($room), []);
$party = dump($room);
ok($party['phase'] === 'pick' && count($party['options']) === 4, 'the picking step has 3 fakes and the real answer', $party['options']);
expect(409, submit($room, 0, ['option' => own_option($room, 0)]), 'an own fake can\'t be picked', 'own');
foreach ([4, -1, '0', null, 1.5] as $wrong) {
    expect(400, submit($room, 0, ['option' => $wrong]), 'an option that is not there');
}
pick_and_score($room, [0 => option_for($room, 0, true), 1 => own_option($room, 0), 2 => own_option($room, 0)]);
ok(secrets($room)['scores'] === [400, 0, 0], 'the round of the plan\'s example', secrets($room)['scores']);
$result = phone_view($room, 1);
ok(count(array_filter(array_column($result['options'], 'real'))) === 1, 'the result shows the real answer');

// Round 2: merged fakes, and a second host tab
advance($room, secrets($room)['step']);
$old = $room;
$room['session'] = bin2hex(random_bytes(16));
expect(200, call('claim', host($room)), 'the second tab claims the room');
ok(expect(409, call("party_state&code={$room['code']}&session={$old['session']}", null, ['X-Host-Token: ' . $room['token']]), 'the first tab')['other_tab'] === true, 'other_tab');
ok(expect(409, call('party_advance', host($old, ['step' => secrets($room)['step']])), 'the first tab can\'t advance')['other_tab'] === true, 'other_tab');
expect(201, submit($room, 0, ['text' => 'zq same fake']), 'fake');
expect(201, submit($room, 1, ['text' => 'The Zq  same-fake.']), 'an equal fake');
expect(201, submit($room, 2, ['text' => 'Zq other fake']), 'fake');
dump($room, [0 => 'Zq same fake', 2 => 'Zq other fake']);
advance($room, secrets($room)['step']);
$party = dump($room);
ok(count($party['options']) === 4 && $party['options'][own_option($room, 0)]['authors'] === [0, 1], 'one option with two authors, and a filler', $party['options']);
expect(409, submit($room, 1, ['option' => own_option($room, 0)]), 'a merged fake is everyone\'s own', 'own');
$filler = array_search([], array_map(fn (array $o): array => $o['real'] ? [9] : $o['authors'], $party['options']), true);
pick_and_score($room, [0 => $filler, 1 => option_for($room, 1, true), 2 => own_option($room, 0)]);
ok(secrets($room)['gains'] === [100, 300, 0], 'a merged fake pays both, a filler nobody', secrets($room)['gains']);

// Round 3: nobody writes or picks; the host goes on
advance($room, secrets($room)['step']);
advance($room, dump($room)['step']);
ok(count(secrets($room)['options']) === 3, 'only the real answer and two fillers', secrets($room)['options']);
pick_and_score($room, []);

// Round 4: the deadline and its grace
advance($room, secrets($room)['step']);
set_deadline($room, -500);
ok(!host_view($room)['ready'], 'the grace is still running');
expect(201, submit($room, 0, ['text' => 'Zq in the grace']), 'an entry in the grace');
set_deadline($room, -2500);
ok(host_view($room)['ready'], 'ready: the time is up');
expect(409, submit($room, 1, ['text' => 'Zq too late']), 'a late fake', 'late');
advance($room, secrets($room)['step']);
set_deadline($room, -2500);
expect(409, submit($room, 1, ['option' => 0]), 'a late pick', 'late');
pick_and_score($room, []);

// Rounds 5 and 6, the end, and a second game in the same room
for ($round = 5; $round <= 6; $round++) {
    advance($room, secrets($room)['step']);
    write_fakes($room, [0, 1, 2], $round);
    advance($room, secrets($room)['step']);
    dump($room);
    pick_and_score($room, [0 => own_option($room, 1), 1 => option_for($room, 1, true), 2 => option_for($room, 2, true)]);
}
advance($room, secrets($room)['step']);
$party = dump($room);
ok($party['phase'] === 'end' && $party['round'] === 6, 'the end after 6 rounds', $party['phase']);
advance($room, $party['step']);
ok(secrets($room)['step'] === $party['step'], 'nothing to advance at the end');
expect(200, call('party_start', host($room, ['game' => 'bluff', 'lang' => 'ar'])), 'play again');
$again = dump($room);
ok($again['scores'] === $party['scores'] && $again['round'] === 1, 'the totals carry on');
ok(count($again['used']) === 7 && count(array_unique($again['used'])) === 7, 'no question twice in a room', $again['used']);
ok(preg_match('/\p{Arabic}/u', $again['question']['text']) === 1, 'an Arabic question', $again['question']['text']);
expect(200, call('close', host($room)), 'close');
expect(404, call("party_state&code={$room['code']}", null, ['X-Device-Token: ' . $room['phones'][0]]), 'a closed room');

// ---------------------------------------------------------------------------
// 8 phones, Arabic: a late joiner and a released player
// ---------------------------------------------------------------------------
$room = new_room(8);
for ($i = 0; $i < 7; $i++) {
    join_phone($room, $i);
}
expect(200, call('party_start', host($room, ['game' => 'bluff', 'lang' => 'ar'])), 'party_start');
join_phone($room, 7);
ok(!phone_view($room, 7)['players'][7]['playing'], 'a late joiner waits');
expect(409, submit($room, 7, ['text' => 'Zq too early']), 'a late joiner can\'t write', 'wait');
write_fakes($room, [0, 1, 2, 3, 4], 1);
ok(!host_view($room)['ready'], 'two players are still writing');
$released = $room['phones'][5];
expect(200, call('release', host($room, ['contestant' => 5])), 'release');
unset($room['phones'][5]);
expect(403, call("party_state&code={$room['code']}", null, ["X-Device-Token: $released"]), 'the released phone');
expect(403, call('party_submit', ['code' => $room['code'], 'device_token' => $released, 'step' => 1, 'text' => 'x']), 'the released phone can\'t write');
write_fakes($room, [6], 1);
ok(host_view($room)['ready'], 'the released player holds nothing up');
expect(200, call('release', host($room, ['contestant' => 4])), 'release a player who has sent');
unset($room['phones'][4]);
join_phone($room, 4); // BUG-72-01: another phone takes the name; the fake sent under it stays secret
ok(phone_view($room, 4)['mine'] === null, 'a new phone does not see the fake sent under its name');
advance($room, secrets($room)['step']);
ok(!in_array(true, array_column(phone_view($room, 4)['options'], 'own'), true), 'nor which option it is');
join_phone($room, 5);
$party = dump($room);
ok(count($party['options']) === 8, 'six fakes, the real answer and a filler', count($party['options']));
expect(409, submit($room, 5, ['option' => option_for($room, 5, true)]), 'the released name, taken again, waits', 'wait');
pick_and_score($room, [0 => own_option($room, 4), 1 => own_option($room, 0), 2 => own_option($room, 0), 3 => option_for($room, 3, true), 6 => option_for($room, 6, true)]);
for ($round = 2; $round <= 6; $round++) {
    advance($room, secrets($room)['step']);
    ok(!in_array(false, array_column(host_view($room)['players'], 'playing'), true), 'everyone plays from the next round');
    write_fakes($room, range(0, 7), $round);
    advance($room, secrets($room)['step']);
    ok(count(dump($room)['options']) === 9, '8 fakes and the real answer');
    $picks = [];
    for ($i = 0; $i < 8; $i++) {
        $picks[$i] = $i % 2 ? option_for($room, $i, true) : own_option($room, ($i + $round) % 8 === $i ? ($i + 1) % 8 : ($i + $round) % 8);
    }
    pick_and_score($room, $picks);
}
advance($room, secrets($room)['step']);
ok(dump($room)['phase'] === 'end', 'the end');
expect(200, call('close', host($room)), 'close');
ok(count(array_unique($places)) > 1, 'the real answer moves around the list', $places);

// ---------------------------------------------------------------------------
// The controller plays on the host page: it gets what contestant 0's phone would get, no more
// ---------------------------------------------------------------------------
$room = new_room(3, true);
expect(409, call('join', ['code' => $room['code'], 'contestant' => 0]), 'the controller\'s name is taken');
join_phone($room, 1);
join_phone($room, 2);
$view = expect(200, call('party_start', host($room, $start)), 'a start with the controller and 2 phones');
check_view($view, 0, secrets($room), []);
write_fakes($room, [0, 1, 2], 1);
$view = advance($room, secrets($room)['step']);
check_view($view, 0, secrets($room), []);
ok(count(array_filter(array_column($view['options'], 'own'))) === 1, 'the controller\'s own fake is marked', $view);
ok(host_view(array_diff_key($room, ['seat' => 0]))['you'] === null, 'no token: the plain shared screen');
ok(host_view(['seat' => str_repeat('0', 64)] + $room)['you'] === null, 'an unknown token: the plain shared screen');
pick_and_score($room, [0 => option_for($room, 0, true), 1 => own_option($room, 0), 2 => own_option($room, 0)]);
ok(host_view($room)['gains'][0] === 400, 'the controller scores like everyone');
advance($room, secrets($room)['step']);
write_fakes($room, [0, 1], 2);
expect(403, call('party_end', ['host_token' => $room['phones'][1]] + host($room)), 'a phone can\'t end the game');
$scores = secrets($room)['scores'];
ok(expect(200, call('party_end', host($room)), 'party_end')['phase'] === 'end', 'ended while writing');
$ended = dump($room);
ok($ended['scores'] === $scores && $ended['question'] === null && $ended['options'] === [], 'the unfinished round is dropped', $ended);
ok(expect(200, call('party_end', host($room)), 'a second party_end')['step'] === $ended['step'], 'a second end changes nothing');
expect(409, submit($room, 2, ['text' => 'Too late']), 'an entry after the end', 'late');
expect(200, call('party_start', host($room, $start)), 'play again after an early end');
ok(host_view($room)['round'] === 1, 'a new game from round 1');
expect(200, call('release', host($room, ['contestant' => 0])), 'release');
ok(host_view($room)['you'] === null, 'released: the plain shared screen');
expect(200, call('close', host($room)), 'close');

// ---------------------------------------------------------------------------
// The smallest game: the controller and one phone
// ---------------------------------------------------------------------------
$room = new_room(2, true);
expect(409, call('party_start', host($room, $start)), 'the controller alone', 'few');
join_phone($room, 1);
expect(200, call('party_start', host($room, $start)), 'a start with 2');
write_fakes($room, [0, 1], 1);
advance($room, secrets($room)['step']);
$party = dump($room);
ok(count($party['options']) === 3 + min(2, count($party['question']['fillers'])), '2 fakes, the real answer and 2 fillers', $party);
pick_and_score($room, [0 => option_for($room, 0, true), 1 => own_option($room, 0)]);
expect(200, call('close', host($room)), 'close');

// ---------------------------------------------------------------------------
// Phone buzzer rooms work as before and take no party call
// ---------------------------------------------------------------------------
$session = bin2hex(random_bytes(16));
$board = ['mode' => 'players', 'screen' => 'board', 'goal' => null, 'points' => [100],
    'contestants' => [['name' => 'A', 'color' => '#e5484d', 'score' => 0], ['name' => 'B', 'color' => '#3e7bfa', 'score' => 0]],
    'categories' => [['name' => 'Food', 'nameAr' => null, 'hidden' => false, 'mix' => false]],
    'cells' => [[['p' => 100, 'used' => false, 'open' => false]]]];
$made = expect(201, call('create', ['state' => $board, 'session' => $session]), 'a Phone buzzer room');
ok(array_keys($made) === ['code', 'host_token', 'version', 'helpers'], 'create reply', $made);
$codes[] = $made['code'];
$buzzer = ['code' => $made['code'], 'token' => $made['host_token'], 'session' => $session, 'names' => 2, 'phones' => []];
join_phone($buzzer, 0);
$question = ['catName' => 'Food', 'points' => 100, 'text' => 'Zq?', 'timer' => ['totalMs' => 30000, 'remainingMs' => 30000, 'running' => true]];
$seq = expect(200, call('open_question', host($buzzer, ['question' => $question])), 'open_question')['seq'];
expect(201, call('answer', ['code' => $made['code'], 'device_token' => $buzzer['phones'][0], 'seq' => $seq, 'text' => 'Koshari']), 'answer');
$answers = expect(200, call("answers&code={$made['code']}&seq=$seq&session=$session", null, ['X-Host-Token: ' . $made['host_token']]), 'answers');
ok($answers['answers'][0]['text'] === 'Koshari', 'the host sees the answer', $answers);
expect(200, call('push', host($buzzer, ['state' => $board])), 'push');
expect(200, call('close_question', host($buzzer, ['seq' => $seq])), 'close_question');
foreach (['party_start' => $start, 'party_advance' => ['step' => 0]] as $action => $more) {
    expect(409, call($action, host($buzzer, $more)), "$action in a Phone buzzer room");
}
expect(409, call("party_state&code={$made['code']}", null, ['X-Device-Token: ' . $buzzer['phones'][0]]), 'party_state in a Phone buzzer room');
expect(200, call('close', host($buzzer)), 'close');

echo "OK: $checks checks, $dumps full dumps, real answer at positions " . implode(' ', $places) . "\n";
