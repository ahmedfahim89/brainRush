<?php
// Party games over HTTP (US-72 to US-75, US-77): plays full games as a host with 3 and 8 phones and checks every reply at every step.
// Fails if the real answer or an author of a fake reaches anyone before the result; in Who's the Faker?, if the
// word reaches the faker or a phone without a seat, or if any reply lets someone else tell who the faker is.
// The Big Bid has no secrets: there it checks the bids, who counts, the clock and the points.
// Meen Fina?: nobody gets a vote before the result.
// Head to Head: the rival sees that a player has answered, not what, and nobody the right answer before the result.
// Run: php tests/party-secrets.test.php http://localhost:8024 [http://localhost:8025]
//   The second address (another server on the same database) lets two party_advance calls run at the same time;
//   php -S answers one request at a time, so with one address that check is only one call after the other.
// Needs the same database as the server: it reads game_rooms.party to know the secrets, and moves a deadline
//   (or the faker) of its own rooms. Needs sql/add-party-faker-words.sql and
//   sql/add-party-auction-prompts.sql and sql/add-party-fina-prompts.sql.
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
const VIEW_OF_FAKER = [
    'talk' => ['question', 'deadline', 'ready', 'mine', 'secret'],
    'vote' => ['question', 'deadline', 'ready', 'mine', 'candidates'],
    'guess' => ['question', 'deadline', 'ready', 'mine', 'faker', 'options'],
    'result' => ['question', 'word', 'faker', 'votes', 'caught', 'guess', 'gains'],
] + VIEW_OF;
const VIEW_OF_AUCTION = [
    'bid' => ['question', 'deadline', 'ready', 'mine', 'bidder', 'bid'],
    'deliver' => ['question', 'deadline', 'ready', 'mine', 'bidder', 'bid', 'count', 'judge'],
    'result' => ['question', 'bidder', 'bid', 'count', 'outcome', 'gains'],
] + VIEW_OF;
const VIEW_OF_FINA = [
    'vote' => ['question', 'deadline', 'ready', 'mine', 'candidates'],
    'result' => ['question', 'votes', 'top', 'gains'],
] + VIEW_OF;
const VIEW_OF_DUEL = [
    'pick' => ['question', 'deadline', 'ready', 'mine', 'options', 'other'],
    'result' => ['question', 'other', 'options', 'gains'],
] + VIEW_OF;
const PLAYER = ['name', 'color', 'joined', 'avatar', 'score', 'place', 'playing', 'sent'];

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
        $contestants[] = ['name' => "Guest $i", 'color' => '#e5484d'] + ($i === 0 ? ['avatar' => "\u{1F436}"] : []);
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
    $imposter = $party['game'] === 'imposter';
    $duel = $party['game'] === 'duel' && $phase !== 'lobby' ? duel_standing($party['log'], count($view['players'])) : null;
    $fields = ['duel' => VIEW_OF_DUEL, 'imposter' => VIEW_OF_FAKER, 'auction' => VIEW_OF_AUCTION, 'fina' => VIEW_OF_FINA][$party['game']] ?? VIEW_OF;
    ok(array_keys($view) === array_merge(VIEW, $fields[$phase]), "$who gets only the known fields at $phase", array_keys($view));
    ok($view['you'] === $you && $view['phase'] === $phase && $view['step'] === $party['step'], "$who is at the current step", $view);
    foreach ($view['players'] as $i => $player) {
        ok(array_keys($player) === ($duel ? array_merge(PLAYER, ['hearts']) : PLAYER), "$who gets only the known player fields", $player);
        ok($player['score'] === ($duel['scores'] ?? $party['scores'])[$i], "$who sees the totals", $view['players']);
        ok($player['avatar'] === ($i === 0 ? "\u{1F436}" : ''), "$who sees the avatars", $player);
        ok(!$duel || $player['hearts'] === $duel['hearts'][$i], "$who sees the hearts", $view['players']);
    }
    if ($phase === 'end') {
        ok($party['log'] === [] || $duel ? $view['awards'] === null : count($view['awards']) === count($view['players']), "$who gets one award each", $view['awards']);
    }
    if ($imposter && $party['question'] !== null) {
        check_faker_view($view, $you, $party);
    }
    if ($party['game'] === 'auction' && $party['question'] !== null) {
        $q = $party['question'];
        ok([$view['question'], $view['bidder'], $view['bid'], $view['count'] ?? 0] === [$q['text'], $q['bidder'], $q['bid'], $q['count']], "$who sees the prompt, the top bid and the count", $view);
        ok($phase === 'result' ? $view['gains'] === $party['gains'] : $view['mine'] === null, "$who sees the points at the result", $view);
    }
    if ($party['game'] === 'fina' && $party['question'] !== null) {
        $q = $party['question'];
        ok($view['question'] === $q['text'], "$who sees the question", $view);
        ok($phase === 'result' ? [$view['votes'], $view['top'], $view['gains']] === [$q['votes'], $q['top'], $party['gains']]
            : $view['candidates'] === array_keys(array_filter($party['devices'])), "$who sees who can be picked, then all votes", $view);
    }
    if ($duel && $party['question'] !== null) {
        $other = $view['other'];
        ok($other === $party['question']['other'] && ($other === null || (array_keys($other) === ['lang', 'question', 'options']
            && $other['lang'] !== $view['lang'] && count($other['options']) === 3)), "$who gets the other language, with no choice marked", $view);
        ok(($view['lang'] === 'ar') <= ($other !== null), 'an Arabic game always has the English');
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

/** The parts of a view of Who's the Faker? that hold a secret. */
function check_faker_view(array $view, ?int $you, array $party): void
{
    $phase = $party['phase'];
    $q = $party['question'];
    $who = $you === null ? 'host' : "phone $you";
    $seated = $you !== null && $view['players'][$you]['playing'];
    ok($view['question'] === $q['text'], "$who sees the theme", $view);
    if ($phase === 'result') {
        ok([$view['word'], $view['faker'], $view['votes']] === [$q['word'], $q['faker'], $q['votes']], "$who sees who, what and all votes", $view);
        return;
    }
    $sees = in_array(match_key($q['word']), texts($view), true);
    if ($phase === 'talk') {
        $isFaker = $you === $q['faker'];
        ok($view['secret'] === ($seated ? ['faker' => $isFaker, 'word' => $isFaker ? null : $q['word']] : null), "$who gets only their own word or role", $view);
        ok($sees === ($seated && !$isFaker), "$who and the word", $view);
        ok(array_column($view['players'], 'sent') === array_fill(0, count($view['players']), false), "$who sees nobody as in while talking", $view);
    }
    if ($phase === 'vote') {
        ok($view['candidates'] === array_keys(array_filter($party['devices'])), "$who can vote for everyone who started the round", $view);
        ok(!$sees, "$who does not see the word at the vote", $view);
    }
    if ($phase === 'guess') {
        $guesses = $seated && $you === $q['faker'];
        ok($view['faker'] === $q['faker'], "$who sees who was caught", $view);
        ok($guesses ? array_column($view['options'], 'text') === $q['choices'] : $view['options'] === null, "$who and the 4 words", $view);
        ok($sees === $guesses, "$who and the word at the last chance", $view);
    }
}

/**
 * Nobody can tell who the faker is: with the role moved to another player, everyone but the two gets the same replies,
 * byte for byte but for the clock. Fails on any field, order or shape that depends on the faker.
 */
function check_same_without_faker(array $room): void
{
    $party = secrets($room);
    ok(in_array($party['phase'], ['talk', 'vote'], true), 'the faker is still a secret');
    $replies = function () use ($room): array {
        $all = ['host' => call("party_state&code={$room['code']}&session={$room['session']}", null, ['X-Host-Token: ' . $room['token']]),
            'host page' => ['', host_view($room)],
            'lobby' => call("lobby&code={$room['code']}&session={$room['session']}")];
        foreach (array_keys($room['phones']) as $i) {
            $all[$i] = ['', phone_view($room, $i)];
            $all["old $i"] = call("state&code={$room['code']}", null, ['X-Device-Token: ' . $room['phones'][$i]]);
        }
        foreach ($all as $who => $reply) {
            unset($all[$who][1]['now']);
        }
        return $all;
    };
    $before = $replies();
    foreach (array_keys(array_filter($party['devices'])) as $other) {
        if ($other === $party['question']['faker']) {
            continue;
        }
        set_faker($room, $other);
        foreach ($replies() as $who => $reply) {
            $swapped = $party['phase'] === 'talk' && (in_array($who, [$party['question']['faker'], $other], true) || ($who === 'host page' && isset($room['seat'])
                && in_array(0, [$party['question']['faker'], $other], true)));
            ok($swapped || json_encode($reply) === json_encode($before[$who]), "$who can't tell who the faker is at {$party['phase']}", [$before[$who], $reply]);
        }
    }
    set_faker($room, $party['question']['faker']);
    ok(secrets($room)['question'] === $party['question'], 'the round is as it was');
}

function set_faker(array $room, int $faker): void
{
    db()->prepare("UPDATE game_rooms SET party = JSON_SET(party, '$.question.faker', CAST(? AS INTEGER)) WHERE code = ?")->execute([$faker, $room['code']]);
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
    double_advance($room, $before['step']);
    $after = secrets($room);
    ok($after['phase'] === 'result' && $after['step'] === $before['step'] + 1, 'four advances leave one step', $after['step']);
    ok($after['gains'] === $points, 'points of the round', [$after['gains'], $points]);
    foreach ($points as $i => $gain) {
        ok($after['scores'][$i] === $before['scores'][$i] + $gain, 'the round is scored once', [$before['scores'], $after['scores']]);
    }
    dump($room);
}

/** The double tap: the same step four times, at the same time when there are two servers. */
function double_advance(array $room, int $step): void
{
    $multi = curl_multi_init();
    $calls = [];
    for ($n = 0; $n < 4; $n++) {
        $calls[$n] = request('party_advance', host($room, ['step' => $step]), [], $n);
        curl_multi_add_handle($multi, $calls[$n]);
    }
    do {
        curl_multi_exec($multi, $running);
        curl_multi_select($multi, 0.05);
    } while ($running);
    foreach ($calls as $curl) {
        ok(curl_getinfo($curl, CURLINFO_HTTP_CODE) === 200, 'a repeated advance is harmless', curl_multi_getcontent($curl));
    }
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
expect(400, call('party_create', ['contestants' => [['avatar' => 'a long one'] + $two[0], $two[1]], 'session' => $session]), 'an avatar that is not one emoji');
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
// The game log: this test must run on the server's own folder; it takes its lines out again at the end.
$logFile = GAME_LOG_DIR . '/game-' . date('Y-m-d') . '.log';
$logBefore = is_file($logFile) ? file_get_contents($logFile) : null;
register_shutdown_function(fn () => $logBefore === null ? @unlink($logFile) : file_put_contents($logFile, $logBefore));
$logged = fn (): array => array_slice(is_file($logFile) ? file($logFile, FILE_IGNORE_NEW_LINES) : [], substr_count((string) $logBefore, "\n"));
join_phone($room, 0);
expect(409, call('party_start', host($room, $start)), 'a start with 1 phone', 'few');
join_phone($room, 1);
join_phone($room, 2);
dump($room);
expect(400, call('party_start', host($room, ['game' => 'majority', 'lang' => 'en'])), 'an unknown game');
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
$lines = $logged(); // one for the start that worked, none for the refused ones
$names = implode(', ', array_column(array_filter($view['players'], fn (array $p): bool => $p['playing']), 'name'));
ok(count($lines) === 1 && preg_match('/^\d{4}-\d\d-\d\d \d\d:\d\d \| party: ' . preg_quote($names, '/') . ' \| categories: Liar Liar$/u', $lines[0]) === 1, 'the game log line', $lines);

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
// Who's the Faker? (US-73)
// ---------------------------------------------------------------------------

/** Votes (contestant => contestant), each checked and dumped; then the vote ends with a double tap. */
function vote_and_end(array $room, array $votes): array
{
    $party = secrets($room);
    foreach ($votes as $i => $vote) {
        $view = expect(201, submit($room, $i, ['option' => $vote]), "vote of $i");
        check_view($view, $i, $party, []);
        ok($view['mine'] === $vote, 'the vote is kept', $view);
        expect(409, submit($room, $i, ['option' => $vote]), 'a second vote', 'sent');
        dump($room);
    }
    check_same_without_faker($room);
    double_advance($room, $party['step']);
    $after = dump($room);
    ok($after['step'] === $party['step'] + 1, 'four advances leave the vote once', $after);
    return $after;
}

/** From the talk step to the vote, with a double tap that must not end the vote too. */
function to_vote(array $room): array
{
    $party = dump($room);
    ok($party['phase'] === 'talk', 'the talk step', $party['phase']);
    check_same_without_faker($room);
    double_advance($room, $party['step']);
    $party = dump($room);
    ok($party['phase'] === 'vote', 'a double tap goes to the vote only', $party['phase']);
    return $party;
}

/** The last chance: a right or wrong word, or none. */
function guess_and_end(array $room, ?bool $right): array
{
    $party = secrets($room);
    $q = $party['question'];
    ok($party['phase'] === 'guess', 'the last chance', $party['phase']);
    ok(!host_view($room)['ready'], 'waits for the faker');
    foreach (array_keys($room['phones']) as $i) {
        if ($i !== $q['faker'] && phone_view($room, $i)['players'][$i]['playing']) {
            expect(409, submit($room, $i, ['option' => 0]), "a guess from $i, who is not the faker", 'faker');
        }
    }
    if ($right !== null) {
        foreach ([4, -1, '0', null, $q['word']] as $wrong) {
            expect(400, submit($room, $q['faker'], ['option' => $wrong]), 'a word that is not one of the 4');
        }
        $n = 0;
        while (($q['choices'][$n] === $q['word']) !== $right) {
            $n++;
        }
        check_view(expect(201, submit($room, $q['faker'], ['option' => $n]), 'the guess'), $q['faker'], $party, []);
        expect(409, submit($room, $q['faker'], ['option' => $n]), 'a second guess', 'sent');
        ok(host_view($room)['ready'], 'ready: the faker alone is waited for');
        dump($room);
    }
    double_advance($room, $party['step']);
    $after = dump($room);
    ok($after['phase'] === 'result' && $after['step'] === $party['step'] + 1, 'the result', $after['phase']);
    ok($after['question']['guess'] === ($right === null ? null : $q['choices'][$n]), 'the guess is shown at the result', $after['question']);
    return $after;
}

/** The points of the round, worked out here from the rules, and scored once. */
function check_points(array $before, array $after): void
{
    $q = $after['question'];
    $want = array_map(fn (?int $vote): int => $vote === $q['faker'] ? 100 : 0, $q['votes']);
    $want[$q['faker']] = $q['caught'] ? ($q['guess'] === $q['word'] ? 100 : 0) : 200;
    ok($after['gains'] === $want, 'the points of the round', [$after['gains'], $want]);
    ok($after['scores'] === array_map(fn (int $a, int $b): int => $a + $b, $before['scores'], $want), 'scored once', [$before['scores'], $after['scores']]);
}

/** Everyone in $who votes for the faker, who votes for the first other one. */
function catching(array $who, int $faker): array
{
    $votes = [];
    foreach ($who as $i) {
        $votes[$i] = $i === $faker ? ($faker === 0 ? 1 : 0) : $faker;
    }
    return $votes;
}

/** A player of $who who is not the faker, nor in $not. */
function innocent(array $who, int $faker, array $not = []): int
{
    return array_values(array_diff($who, [$faker], $not))[0];
}

$faker = ['game' => 'imposter', 'lang' => 'en'];

// Not enough phones
$room = new_room(3);
join_phone($room, 0);
join_phone($room, 1);
expect(409, call('party_start', host($room, $faker)), 'a start with 2 phones', 'few3');
join_phone($room, 2);

// First Liar Liar, ended after a round, then the Faker in the same room: the totals carry on
expect(200, call('party_start', host($room, $start)), 'Liar Liar first');
write_fakes($room, [0, 1, 2], 1);
advance($room, secrets($room)['step']);
pick_and_score($room, [0 => option_for($room, 0, true), 1 => own_option($room, 0), 2 => own_option($room, 0)]);
expect(200, call('party_end', host($room)), 'party_end');
db()->prepare("UPDATE game_rooms SET party = JSON_REMOVE(party, '$.words') WHERE code = ?")->execute([$room['code']]);
ok(!array_key_exists('words', secrets($room)), 'as a room made before US-73');
check_view(expect(200, call('party_start', host($room, $faker)), 'then the Faker'), null, secrets($room), []);
$party = dump($room);
ok($party['scores'] === [400, 0, 0] && $party['round'] === 1, 'the totals carry on', $party['scores']);

// Round 1: talk by the clock, then caught with the right word
expect(409, submit($room, 0, ['option' => 1]), 'nothing to send while talking', 'late');
ok(!host_view($room)['ready'], 'talking goes on');
set_deadline($room, -1000);
ok(!host_view($room)['ready'], 'the grace');
set_deadline($room, -2500);
ok(host_view($room)['ready'], 'ready: the time is up');
$party = to_vote($room);
$f = $party['question']['faker'];
expect(409, submit($room, 0, ['option' => 0]), 'a vote for yourself', 'own');
expect(409, submit($room, $f, ['option' => $f]), 'the faker too', 'own');
foreach ([3, -1, '1', null] as $wrong) {
    expect(400, submit($room, 0, ['option' => $wrong]), 'a vote for nobody');
}
ok(!host_view($room)['ready'], 'nobody has voted');
$before = $party;
vote_and_end($room, catching([0, 1, 2], $f));
check_points($before, guess_and_end($room, true));

// Round 2: caught with a wrong word. Round 3: caught, no guess in time
foreach ([false, null] as $right) {
    advance($room, secrets($room)['step']);
    $before = to_vote($room);
    vote_and_end($room, catching([0, 1, 2], $before['question']['faker']));
    if ($right === null) {
        set_deadline($room, -2500);
        expect(409, submit($room, $before['question']['faker'], ['option' => 0]), 'a late guess', 'late');
        ok(host_view($room)['ready'], 'ready: no guess in time');
        set_deadline($room, 5000);
    }
    check_points($before, guess_and_end($room, $right));
}

// Round 4: everyone has one vote, a tie
advance($room, secrets($room)['step']);
$before = to_vote($room);
$after = vote_and_end($room, [0 => 1, 1 => 2, 2 => 0]);
ok($after['phase'] === 'result' && !$after['question']['caught'], 'a tie goes straight to the result', $after['phase']);
check_points($before, $after);

// Next round with a phone missing: refused, then a new phone comes in. Round 5: nobody votes
expect(200, call('release', host($room, ['contestant' => 1])), 'release');
unset($room['phones'][1]);
expect(409, call('party_advance', host($room, ['step' => $after['step']])), 'no next round with 2 phones', 'few3');
ok(secrets($room)['step'] === $after['step'], 'still at the result');
join_phone($room, 1);
advance($room, $after['step']);
$before = to_vote($room);
set_deadline($room, -2500);
expect(409, submit($room, 0, ['option' => 1]), 'a late vote', 'late');
$after = vote_and_end($room, []);
ok($after['phase'] === 'result' && !$after['question']['caught'], 'no votes: an escape', $after['phase']);
check_points($before, $after);

// The end after round 5, also with a phone gone
expect(200, call('release', host($room, ['contestant' => 2])), 'release');
unset($room['phones'][2]);
advance($room, $after['step']);
$ended = dump($room);
ok($ended['phase'] === 'end' && $ended['round'] === 5, 'the standings after 5 rounds', $ended['phase']);
ok(count(array_unique($ended['words'])) === 5, 'no word twice', $ended['words']);
ok(count($ended['used']) === 1, 'used questions are kept apart', $ended['used']);
join_phone($room, 2);

// Play again in Arabic, then no words left, then Liar Liar again
expect(200, call('party_start', host($room, ['lang' => 'ar'] + $faker)), 'the Faker in Arabic');
$party = dump($room);
ok(preg_match('/\p{Arabic}/u', $party['question']['text'] . $party['question']['word']) === 1 && count($party['words']) === 6, 'an Arabic word', $party['question']);
expect(200, call('party_end', host($room)), 'ended while talking');
ok(dump($room)['question'] === null, 'the word of the dropped round is gone');
$every = array_map('intval', db()->query("SELECT id FROM party_prompts WHERE game = 'imposter'")->fetchAll(PDO::FETCH_COLUMN));
$play = function (array $words) use ($room): void {
    db()->prepare("UPDATE game_rooms SET party = JSON_SET(party, '$.words', JSON_EXTRACT(?, '$')) WHERE code = ?")->execute([json_encode($words), $room['code']]);
};
$play($every);
expect(409, call('party_start', host($room, $faker)), 'every word is played', 'words');
$play(array_slice($every, 1));
expect(200, call('party_start', host($room, $faker)), 'one word left');
$before = to_vote($room);
$after = vote_and_end($room, []);
advance($room, $after['step']);
ok(dump($room)['phase'] === 'end', 'out of words: the standings');
expect(200, call('party_start', host($room, $start)), 'Liar Liar again');
ok(dump($room)['scores'] === $after['scores'], 'the totals carry on');
expect(200, call('close', host($room)), 'close');

// 8 phones, the controller among them; contestant 7 comes late
$room = new_room(8, true);
for ($i = 1; $i < 7; $i++) {
    join_phone($room, $i);
}
$view = expect(200, call('party_start', host($room, $faker)), 'the Faker with 7 of 8');
check_view($view, 0, secrets($room), []);
join_phone($room, 7);
ok(phone_view($room, 7)['secret'] === null, 'a late joiner gets no word');

// Round 1: another phone takes the faker's name while talking
set_faker($room, 3);
$first = $room['phones'][3];
expect(200, call('release', host($room, ['contestant' => 3])), 'the faker is released');
unset($room['phones'][3]);
check_same_without_faker($room); // "3 is out" says nothing about the role
join_phone($room, 3);
expect(403, call("party_state&code={$room['code']}", null, ["X-Device-Token: $first"]), 'the first phone is out');
ok(phone_view($room, 3)['secret'] === null, 'the new phone does not learn that it has the faker\'s name');
$before = to_vote($room);
ok(in_array(3, host_view($room)['candidates'], true), 'the released faker is still in the list');
ok(!in_array(7, host_view($room)['candidates'], true), 'the late joiner is not');
expect(400, submit($room, 1, ['option' => 7]), 'a vote for a late joiner');
foreach ([3, 7] as $i) {
    expect(409, submit($room, $i, ['option' => 1]), "no vote for $i in this round", 'wait');
}
$after = vote_and_end($room, catching([0, 1, 2, 4, 5, 6], 3));
ok($after['phase'] === 'result' && $after['question']['caught'] && $after['question']['guess'] === null, 'caught but gone: no last chance', $after['question']);
check_points($before, $after);

// Round 2: the faker votes and is released during the vote, and so is another voter
advance($room, secrets($room)['step']);
set_faker($room, 5);
$before = to_vote($room);
expect(201, submit($room, 5, ['option' => 1]), 'the faker votes');
expect(201, submit($room, 6, ['option' => 5]), 'a vote');
foreach ([5, 6] as $i) {
    expect(200, call('release', host($room, ['contestant' => $i])), 'released during the vote');
    unset($room['phones'][$i]);
}
join_phone($room, 6);
ok(phone_view($room, 6)['mine'] === null, 'a new phone does not see the vote sent under its name');
check_same_without_faker($room);
$after = vote_and_end($room, [0 => 5, 1 => 5, 2 => 5, 3 => 5, 4 => 5, 7 => 5]);
ok($after['phase'] === 'result' && $after['question']['votes'][6] === 5 && $after['question']['votes'][5] === 1, 'votes already sent count', $after['question']);
check_points($before, $after);
join_phone($room, 5);

// Round 3: the faker is released during the last chance; the next phone under the name gets nothing
advance($room, secrets($room)['step']);
ok(!in_array(false, array_column(host_view($room)['players'], 'playing'), true), 'everyone plays the next round');
set_faker($room, 2);
$before = to_vote($room);
$after = vote_and_end($room, catching(range(0, 7), 2));
ok($after['phase'] === 'guess', 'caught');
expect(200, call('release', host($room, ['contestant' => 2])), 'released during the last chance');
unset($room['phones'][2]);
ok(host_view($room)['ready'], 'ready at once');
join_phone($room, 2);
expect(409, submit($room, 2, ['option' => 0]), 'the new phone can\'t guess', 'wait');
dump($room);
advance($room, $after['step']);
$after = dump($room);
ok($after['phase'] === 'result' && $after['question']['guess'] === null, 'no guess', $after['question']);
check_points($before, $after);

// Round 4: the controller is the faker, caught on the host page
advance($room, $after['step']);
set_faker($room, 0);
ok(host_view($room)['secret'] === ['faker' => true, 'word' => null], 'the controller\'s page has their role');
ok(host_view(array_diff_key($room, ['seat' => 0]))['secret'] === null, 'without their token it has nothing');
$before = to_vote($room);
vote_and_end($room, catching(range(0, 7), 0));
ok(host_view(array_diff_key($room, ['seat' => 0]))['options'] === null, 'nor the 4 words');
check_points($before, guess_and_end($room, true));

// Round 5: a full escape
advance($room, secrets($room)['step']);
$before = to_vote($room);
$f = $before['question']['faker'];
$votes = array_fill(0, 8, innocent(range(0, 7), $f));
$votes[innocent(range(0, 7), $f)] = $f;
check_points($before, vote_and_end($room, $votes));
advance($room, secrets($room)['step']);
ok(dump($room)['phase'] === 'end', 'the end');
expect(200, call('close', host($room)), 'close');

// ---------------------------------------------------------------------------
// The Big Bid (US-74)
// ---------------------------------------------------------------------------

/** A count or "Gave up" from a controller who only runs the page. */
function host_submit(array $room, array $entry): array
{
    return call('party_submit', array_diff_key(host($room), ['device_token' => 0]) + ['step' => secrets($room)['step']] + $entry);
}

/** A bid that is taken; returns the round after it. */
function bid(array $room, int $i, int $bid): array
{
    $view = expect(201, submit($room, $i, ['bid' => $bid]), "bid $bid of $i");
    ok([$view['bidder'], $view['bid']] === [$i, $bid], 'the bidder sees their bid on top', $view);
    return dump($room);
}

/** The clock is at 0: a double tap ends the bidding once. */
function end_bidding(array $room): array
{
    $party = secrets($room);
    ok($party['phase'] === 'bid', 'the bidding', $party['phase']);
    set_deadline($room, -100);
    ok(host_view($room)['ready'], 'ready at 0, without a grace');
    double_advance($room, $party['step']);
    $after = dump($room);
    ok($after['step'] === $party['step'] + 1, 'four advances leave the bidding once', $after);
    return $after;
}

/** The points of the round, for the bidder alone and once. */
function check_auction(array $before, array $after, string $outcome): void
{
    $q = $after['question'];
    ok($after['phase'] === 'result' && $q['outcome'] === $outcome, "the result: $outcome", $after);
    $want = array_fill(0, count($before['scores']), 0);
    if ($outcome === 'delivered' || $outcome === 'failed') {
        $want[$q['bidder']] = ($outcome === 'failed' ? -10 : 10) * $q['bid'];
    }
    ok($after['gains'] === $want, 'the points of the round', [$after['gains'], $want]);
    ok($after['scores'] === array_map(fn (int $a, int $b): int => $a + $b, $before['scores'], $want), 'scored once', [$before['scores'], $after['scores']]);
}

/** Several requests at once: the statuses, and the bodies. */
function at_once(array $calls): array
{
    $multi = curl_multi_init();
    foreach ($calls as $curl) {
        curl_multi_add_handle($multi, $curl);
    }
    do {
        curl_multi_exec($multi, $running);
        curl_multi_select($multi, 0.05);
    } while ($running);
    return array_map(fn ($curl): array => [curl_getinfo($curl, CURLINFO_HTTP_CODE), json_decode(curl_multi_getcontent($curl), true)], $calls);
}

$auction = ['game' => 'auction', 'lang' => 'en'];

// The controller plays, with two phones
$room = new_room(3, true);
expect(409, call('party_start', host($room, $auction)), 'the controller alone', 'few');
join_phone($room, 1);
db()->prepare("UPDATE game_rooms SET party = JSON_REMOVE(party, '$.words') WHERE code = ?")->execute([$room['code']]); // as a room made before US-73
check_view(expect(200, call('party_start', host($room, $auction)), 'a start with 2'), 0, secrets($room), []);
join_phone($room, 2);
$before = dump($room);
ok($before['round'] === 1 && $before['question']['bid'] === 0 && abs($before['deadline'] - now_test() - 20000) < 3000, 'round 1: 20 s and no bid', $before);

// Round 1: what is refused, then the controller has the top bid and 1 counts
foreach ([0, -1, 31, 1.5, '3', null, true] as $wrong) {
    expect(400, submit($room, 0, ['bid' => $wrong]), 'a bid that is not a whole number from 1 to 30');
}
expect(409, submit($room, 2, ['bid' => 1]), 'a late joiner can\'t bid', 'wait');
expect(409, host_submit($room, ['bid' => 1]), 'the host key can\'t bid', 'wait');
expect(401, call('party_submit', ['code' => $room['code'], 'step' => $before['step'], 'bid' => 1]), 'a bid without a token');
$party = bid($room, 1, 2);
ok($party['deadline'] === $before['deadline'], 'an early bid leaves the clock alone');
expect(409, submit($room, 1, ['bid' => 5]), 'the top bidder can\'t raise themselves', 'leading');
expect(409, submit($room, 0, ['bid' => 2]), 'a bid equal to the top one', 'outbid');
expect(409, submit($room, 0, ['bid' => 1]), 'a lower bid', 'outbid');
expect(409, call('party_submit', ['code' => $room['code'], 'device_token' => $room['phones'][0], 'step' => $party['step'] - 1, 'bid' => 9]), 'a bid of an old step', 'late');
expect(400, submit($room, 0, ['count' => 1]), 'no count while bidding');
$party = bid($room, 0, 3);
ok(!host_view($room)['ready'], 'everyone has bid: the bidding goes on');
double_advance($room, $party['step']);
ok(secrets($room) === $party, 'the controller can\'t end the bidding early', secrets($room));
set_deadline($room, 4000);
bid($room, 1, 4);
$left = secrets($room)['deadline'] - now_test();
ok($left > 4500 && $left <= 6000, 'a bid in the last 6 seconds: back to 6', $left);
set_deadline($room, 9000);
$at = secrets($room)['deadline'];
ok(bid($room, 0, 6)['deadline'] === $at, 'with 9 s left the clock stays');
set_deadline($room, -100);
expect(409, submit($room, 1, ['bid' => 7]), 'a bid after 0', 'late');
$party = end_bidding($room);
ok($party['phase'] === 'deliver' && abs($party['deadline'] - now_test() - 45000) < 3000, '45 s to name them', $party);
foreach ([host_view($room), phone_view($room, 1), phone_view($room, 2)] as $view) {
    ok([$view['judge'], $view['bidder'], $view['bid'], $view['count']] === [1, 0, 6, 0], 'the controller names, 1 counts', $view);
}
expect(409, submit($room, 0, ['count' => 6]), 'the bidder can\'t count', 'judge');
expect(409, submit($room, 0, ['gave_up' => true]), 'nor give up by themselves', 'judge');
expect(409, host_submit($room, ['count' => 6]), 'nor with the host key', 'judge');
expect(409, host_submit($room, ['gave_up' => true]), 'nor give up with it', 'judge');
expect(409, submit($room, 2, ['count' => 1]), 'a late joiner can\'t count', 'judge');
foreach ([-1, 7, '1', 1.5, null] as $wrong) {
    expect(400, submit($room, 1, ['count' => $wrong]), 'a count outside 0 to the bid');
}
foreach ([1, 1, 2, 3, 2, 0, 5] as $n) { // the same count twice is one tap
    ok(expect(201, submit($room, 1, ['count' => $n]), "count $n")['count'] === $n && dump($room)['question']['count'] === $n, 'the count');
}
double_advance($room, $party['step']);
ok(secrets($room)['step'] === $party['step'], 'the controller can\'t end the delivery early');
set_deadline($room, -1000);
ok(!host_view($room)['ready'], '2 s more for the last tap');
$step = $party['step'];
ok(expect(201, submit($room, 1, ['count' => 6]), 'the last one in the 2 s')['phase'] === 'result', 'the bid is reached');
check_auction($before, dump($room), 'delivered');
expect(409, call('party_submit', ['code' => $room['code'], 'device_token' => $room['phones'][1], 'step' => $step, 'count' => 5]), 'the last tap can\'t be taken back', 'late');

// Round 2: a phone bids 30, the controller counts; the time runs out: below 0
$last = secrets($room);
double_advance($room, $last['step']);
$before = dump($room);
ok($before['step'] === $last['step'] + 1 && $before['question']['text'] !== $last['question']['text'], 'the next round once, with another prompt', $before);
$view = expect(201, submit($room, 2, ['bid' => 30]), 'a bid of 30');
ok($view['phase'] === 'deliver' && $view['judge'] === 0 && $view['step'] === $before['step'] + 1, '30 ends the bidding at once', $view);
expect(409, submit($room, 1, ['bid' => 30]), 'no bid after 30', 'judge');
expect(201, submit($room, 0, ['count' => 29]), 'the controller counts');
expect(200, call('release', host($room, ['contestant' => 2])), 'the bidder is released');
unset($room['phones'][2]);
join_phone($room, 2);
ok(host_view($room)['bidder'] === 2 && !phone_view($room, 2)['players'][2]['playing'], 'their bid stands, the new phone watches');
expect(201, submit($room, 0, ['count' => 28]), 'and the count goes on');
set_deadline($room, -2500);
expect(409, submit($room, 0, ['count' => 30]), 'a count after the 2 s', 'late');
ok(host_view($room)['ready'], 'ready: the time is up');
double_advance($room, $before['step'] + 1);
$after = dump($room);
check_auction($before, $after, 'failed');
ok($after['scores'] === [60, 0, -300] && array_column(host_view($room)['players'], 'place') === [1, 2, 3], 'a total below 0', $after['scores']);

// Round 3: nobody bids
advance($room, $after['step']);
$before = secrets($room);
check_auction($before, end_bidding($room), 'nobids');

// Round 4: two at once, the same bid and then a higher and a lower one; the judge says "Gave up"
advance($room, secrets($room)['step']);
$before = secrets($room);
$bid_of = fn (int $i, int $bid) => request('party_submit', ['code' => $room['code'], 'device_token' => $room['phones'][$i], 'step' => $before['step'], 'bid' => $bid], [], $i);
$got = at_once([1 => $bid_of(1, 5), 2 => $bid_of(2, 5)]);
$codes_of = array_column($got, 0);
sort($codes_of);
ok($codes_of === [201, 409], 'two equal bids at once: only the first counts', $got);
$first = $got[1][0] === 201 ? 1 : 2;
ok($got[3 - $first][1]['reason'] === 'outbid' && dump($room)['question']['bidder'] === $first, 'the other one is told', $got);
ok(secrets($room)['question']['bids'] === [0, $first === 1 ? 1 : 0, $first === 2 ? 1 : 0], 'a refused bid is not kept');
at_once([0 => $bid_of(0, 9), (3 - $first) => $bid_of(3 - $first, 7)]);
ok([secrets($room)['question']['bidder'], secrets($room)['question']['bid']] === [0, 9], 'the highest wins in any order', secrets($room)['question']);
end_bidding($room);
expect(201, submit($room, 1, ['count' => 8]), 'count');
ok(expect(201, submit($room, 1, ['gave_up' => true]), 'the judge says "Gave up"')['phase'] === 'result', 'it ends at once');
check_auction($before, dump($room), 'failed');

// Round 5: the judge is released: 2 goes on with the count; then nobody is left
advance($room, secrets($room)['step']);
$before = secrets($room);
bid($room, 0, 4);
$party = end_bidding($room);
expect(201, submit($room, 1, ['count' => 3]), 'count');
$gone = $room['phones'][1];
expect(200, call('release', host($room, ['contestant' => 1])), 'the judge is released');
unset($room['phones'][1]);
$view = phone_view($room, 2);
ok([$view['judge'], $view['count'], $view['ready']] === [2, 3, false], 'the next one counts on', $view);
expect(403, call('party_submit', ['code' => $room['code'], 'device_token' => $gone, 'step' => $party['step'], 'count' => 4]), 'the released judge');
join_phone($room, 1);
expect(409, submit($room, 1, ['count' => 4]), 'the judge\'s name on another phone', 'judge');
expect(201, submit($room, 2, ['count' => 2]), 'the new judge');
expect(200, call('release', host($room, ['contestant' => 2])), 'the last one who could count');
unset($room['phones'][2]);
$view = host_view($room);
ok($view['judge'] === null && $view['ready'], 'nobody is left to count', $view);
double_advance($room, $party['step']);
check_auction($before, dump($room), 'nojudge');
join_phone($room, 2);

// Round 6: the only other phone goes while bidding; then the standings with awards
advance($room, secrets($room)['step']);
$before = secrets($room);
bid($room, 0, 2);
foreach ([1, 2] as $i) {
    expect(200, call('release', host($room, ['contestant' => $i])), 'released while bidding');
    unset($room['phones'][$i]);
}
check_auction($before, end_bidding($room), 'nojudge');
advance($room, secrets($room)['step']);
$ended = dump($room);
ok($ended['phase'] === 'end' && $ended['round'] === 6, 'the standings after 6 rounds', $ended['phase']);
ok(count(array_unique($ended['words'])) === 6, 'no prompt twice', $ended['words']);
ok(array_column(host_view($room)['awards'], 'key') === ['close', 'sport', 'spender'], 'the awards', host_view($room)['awards']);
expect(200, call('close', host($room)), 'close');

// The controller only runs the page: it counts with the host key. Totals carry on through all three games
$room = new_room(3);
for ($i = 0; $i < 3; $i++) {
    join_phone($room, $i);
}
expect(200, call('party_start', host($room, $start)), 'Liar Liar first');
expect(409, host_submit($room, ['text' => 'Zq fake']), 'the host key writes no fake', 'wait');
expect(200, call('party_end', host($room)), 'party_end');
expect(200, call('party_start', host($room, ['lang' => 'ar'] + $auction)), 'The Big Bid in Arabic');
$before = dump($room);
ok(preg_match('/\p{Arabic}/u', $before['question']['text']) === 1, 'an Arabic prompt', $before['question']);
bid($room, 0, 3);
$party = end_bidding($room);
ok(phone_view($room, 1)['judge'] === -1 && host_view($room)['judge'] === -1, 'the page counts, also when 0 is the bidder');
foreach ([0, 1] as $i) {
    expect(409, submit($room, $i, ['count' => 1]), "$i does not count", 'judge');
}
expect(403, host_submit(['token' => $room['phones'][1]] + $room, ['count' => 1]), 'a phone token as the host key');
ok(expect(409, host_submit(['session' => bin2hex(random_bytes(16))] + $room, ['count' => 1]), 'another tab')['other_tab'] === true, 'other_tab');
expect(201, host_submit($room, ['count' => 2]), 'the page counts');
ok(host_view($room)['count'] === 2, 'kept after a refresh');
expect(201, host_submit($room, ['gave_up' => true]), 'the page says "Gave up"');
check_auction($before, dump($room), 'failed');
advance($room, secrets($room)['step']);
bid($room, 1, 5);
expect(200, call('party_end', host($room)), 'ended while bidding');
$ended = dump($room);
ok($ended['question'] === null && $ended['scores'] === [-30, 0, 0], 'the unfinished round is dropped', $ended);
ok(array_column(host_view($room)['awards'], 'key') === ['close', 'snacks', 'snacks'], 'the awards of the finished round', host_view($room)['awards']);

// No prompts left: Start is refused; when they run out during a game the standings show
$every = array_map('intval', db()->query("SELECT id FROM party_prompts WHERE game = 'auction'")->fetchAll(PDO::FETCH_COLUMN));
ok(count($every) === 60, '60 prompts', count($every));
$play = function (array $words) use ($room): void {
    db()->prepare("UPDATE game_rooms SET party = JSON_SET(party, '$.words', JSON_EXTRACT(?, '$')) WHERE code = ?")->execute([json_encode($words), $room['code']]);
};
$play($every);
expect(409, call('party_start', host($room, $auction)), 'every prompt is played', 'prompts');
$play(array_slice($every, 1));
expect(200, call('party_start', host($room, $auction)), 'one prompt left');
end_bidding($room);
advance($room, secrets($room)['step']);
ok(dump($room)['phase'] === 'end', 'out of prompts: the standings');
check_view(expect(200, call('party_start', host($room, $faker)), 'then the Faker'), null, secrets($room), []);
ok(dump($room)['scores'] === [-30, 0, 0], 'the totals carry on');
expect(200, call('close', host($room)), 'close');

// ---------------------------------------------------------------------------
// Meen Fina? (US-75)
// ---------------------------------------------------------------------------
$fina = ['game' => 'fina', 'lang' => 'en'];

/** Vote for everyone in $votes (contestant => contestant), end the step and check the top choices and the points. $sent: votes already in. */
function fina_round(array $room, array $votes, array $top, array $sent = []): array
{
    $before = secrets($room);
    ok($before['phase'] === 'vote', 'the vote', $before);
    foreach ($votes as $i => $vote) {
        $view = expect(201, submit($room, $i, ['option' => $vote]), "vote of $i");
        check_view($view, $i, $before, []);
        ok($view['mine'] === $vote, 'the vote is kept');
        expect(409, submit($room, $i, ['option' => $vote]), 'a second vote', 'sent');
    }
    dump($room);
    double_advance($room, $before['step']);
    $after = dump($room);
    $votes += $sent;
    $points = array_map(fn (int $i): int => in_array($votes[$i] ?? null, $top, true) ? 100 : 0, range(0, $room['names'] - 1));
    ok($after['phase'] === 'result' && $after['question']['top'] === $top, 'the top choice', $after['question']);
    ok($after['gains'] === $points && count($after['log']) === count($before['log']) + 1, 'the points, once', $after['gains']);
    ok($after['scores'] === array_map(fn (int $a, int $b): int => $a + $b, $before['scores'], $points), 'added to the totals', $after['scores']);
    return $after;
}

$room = new_room(2);
join_phone($room, 0);
join_phone($room, 1);
expect(409, call('party_start', host($room, $fina)), '2 names', 'few3');
expect(200, call('close', host($room)), 'close');

$room = new_room(5, true); // the controller plays
join_phone($room, 1);
expect(409, call('party_start', host($room, $fina)), '2 phones', 'few3');
join_phone($room, 2);
join_phone($room, 3);
expect(200, call('party_start', host($room, $fina)), 'Meen Fina?');
$party = dump($room);
ok($party['round'] === 1 && host_view($room)['rounds'] === 8 && $party['deadline'] - now_test() <= 20000, '8 rounds of 20 s', $party);
foreach ([4, 5, -1, '1', null, 1.5] as $wrong) { // 4 has not joined
    expect(400, submit($room, 1, ['option' => $wrong]), 'a vote for ' . json_encode($wrong));
}
join_phone($room, 4);
expect(409, submit($room, 4, ['option' => 1]), 'a late joiner', 'wait');
$after = fina_round($room, [0 => 1, 1 => 1, 2 => 1, 3 => 0], [1]); // 1 picks themselves
ok(host_view($room)['votes'] === [1, 1, 1, 0, null], 'who voted for whom');
advance($room, $after['step']);
ok(secrets($room)['devices'][4] !== null, 'plays from the next round');
$after = fina_round($room, [0 => 1, 1 => 0, 2 => 1, 3 => 0, 4 => 2], [1, 0]);
advance($room, $after['step']);
$after = fina_round($room, [0 => 1, 1 => 2, 2 => 3], []); // nobody has 2 votes; the host doesn't wait for 3 and 4
advance($room, $after['step']);
$after = fina_round($room, [], []);
advance($room, $after['step']);
expect(201, submit($room, 3, ['option' => 4]), 'a vote before a release');
expect(200, call('release', host($room, ['contestant' => 3])), 'release');
expect(200, call('release', host($room, ['contestant' => 4])), 'release');
unset($room['phones'][3], $room['phones'][4]);
$after = fina_round($room, [0 => 4, 1 => 0], [4], [3 => 4]); // what 3 sent counts, and 4 can still be picked
ok($after['gains'] === [100, 0, 0, 100, 0], 'the points go to the name', $after['gains']);
expect(200, call('release', host($room, ['contestant' => 2])), 'release');
expect(409, call('party_advance', host($room, ['step' => $after['step']])), 'no next round with 2 phones', 'few3');
join_phone($room, 2);
advance($room, $after['step']);
for ($n = 6; $n <= 8; $n++) {
    $after = fina_round($room, [0 => 0, 1 => 0, 2 => 2], [0]);
    advance($room, $after['step']);
}
$ended = dump($room);
ok($ended['phase'] === 'end' && count($ended['log']) === 8 && count(array_unique($ended['words'])) === 8, '8 rounds, no question twice', $ended['words']);
ok($ended['scores'] === [600, 500, 200, 200, 0], 'the totals', $ended['scores']);
ok(array_column(host_view($room)['awards'], 'key') === ['star', 'sport', 'ownfan', 'sport', 'sport'], 'the awards, none passed down', host_view($room)['awards']);

// No prompts left, as in The Big Bid; then another game in the same room
$every = array_map('intval', db()->query("SELECT id FROM party_prompts WHERE game = 'fina'")->fetchAll(PDO::FETCH_COLUMN));
ok(count($every) === 60, '60 prompts', count($every));
$play = function (array $words) use ($room): void {
    db()->prepare("UPDATE game_rooms SET party = JSON_SET(party, '$.words', JSON_EXTRACT(?, '$')) WHERE code = ?")->execute([json_encode($words), $room['code']]);
};
$play($every);
expect(409, call('party_start', host($room, $fina)), 'every prompt is played', 'prompts');
$play(array_slice($every, 1));
expect(200, call('party_start', host($room, ['lang' => 'ar'] + $fina)), 'one prompt left, in Arabic');
ok(preg_match('/\p{Arabic}/u', secrets($room)['question']['text']) === 1, 'an Arabic question');
$after = fina_round($room, [], []);
advance($room, $after['step']);
ok(dump($room)['phase'] === 'end', 'out of prompts: the standings');
expect(200, call('party_start', host($room, $faker)), 'then the Faker');
to_vote($room);
expect(409, submit($room, 1, ['option' => 1]), 'where a vote for yourself is still refused', 'own');
ok(secrets($room)['scores'] === [600, 500, 200, 200, 0], 'the totals carry on');
expect(200, call('close', host($room)), 'close');

// ---------------------------------------------------------------------------
// Head to Head (US-77)
// ---------------------------------------------------------------------------
$duel = ['game' => 'duel', 'lang' => 'en'];

/** Answer the question for those in $right (contestant => right or wrong), the others miss it by the clock; then the result. */
function duel_round(array $room, array $right): array
{
    $before = secrets($room);
    ok($before['phase'] === 'pick' && count($before['options']) === 3, 'a question with 3 choices', $before);
    ok(count(array_filter(array_column($before['options'], 'real'))) === 1, 'one right answer');
    foreach ($right as $i => $isRight) {
        ok(expect(200, call('party_advance', host($room, ['step' => $before['step']])), 'too early')['step'] === $before['step'], 'nobody can cut the rival off');
        $view = expect(201, submit($room, $i, ['option' => option_for($room, $i, $isRight)]), "answer of $i");
        check_view($view, $i, $before, []);
        $rival = phone_view($room, 1 - $i);
        ok($rival['players'][$i]['sent'] === true, 'the rival sees that they answered', $rival);
        ok($rival['mine'] === null || isset($right[1 - $i]), 'and not what', $rival);
        foreach ($rival['options'] as $option) {
            ok(array_keys($option) === ['text', 'own'] && $option['own'] === false, 'no choice is marked', $option);
        }
        expect(409, submit($room, $i, ['option' => 0]), 'a second answer', 'sent');
        dump($room);
    }
    if (count($right) < 2) {
        ok(host_view($room)['ready'] === false, 'the clock is still running');
        set_deadline($room, -2100);
    }
    ok(host_view($room)['ready'] === true, 'ready');
    double_advance($room, $before['step']);
    $after = dump($room);
    ok($after['phase'] === 'result' && count($after['log']) === count($before['log']) + 1, 'scored once', $after['log']);
    ok(end($after['log'])['right'] === [$right[0] ?? false, $right[1] ?? false], 'right and wrong', $after['log']);
    ok($after['scores'] === $before['scores'], 'the totals of the room stay');
    return $after;
}
function hearts(array $room): array
{
    return array_column(phone_view($room, 1)['players'], 'hearts');
}

$room = new_room(3);
for ($i = 0; $i < 3; $i++) {
    join_phone($room, $i);
}
expect(409, call('party_start', host($room, $duel)), 'a room with 3 names', 'pair');
expect(200, call('close', host($room)), 'close');

$room = new_room(2, true); // the controller plays
expect(409, call('party_start', host($room, $duel)), 'one phone', 'few');
join_phone($room, 1);
expect(200, call('party_start', host($room, $auction)), 'The Big Bid first');
bid($room, 0, 2);
end_bidding($room);
expect(201, submit($room, 1, ['gave_up' => true]), 'failed');
expect(200, call('party_end', host($room)), 'party_end');
$totals = secrets($room)['scores'];
ok($totals === [-20, 0], 'totals from another game', $totals);

expect(200, call('party_start', host($room, $duel)), 'Head to Head');
dump($room);
duel_round($room, [0 => true, 1 => true]);
ok(hearts($room) === [3, 3], 'both right');
advance($room, secrets($room)['step']);
duel_round($room, [1 => true, 0 => false]);
ok(hearts($room) === [2, 3], 'a wrong answer costs a heart');
advance($room, secrets($room)['step']);
duel_round($room, [1 => false]);
ok(hearts($room) === [1, 2], 'so does no answer');
expect(200, call('release', host($room, ['contestant' => 1])), 'the rival leaves');
expect(409, call('party_advance', host($room, ['step' => secrets($room)['step']])), 'the match waits for them', 'few');
join_phone($room, 1);
advance($room, secrets($room)['step']);
duel_round($room, [0 => false, 1 => true]);
advance($room, secrets($room)['step']);
$ended = dump($room);
ok($ended['phase'] === 'end' && count(array_unique($ended['used'])) === 4, 'out of hearts: the end, no question twice', $ended);
$players = host_view($room)['players'];
ok(array_column($players, 'place') === [2, 1] && array_column($players, 'score') === [1, 3], 'the winner by the score of the match', $players);

expect(200, call('party_start', host($room, ['lang' => 'ar'] + $duel)), 'a rematch in Arabic');
ok(hearts($room) === [3, 3] && preg_match('/\p{Arabic}/u', secrets($room)['question']['text']) === 1, 'fresh hearts, an Arabic question');
for ($n = 0; $n < 3; $n++) {
    duel_round($room, [0 => false, 1 => false]);
    advance($room, secrets($room)['step']);
}
ok(dump($room)['phase'] === 'end' && array_column(host_view($room)['players'], 'place') === [1, 1], 'the last heart together: a draw');
expect(200, call('party_start', host($room, $duel)), 'a third match');
expect(200, call('party_end', host($room)), 'ended while answering');
ok(dump($room)['question'] === null && hearts($room) === [3, 3], 'the unfinished question is dropped');
expect(200, call('party_start', host($room, $auction)), 'The Big Bid again');
ok(dump($room)['scores'] === $totals, 'the totals carry on');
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
