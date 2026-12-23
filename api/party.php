<?php
// Party games (US-72, D-90): 2 to 8 players, one of them the game controller (party.html), the rest on their phones, one room for the evening.
// The game `bluff` is shown as Liar Liar / افتي يا معلم.
// Include-only: api/rooms.php loads it for the party_* calls and does the routing, room codes and tokens.
//
//   POST rooms.php?action=party_create   body { contestants: [{ name, color }], session, controller? } -> 201 { code, host_token }
//        controller true: contestant 0 plays on the host page; the reply also has its device_token. The host page
//        sends that token with party_start, party_advance and party_state, and then gets that player's view.
//   POST rooms.php?action=party_start    body { code, host_token, session, game: 'bluff', lang: 'en' | 'ar' } -> 200 view
//        409 { reason: 'few' } with fewer than PARTY_MIN phones, 'running' during a game, 'questions' when none is left
//   POST rooms.php?action=party_advance  body { code, host_token, session, step } -> 200 view
//        leaves step `step`; when the game has already left it, nothing changes (a double tap scores once)
//   POST rooms.php?action=party_end      body { code, host_token, session } -> 200 view
//        the standings now; a round without a result is dropped. Nothing changes when no game is running
//   GET  rooms.php?action=party_state&code=[&session=]  header X-Host-Token (host) or X-Device-Token (phone) -> 200 view
//   POST rooms.php?action=party_submit   body { code, device_token, step, text | option } -> 201 view
//        text: a fake answer; option: the picked option. 409 { reason }: late, sent, wait (plays from the next
//        round), truth (the fake is the real answer: try another), own (their own fake)
//
// Rules:
// - The server runs the game. game_rooms.party holds all of it, with the secrets (the real answer, who wrote
//   each fake); only this file reads it. Every reply is party_view(): built from named fields, step by step,
//   so a secret can't slip out before the result. The host gets no more than a phone: the host may be playing.
// - phase: lobby -> write -> pick -> result -> write ... -> end. `step` goes up on every move and is also the
//   question number (seq) of the entries in room_answers: fakes at the write step, option numbers at the pick step.
//   game_rooms.q_open stays 0, so the Phone buzzer answer call can't write there.
// - Every change locks the room row first (party_lock), so entries and moves are taken one at a time.
// - No cron: the host page calls party_advance when the view says `ready` (everyone is in, or the time and a
//   short grace are over), or when the host taps.
// - devices[i]: the phone that plays contestant i in this round, or null. A released, new or changed phone no
//   longer matches it: it holds nothing up and plays from the next round. What it has sent stays in the round.
// - Totals and used questions last until the room is closed.
const QUESTIONS_INCLUDE_ONLY = true; // questions.php: define its functions, handle no request
require_once __DIR__ . '/questions.php';

const PARTY_MIN = 2; // the controller and one more
const PARTY_MAX = 8;
const PARTY_GAMES = ['bluff'];
const PARTY_GRACE_MS = 2000;  // an entry sent in the last second may arrive this late
const BLUFF_ROUNDS = 6;
const BLUFF_WRITE_MS = 60000;
const BLUFF_PICK_MS = 30000;
const BLUFF_TEXT_MAX = 40;    // characters of a fake, the real answer and a filler
const BLUFF_PAIR_OPTIONS = 5; // with 2 players: one real, 2 fakes and 2 fillers, or the pick is a coin toss
const BLUFF_TRUTH_POINTS = 200;
const BLUFF_FOOL_POINTS = 100;
const BLUFF_COMEBACK_MIN = 300; // points behind the leader after a round

// ---------------------------------------------------------------------------
// Pure rules (tests/party.test.php)
// ---------------------------------------------------------------------------

/**
 * D-90 e: two answers with the same key are the same answer. No case, punctuation, spaces, invisible marks,
 * accents (as in Pele), tashkeel or Arabic letter variants, Arabic digits as 0-9, no leading the / a / an / ال.
 */
function match_key(string $text): string
{
    $key = fold_text($text);
    $key = (string) preg_replace('/[\x{0610}-\x{061A}\x{064B}-\x{065F}\x{0670}\x{0640}\p{Cf}]+/u', '', $key); // tashkeel, tatweel
    $key = strtr($key, [
        'أ' => 'ا', 'إ' => 'ا', 'آ' => 'ا', 'ٱ' => 'ا', 'ة' => 'ه', 'ى' => 'ي', 'ی' => 'ي', 'ک' => 'ك',
        '٠' => '0', '١' => '1', '٢' => '2', '٣' => '3', '٤' => '4', '٥' => '5', '٦' => '6', '٧' => '7', '٨' => '8', '٩' => '9',
        'á' => 'a', 'à' => 'a', 'â' => 'a', 'ä' => 'a', 'ã' => 'a', 'ç' => 'c', 'é' => 'e', 'è' => 'e', 'ê' => 'e', 'ë' => 'e',
        'í' => 'i', 'ï' => 'i', 'î' => 'i', 'ñ' => 'n', 'ó' => 'o', 'ô' => 'o', 'ö' => 'o', 'ú' => 'u', 'ü' => 'u',
    ]);
    $key = (string) preg_replace('/(?<=\d)[.٫](?=\d)/u', 'x', $key); // 3.5 is not 35
    $key = trim((string) preg_replace(['/\p{P}+/u', '/[\s\p{Z}]+/u'], ['', ' '], $key));
    $key = (string) preg_replace('/^(?:(?:the|an?) |(?:ال)+)(?=\S)/u', '', $key); // + : الألماس is الالماس by now, ألماس is الماس
    return str_replace(' ', '', $key); // "Spider-Man", "Spider Man" and "Spiderman"
}

/** An option as shown: one line, no invisible marks, a capital first letter, no final full stop. */
function tidy_option(string $text): string
{
    $text = (string) preg_replace(['/\p{Cf}+/u', '/[\s\p{Z}\p{Cc}]+/u'], ['', ' '], $text);
    $text = (string) preg_replace('/[.\s]+$/u', '', trim($text));
    return (string) preg_replace_callback('/^./us', function (array $m): string {
        return function_exists('mb_strtoupper') ? mb_strtoupper($m[0], 'UTF-8') : strtoupper($m[0]);
    }, $text);
}

/** The keys that count as the real answer: as shown, and everything in brackets, whole and cut at , ; / or أو. */
function truth_keys(string $answer, bool $arabic): array
{
    $texts = [$answer, choice_text($answer, $arabic)];
    preg_match_all('/\(([^)]*)\)?/u', $answer, $brackets);
    foreach ($brackets[1] as $inside) {
        $inside = (string) preg_replace('/^\s*(?:accept|يُ?قبل)\b\s*:?/ui', '', $inside);
        $texts = array_merge($texts, [$inside], preg_split('/[,،;؛\/]|\sor\s|\sأو\s/ui', $inside));
    }
    return array_values(array_unique(array_filter(array_map('match_key', $texts), 'strlen')));
}

/**
 * The options of a round in no special order (the caller shuffles): the real answer, the fakes (equal ones
 * once, with all their authors) and fillers up to $size. $fakes: contestant => text.
 * Each is { text, real, authors: [contestant], pickers: [] }.
 */
function bluff_options(string $answer, array $truthKeys, array $fakes, array $fillers, int $size): array
{
    $options = ['' => ['text' => $answer, 'real' => true, 'authors' => [], 'pickers' => []]];
    foreach ($fakes as $who => $text) {
        $key = match_key($text);
        if ($key === '' || in_array($key, $truthKeys, true)) {
            continue; // never two real answers, whatever is in the table
        }
        $options[$key] = $options[$key] ?? ['text' => $text, 'real' => false, 'authors' => [], 'pickers' => []];
        $options[$key]['authors'][] = $who;
    }
    foreach ($fillers as $text) {
        $key = match_key($text);
        if (count($options) < $size && $key !== '' && !isset($options[$key]) && !in_array($key, $truthKeys, true)) {
            $options[$key] = ['text' => $text, 'real' => false, 'authors' => [], 'pickers' => []];
        }
    }
    return array_values($options);
}

/** The options with their pickers. $picks: contestant => option number; a wrong number or an own fake doesn't count. */
function bluff_picked(array $options, array $picks): array
{
    foreach ($picks as $who => $option) {
        if (isset($options[$option]) && !in_array($who, $options[$option]['authors'], true)) {
            $options[$option]['pickers'][] = $who;
        }
    }
    return $options;
}

/** Points of the round, one per contestant: finding the real answer, and every pick of your fake (each author). */
function bluff_gains(array $options, int $names): array
{
    $gains = array_fill(0, $names, 0);
    foreach ($options as $option) {
        foreach ($option['pickers'] as $who) {
            $gains[$who] += $option['real'] ? BLUFF_TRUTH_POINTS : 0;
        }
        foreach ($option['authors'] as $who) {
            $gains[$who] += BLUFF_FOOL_POINTS * count($option['pickers']);
        }
    }
    return $gains;
}

/**
 * US-72, as US-71 in the other modes: one funny title per contestant, from the rounds of this game.
 * $log: a round each, { options: [{ real, authors, pickers }], scores: the totals after it }.
 * A title goes to whoever has the most of it (the first name on a tie), one each, in the order of $rules. It is
 * not passed down when its holder already has one, so a title is always true. null without a scored round.
 * Each is { key, n, of: the contestant the title names or null, found, fooled }.
 */
function bluff_awards(array $log, int $names): ?array
{
    if ($log === []) {
        return null;
    }
    $stats = array_fill(0, $names, ['found' => 0, 'fell' => 0, 'fooled' => 0, 'wrote' => 0, 'behind' => 0, 'by' => []]);
    foreach ($log as $round) {
        foreach ($round['scores'] as $who => $score) {
            $stats[$who]['behind'] = max($stats[$who]['behind'], max($round['scores']) - $score);
        }
        foreach ($round['options'] as $option) {
            foreach ($option['authors'] as $author) {
                $stats[$author]['wrote']++;
                $stats[$author]['fooled'] += count($option['pickers']);
            }
            foreach ($option['pickers'] as $who) {
                $stats[$who][$option['real'] ? 'found' : 'fell']++;
                foreach ($option['authors'] as $author) {
                    $stats[$who]['by'][$author] = ($stats[$who]['by'][$author] ?? 0) + 1;
                }
            }
        }
    }
    $final = end($log)['scores'];
    $leaders = array_keys($final, max($final), true);
    $rules = [ // key => [at least, how much of it a contestant has]
        'comeback' => [BLUFF_COMEBACK_MIN, fn (array $s, int $who): int => $leaders === [$who] ? $s['behind'] : 0],
        'liar' => [3, fn (array $s): int => $s['fooled']],
        'detector' => [3, fn (array $s): int => $s['found']],
        'fan' => [2, fn (array $s): int => $s['by'] ? max($s['by']) : 0],
        'gullible' => [3, fn (array $s): int => $s['fell']],
        'poker' => [3, fn (array $s): int => $s['fooled'] === 0 ? $s['wrote'] : 0],
    ];
    $awards = [];
    $give = function (int $who, string $key, int $n) use (&$awards, $stats): void {
        $s = $stats[$who];
        $awards[$who] = ['key' => $key, 'n' => $n, 'of' => $key === 'fan' ? array_search($n, $s['by'], true) : null,
            'found' => $s['found'], 'fooled' => $s['fooled']];
    };
    foreach ($rules as $key => [$min, $value]) {
        $values = array_map($value, $stats, array_keys($stats));
        $free = array_values(array_diff(array_keys($values, max($values), true), array_keys($awards)));
        if (max($values) >= $min && $free) {
            $give($free[0], $key, max($values));
        }
    }
    foreach ($stats as $who => $s) {
        if (!isset($awards[$who])) {
            $give($who, $s['wrote'] + $s['found'] + $s['fell'] === 0 ? 'snacks' : 'sport', 0);
        }
    }
    ksort($awards);
    return $awards;
}

/** The place of each score, 1 for the highest; equal scores share a place (300, 100, 300 -> 1, 3, 1). */
function party_places(array $scores): array
{
    return array_map(fn (int $score): int => 1 + count(array_filter($scores, fn (int $s): bool => $s > $score)), $scores);
}

// ---------------------------------------------------------------------------
// The room
// ---------------------------------------------------------------------------

/** 409 with a reason the page has its own text for. An open transaction ends with the request. */
function party_refuse(string $reason, string $message): void
{
    json_response(['error' => $message, 'reason' => $reason], 409);
}

/**
 * Lock the room and read its game. The lock is the first statement of the transaction, so everything read
 * after it is what the calls before this one left. party_save() ends it.
 */
function party_lock(PDO $pdo, array $room, ?string $session): array
{
    $pdo->beginTransaction();
    $stmt = $pdo->prepare('SELECT host_session, party FROM game_rooms WHERE id = ? FOR UPDATE');
    $stmt->execute([$room['id']]);
    $live = $stmt->fetch();
    if (!$live) {
        not_found('This game has ended or the code is wrong.');
    }
    if ($session !== null) {
        require_current_session($live, $session);
    }
    return json_decode((string) $live['party'], true);
}

function party_save(PDO $pdo, array $room, array $party): void
{
    $pdo->prepare('UPDATE game_rooms SET party = ?, q_seq = ?, version = version + 1, seen_at = NOW() WHERE id = ?')
        ->execute([json_encode($party, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), $party['step'], $room['id']]);
    $pdo->commit();
}

/** The phone (hash of its token) of each joined contestant. */
function party_phones(PDO $pdo, array $room): array
{
    $stmt = $pdo->prepare('SELECT contestant, device_hash FROM room_players WHERE room_id = ? ORDER BY contestant');
    $stmt->execute([$room['id']]);
    return $stmt->fetchAll(PDO::FETCH_KEY_PAIR);
}

/** The contestants who play this round and are still on the phone they started it with. */
function party_active(array $party, array $phones): array
{
    return array_keys(array_filter($party['devices'], fn (?string $hash, int $i): bool => $hash !== null && $hash === ($phones[$i] ?? null), ARRAY_FILTER_USE_BOTH));
}

/** What was sent at this step: contestant => text, in order of arrival. */
function party_entries(PDO $pdo, array $room, int $step): array
{
    $stmt = $pdo->prepare('SELECT contestant, text FROM room_answers WHERE room_id = ? AND seq = ? ORDER BY received_ms, contestant');
    $stmt->execute([$room['id'], $step]);
    return $stmt->fetchAll(PDO::FETCH_KEY_PAIR);
}

/**
 * The only reply about a game, for the host ($you null) or one phone. Named fields only: the real answer,
 * the authors and the pickers are added at the result and nowhere else.
 */
function party_view(PDO $pdo, array $room, array $party, ?int $you): array
{
    [, $players] = room_view($pdo, $room);
    $phones = party_phones($pdo, $room);
    $active = party_active($party, $phones);
    $seat = in_array($you, $active, true) ? $you : null; // a phone that took over a name must not see what the first one sent
    $input = in_array($party['phase'], ['write', 'pick'], true);
    $sent = $input ? party_entries($pdo, $room, $party['step']) : [];
    $places = party_places($party['scores']);
    foreach ($players as $i => $player) {
        $players[$i] += [
            'score' => $party['scores'][$i],
            'place' => $places[$i],
            'playing' => in_array($i, $active, true),
            'sent' => isset($sent[$i]),
        ];
    }
    $now = now_ms();
    $view = [
        'now' => $now,
        'you' => $you,
        'players' => $players,
        'game' => $party['game'],
        'phase' => $party['phase'],
        'step' => $party['step'],
        'round' => $party['round'],
        'rounds' => BLUFF_ROUNDS,
        'lang' => $party['lang'],
    ];
    if ($party['phase'] === 'end') {
        $view['awards'] = bluff_awards($party['log'] ?? [], $room['names']);
    }
    if ($party['phase'] === 'lobby' || $party['phase'] === 'end') {
        return $view;
    }
    $view['question'] = $party['question']['text'];
    if ($input) {
        $view['deadline'] = $party['deadline'];
        $view['ready'] = $now > $party['deadline'] + PARTY_GRACE_MS || array_diff($active, array_keys($sent)) === [];
        $mine = $seat === null ? null : ($sent[$seat] ?? null);
        $view['mine'] = $mine !== null && $party['phase'] === 'pick' ? (int) $mine : $mine;
    }
    if ($party['phase'] === 'pick') {
        $view['options'] = array_map(fn (array $o): array => [
            'text' => $o['text'],
            'own' => $seat !== null && in_array($seat, $o['authors'], true),
        ], $party['options']);
    }
    if ($party['phase'] === 'result') {
        $view['options'] = $party['options'];
        $view['gains'] = $party['gains'];
    }
    return $view;
}

// ---------------------------------------------------------------------------
// Bluff: moving between steps
// ---------------------------------------------------------------------------

/** A random question that fits the rules of US-72 and was not used in this room, or null. */
function bluff_question(PDO $pdo, string $lang, array $used): ?array
{
    $arabic = $lang === 'ar';
    $shown = $arabic ? 'text_ar' : 'text';
    $rows = $pdo->query(
        'SELECT ' . CELL_COLUMNS . " FROM questions
          WHERE image = '' AND points IN (SELECT points FROM point_values WHERE enabled = 1) ORDER BY RAND()"
    );
    foreach ($rows as $r) {
        if (in_array((int) $r['id'], $used, true) || ($arabic && !has_arabic($r))) {
            continue;
        }
        $right = streak_choice($r['answer'], $arabic ? $r['answer_ar'] : null);
        $wrong = stored_choices($r, $arabic, $right);
        if ($wrong === null || text_length($right[$shown]) > BLUFF_TEXT_MAX) {
            continue;
        }
        if ($arabic && preg_match('/\p{Latin}/u', $right[$shown]) && !preg_match('/\p{Arabic}/u', $right[$shown])) {
            continue; // "Character.AI" among Arabic fakes gives itself away (D-90 c)
        }
        $fillers = array_map(fn (array $choice): string => tidy_option($choice[$shown]), $wrong);
        return [
            'id' => (int) $r['id'],
            'text' => $arabic ? $r['question_ar'] : $r['question'],
            'answer' => tidy_option($right[$shown]),
            // both languages: the answer typed in the other one is still the answer
            'truth' => array_merge(truth_keys($r['answer'], false), truth_keys((string) $r['answer_ar'], true)),
            // a longer one could not be a player's fake, so it would give itself away
            'fillers' => array_values(array_filter($fillers, fn (string $text): bool => text_length($text) <= BLUFF_TEXT_MAX)),
        ];
    }
    return null;
}

/** The next round's writing step with the phones joined now, or the end when the rounds or questions are over. */
function bluff_next_round(PDO $pdo, array $room, array $party): array
{
    $question = $party['round'] < BLUFF_ROUNDS ? bluff_question($pdo, $party['lang'], $party['used']) : null;
    $party['step']++;
    $party['options'] = [];
    $party['question'] = $question;
    if ($question === null) {
        $party['phase'] = 'end';
        return $party;
    }
    $phones = party_phones($pdo, $room);
    $party['phase'] = 'write';
    $party['round']++;
    $party['used'][] = $question['id'];
    $party['devices'] = array_map(fn (int $i): ?string => $phones[$i] ?? null, range(0, $room['names'] - 1));
    $party['deadline'] = now_ms() + BLUFF_WRITE_MS;
    return $party;
}

/** Leave the current step. */
function bluff_advance(PDO $pdo, array $room, array $party): array
{
    if ($party['phase'] === 'result') {
        return bluff_next_round($pdo, $room, $party);
    }
    $playing = array_filter($party['devices']);
    $entries = array_intersect_key(party_entries($pdo, $room, $party['step']), $playing);
    if ($party['phase'] === 'write') {
        $question = $party['question'];
        $size = count($playing) < 3 ? BLUFF_PAIR_OPTIONS : count($playing) + 1;
        $party['options'] = shuffled(bluff_options($question['answer'], $question['truth'], $entries, shuffled($question['fillers']), $size));
        $party['phase'] = 'pick';
        $party['deadline'] = now_ms() + BLUFF_PICK_MS;
    } else {
        $party['options'] = bluff_picked($party['options'], array_map('intval', $entries));
        $party['gains'] = bluff_gains($party['options'], $room['names']);
        $party['scores'] = array_map(fn (int $score, int $gain): int => $score + $gain, $party['scores'], $party['gains']);
        $party['log'][] = [ // for the awards at the end
            'options' => array_map(fn (array $o): array => ['real' => $o['real'], 'authors' => $o['authors'], 'pickers' => $o['pickers']], $party['options']),
            'scores' => $party['scores'],
        ];
        $party['phase'] = 'result';
    }
    $party['step']++;
    return $party;
}

// ---------------------------------------------------------------------------
// Calls
// ---------------------------------------------------------------------------

function party_create(PDO $pdo, array $body): void
{
    $session = require_session($body['session'] ?? null);
    $list = state_list($body['contestants'] ?? null, 'contestants', PARTY_MIN, PARTY_MAX);
    foreach ($list as $i => $c) {
        $c = state_object($c, "contestants[$i]");
        $c['name'] = is_string($c['name'] ?? null) ? trim($c['name']) : null;
        $c['score'] = 0; // the totals are in the party column
        $list[$i] = $c;
    }
    $contestants = state_contestants($list, PARTY_MAX);
    $names = array_map(fn (array $c): string => fold_text($c['name']), $contestants);
    if (count(array_unique($names)) < count($names)) {
        bad_request('Names must be unique');
    }
    $party = [
        'game' => null, 'phase' => 'lobby', 'step' => 0, 'round' => 0, 'lang' => null, 'deadline' => 0,
        'question' => null, 'options' => [], 'gains' => [], 'used' => [], 'log' => [],
        'devices' => array_fill(0, count($contestants), null),
        'scores' => array_fill(0, count($contestants), 0),
    ];
    $pdo->beginTransaction(); // no room is left behind when the party column is missing
    [$code, $token] = insert_room($pdo, $session, ['mode' => 'party', 'contestants' => $contestants], false);
    $pdo->prepare('UPDATE game_rooms SET party = ? WHERE code = ?')->execute([json_encode($party), $code]);
    $reply = ['code' => $code, 'host_token' => $token];
    if (($body['controller'] ?? false) === true) {
        $reply['device_token'] = new_token();
        $pdo->prepare('INSERT INTO room_players (room_id, contestant, device_hash) SELECT id, 0, ? FROM game_rooms WHERE code = ?')
            ->execute([token_hash($reply['device_token']), $code]);
    }
    $pdo->commit();
    json_response($reply, 201);
}

/** The contestant who plays on the host page, or null: no token, or the name was released. */
function party_seat(PDO $pdo, array $room, $token): ?int
{
    $seat = is_token($token) ? array_search(token_hash($token), party_phones($pdo, $room), true) : false;
    return $seat === false ? null : $seat;
}

function party_start(PDO $pdo, array $body): void
{
    $room = require_question_host($pdo, $body);
    $game = $body['game'] ?? null;
    $lang = $body['lang'] ?? null;
    if (!in_array($game, PARTY_GAMES, true)) {
        bad_request('game must be one of: ' . implode(', ', PARTY_GAMES));
    }
    if (!in_array($lang, ['en', 'ar'], true)) {
        bad_request('lang must be en or ar');
    }
    $party = party_lock($pdo, $room, $body['session']);
    if ($party['phase'] !== 'lobby' && $party['phase'] !== 'end') {
        party_refuse('running', 'A game is already running.');
    }
    if (count(party_phones($pdo, $room)) < PARTY_MIN) {
        party_refuse('few', 'At least ' . PARTY_MIN . ' players must join first.');
    }
    $party = bluff_next_round($pdo, $room, ['game' => $game, 'lang' => $lang, 'round' => 0, 'log' => []] + $party);
    if ($party['phase'] === 'end') {
        party_refuse('questions', 'There are no more questions for this game.');
    }
    party_save($pdo, $room, $party);
    json_response(party_view($pdo, $room, $party, party_seat($pdo, $room, $body['device_token'] ?? null)));
}

function party_advance(PDO $pdo, array $body): void
{
    $room = require_question_host($pdo, $body);
    $step = parse_int($body['step'] ?? null);
    if ($step === null) {
        bad_request('step must be the step to leave');
    }
    $party = party_lock($pdo, $room, $body['session']);
    if ($step === $party['step'] && in_array($party['phase'], ['write', 'pick', 'result'], true)) {
        $party = bluff_advance($pdo, $room, $party);
        party_save($pdo, $room, $party);
    } else {
        $pdo->commit();
    }
    json_response(party_view($pdo, $room, $party, party_seat($pdo, $room, $body['device_token'] ?? null)));
}

/** The host ends the game early: the standings, with the points of the finished rounds. */
function party_end(PDO $pdo, array $body): void
{
    $room = require_question_host($pdo, $body);
    $party = party_lock($pdo, $room, $body['session']);
    if ($party['phase'] === 'lobby' || $party['phase'] === 'end') {
        $pdo->commit();
    } else {
        $party = ['phase' => 'end', 'step' => $party['step'] + 1, 'options' => [], 'question' => null] + $party;
        party_save($pdo, $room, $party);
    }
    json_response(party_view($pdo, $room, $party, party_seat($pdo, $room, $body['device_token'] ?? null)));
}

function party_state(PDO $pdo): void
{
    $room = find_room($pdo, require_room_code($_GET['code'] ?? null));
    $hostToken = $_SERVER['HTTP_X_HOST_TOKEN'] ?? null;
    $you = null;
    if ($hostToken !== null) {
        require_host($room, $hostToken);
        require_current_session($room, require_session($_GET['session'] ?? null));
        $you = party_seat($pdo, $room, $_SERVER['HTTP_X_DEVICE_TOKEN'] ?? null);
    } else {
        $you = require_player($pdo, $room, $_SERVER['HTTP_X_DEVICE_TOKEN'] ?? null);
    }
    $stmt = $pdo->prepare('SELECT party FROM game_rooms WHERE id = ?');
    $stmt->execute([$room['id']]);
    $party = json_decode((string) $stmt->fetchColumn(), true);
    if (!is_array($party)) { // closed since find_room()
        not_found('This game has ended or the code is wrong.');
    }
    json_response(party_view($pdo, $room, $party, $you));
}

/** A fake at the writing step or an option number at the picking step: once per player and step. */
function party_submit(PDO $pdo, array $body): void
{
    $room = find_room($pdo, require_room_code($body['code'] ?? null));
    require_player($pdo, $room, $body['device_token'] ?? null); // 401 / 403 before the lock
    $party = party_lock($pdo, $room, null);
    $you = require_player($pdo, $room, $body['device_token']); // a release may have come in between
    $now = now_ms();
    if (($body['step'] ?? null) !== $party['step'] || !in_array($party['phase'], ['write', 'pick'], true) ||
        $now > $party['deadline'] + PARTY_GRACE_MS) {
        party_refuse('late', 'Too late: this step is over.');
    }
    if (!in_array($you, party_active($party, party_phones($pdo, $room)), true)) {
        party_refuse('wait', 'You play from the next round.');
    }
    if (isset(party_entries($pdo, $room, $party['step'])[$you])) { // before the truth check: no more guessing once locked
        party_refuse('sent', 'You have already sent yours.');
    }
    $text = $party['phase'] === 'write' ? bluff_fake($body, $party) : bluff_pick($body, $party, $you);
    $pdo->prepare('INSERT INTO room_answers (room_id, seq, contestant, text, received_ms) VALUES (?, ?, ?, ?, ?)')
        ->execute([$room['id'], $party['step'], $you, $text, $now]);
    $pdo->commit();
    json_response(party_view($pdo, $room, $party, $you), 201);
}

/** The fake to store: tidied, 1 to 40 characters, not the real answer. */
function bluff_fake(array $body, array $party): string
{
    $text = tidy_option(answer_text($body['text'] ?? null));
    $key = match_key($text);
    if ($key === '') {
        bad_request('Type an answer first.');
    }
    if (text_length($text) > BLUFF_TEXT_MAX) {
        bad_request('A fake answer can be at most ' . BLUFF_TEXT_MAX . ' characters.');
    }
    if (in_array($key, $party['question']['truth'], true)) {
        party_refuse('truth', 'That is too close to the real answer. Try another.');
    }
    return $text;
}

function bluff_pick(array $body, array $party, int $you): string
{
    $option = $body['option'] ?? null;
    if (!is_int($option) || !isset($party['options'][$option])) {
        bad_request('option must be one of the options shown');
    }
    if (in_array($you, $party['options'][$option]['authors'], true)) {
        party_refuse('own', 'You can\'t pick your own answer.');
    }
    return (string) $option;
}
