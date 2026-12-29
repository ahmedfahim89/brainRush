<?php
// Party games (US-72, D-90): 2 to 8 players, one of them the game controller (party.html), the rest on their phones, one room for the evening.
// The game `bluff` is shown as Liar Liar / افتي يا معلم, `imposter` (US-73) as Who's the Faker? / واحد بيشتغلنا,
// `auction` (US-74) as The Big Bid / بوق كبير, `duel` (US-77) as Head to Head / راس براس, `fina` (US-75) as Meen Fina? / مين فينا؟.
// Include-only: api/rooms.php loads it for the party_* calls and does the routing, room codes and tokens.
//
//   POST rooms.php?action=party_create   body { contestants: [{ name, color, avatar? }], session, controller? } -> 201 { code, host_token }
//        controller true: contestant 0 plays on the host page; the reply also has its device_token. The host page
//        sends that token with party_start, party_advance and party_state, and then gets that player's view.
//   POST rooms.php?action=party_start    body { code, host_token, session, game: 'bluff' | 'imposter' | 'auction' | 'fina' | 'duel', lang: 'en' | 'ar' } -> 200 view
//        409 { reason }: few / few3 (fewer phones than PARTY_GAMES asks for), pair (duel: the room must have 2 names),
//        running (during a game),
//        questions / words / prompts (none is left in this room)
//   POST rooms.php?action=party_advance  body { code, host_token, session, step } -> 200 view
//        leaves step `step`; when the game has already left it, nothing changes (a double tap scores once)
//        409 few3: no next round of imposter or fina with fewer than 3 phones
//        auction: the bidding and the delivery are only left when the view says `ready`; before that nothing changes
//        duel: the same for the question, because the controller may be the rival
//   POST rooms.php?action=party_end      body { code, host_token, session } -> 200 view
//        the standings now; a round without a result is dropped. Nothing changes when no game is running
//   GET  rooms.php?action=party_state&code=[&session=]  header X-Host-Token (host) or X-Device-Token (phone) -> 200 view
//   POST rooms.php?action=party_submit   body { code, device_token, step, text | option } -> 201 view
//        text: a fake answer; option: the picked option, the contestant voted for, or the guessed word.
//        409 { reason }: late, sent, wait (plays from the next round), truth (the fake is the real answer: try
//        another), own (their own fake, or in imposter a vote for themselves), faker (only the caught faker guesses)
//        auction: bid (the whole amount) while bidding, 409 outbid / leading; then count (the whole count) or
//        gave_up: true, only from the one who counts, else 409 judge. A controller who does not play has no
//        device_token and sends { code, host_token, session, step, count | gave_up } instead
//
// Rules:
// - The server runs the game. game_rooms.party holds all of it, with the secrets (the real answer, who wrote
//   each fake, the word, the faker); only this file reads it. Every reply is party_view(): built from named fields, step by step,
//   so a secret can't slip out before the result. The host gets no more than a phone: the host may be playing.
// - phase: lobby -> write -> pick -> result -> write ... -> end; imposter: talk -> vote -> guess (only when the
//   faker is caught and still there) -> result; auction: bid -> deliver -> result, or straight to the result
//   when nobody bids; fina: vote -> result; duel: pick -> result, until a player has no hearts left. `step` goes up on every move and is also the
//   question number (seq) of the entries in room_answers: fakes at the write step, option numbers at the pick step
//   and the guess, contestants at the vote. Nothing is sent at the talk step: it ends by time or by the host.
//   Bids and the count are kept in the party column: room_answers takes one entry per player and step.
//   game_rooms.q_open stays 0, so the Phone buzzer answer call can't write there.
// - Every change locks the room row first (party_lock), so entries and moves are taken one at a time.
// - No cron: the host page calls party_advance when the view says `ready` (everyone who can send is in, or the time and a
//   short grace are over), or when the host taps.
// - devices[i]: the phone that plays contestant i in this round, or null. A released, new or changed phone no
//   longer matches it: it holds nothing up and plays from the next round. What it has sent stays in the round.
// - Totals, used questions and used words last until the room is closed. A duel has its own score (right answers) and
//   hearts, counted from its log, and leaves the totals alone.
const QUESTIONS_INCLUDE_ONLY = true; // questions.php: define its functions, handle no request
require_once __DIR__ . '/questions.php';

const PARTY_MIN = 2; // the controller and one more
const PARTY_MAX = 8;
const PARTY_GAMES = ['bluff' => PARTY_MIN, 'imposter' => 3, 'auction' => PARTY_MIN, 'fina' => 3, 'duel' => PARTY_MIN]; // the phones each game needs
const PARTY_ENTRY = ['write', 'pick', 'vote', 'guess']; // the phases that take one entry per player
const PARTY_GRACE_MS = 2000;  // an entry sent in the last second may arrive this late
const PARTY_AVATAR_MAX = 4;    // characters: one emoji
const BLUFF_ROUNDS = 6;
const BLUFF_WRITE_MS = 60000;
const BLUFF_PICK_MS = 30000;
const BLUFF_TEXT_MAX = 40;    // characters of a fake, the real answer and a filler
const BLUFF_PAIR_OPTIONS = 5; // with 2 players: one real, 2 fakes and 2 fillers, or the pick is a coin toss
const BLUFF_TRUTH_POINTS = 200;
const BLUFF_FOOL_POINTS = 100;
const PARTY_COMEBACK_MIN = 300; // points behind the leader after a round
const IMPOSTER_ROUNDS = 5;
const IMPOSTER_TALK_MS = 180000;
const IMPOSTER_VOTE_MS = 30000;
const IMPOSTER_GUESS_MS = 20000;
const IMPOSTER_CHOICES = 4;    // words in the last chance; a theme with fewer is not used
const IMPOSTER_VOTE_POINTS = 100;
const IMPOSTER_ESCAPE_POINTS = 200;
const IMPOSTER_GUESS_POINTS = 100;
const AUCTION_ROUNDS = 6;
const AUCTION_BID_MS = 20000;
const AUCTION_LATE_BID_MS = 6000; // a bid leaves at least this much time to answer it
const AUCTION_DELIVER_MS = 45000;
const AUCTION_BID_MAX = 30;      // AUCTION_BID_MAX in js/party-view.js
const AUCTION_POINTS = 10;       // for each one that was bid
const AUCTION_HOST = -1;         // the judge when the controller only runs the page
const FINA_ROUNDS = 8;
const FINA_VOTE_MS = 20000;
const FINA_AGREE = 2;           // votes a top choice needs
const FINA_POINTS = 100;         // for a vote for a top choice
const DUEL_PICK_MS = 30000;
const DUEL_HEARTS = 3;           // DUEL_HEARTS in js/party-view.js
const PARTY_TITLES = ['bluff' => 'Liar Liar', 'imposter' => 'Who\'s the Faker?', 'auction' => 'The Big Bid', 'fina' => 'Meen Fina?', 'duel' => 'Head to Head']; // in the game log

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
 * null without a scored round. Each is { key, n, of: the contestant the title names or null, found, fooled }.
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
        'comeback' => [PARTY_COMEBACK_MIN, fn (array $s, int $who): int => $leaders === [$who] ? $s['behind'] : 0],
        'liar' => [3, fn (array $s): int => $s['fooled']],
        'detector' => [3, fn (array $s): int => $s['found']],
        'fan' => [2, fn (array $s): int => $s['by'] ? max($s['by']) : 0],
        'gullible' => [3, fn (array $s): int => $s['fell']],
        'poker' => [3, fn (array $s): int => $s['fooled'] === 0 ? $s['wrote'] : 0],
    ];
    $titles = party_titles($stats, $rules);
    $awards = [];
    foreach ($stats as $who => $s) {
        [$key, $n] = $titles[$who] ?? [$s['wrote'] + $s['found'] + $s['fell'] === 0 ? 'snacks' : 'sport', 0];
        $awards[] = ['key' => $key, 'n' => $n, 'of' => $key === 'fan' ? array_search($n, $s['by'], true) : null,
            'found' => $s['found'], 'fooled' => $s['fooled']];
    }
    return $awards;
}

/**
 * contestant => [title, how much of it]; whoever gets none is left out. $rules: title => [at least, value(stats, contestant)].
 * A title goes to whoever has the most of it (the first name on a tie), one each, in the order of $rules. It is
 * not passed down when its holder already has one, so a title is always true.
 */
function party_titles(array $stats, array $rules): array
{
    $titles = [];
    foreach ($rules as $key => [$min, $value]) {
        $values = array_map($value, $stats, array_keys($stats));
        $free = array_values(array_diff(array_keys($values, max($values), true), array_keys($titles)));
        if (max($values) >= $min && $free) {
            $titles[$free[0]] = [$key, max($values)];
        }
    }
    return $titles;
}

/**
 * US-73: a word not in $used and the choices of the last chance, or null when none is left.
 * $rows: { id, text, theme (in the game's language) }; $used: ids. The wrong choices are words not yet played in
 * this room, because a played one is an obvious wrong answer; played ones only when the theme runs short.
 */
function imposter_draw(array $rows, array $used): ?array
{
    $themes = [];
    foreach (shuffled($rows) as $row) {
        $themes[$row['theme']][] = $row;
    }
    $themes = array_filter($themes, fn (array $words): bool => count($words) >= IMPOSTER_CHOICES);
    $fresh = fn (array $row): bool => !in_array((int) $row['id'], $used, true);
    $open = array_filter(array_merge([], ...array_values($themes)), $fresh);
    if (!$open) {
        return null;
    }
    $word = $open[array_rand($open)];
    $others = array_filter($themes[$word['theme']], fn (array $row): bool => $row['id'] !== $word['id']);
    $others = array_merge(array_filter($others, $fresh), array_filter($others, fn (array $row): bool => !$fresh($row)));
    return [
        'id' => (int) $word['id'],
        'text' => $word['theme'],
        'word' => $word['text'],
        'choices' => shuffled(array_column(array_merge([$word], array_slice($others, 0, IMPOSTER_CHOICES - 1)), 'text')),
    ];
}

/** Caught: alone at the top of the vote. $votes: the contestant each one voted for, or null. */
function imposter_caught(array $votes, int $faker): bool
{
    $counts = array_count_values(array_filter($votes, 'is_int'));
    return $counts !== [] && array_keys($counts, max($counts), true) === [$faker];
}

/** Points of the round, one per contestant. $right: the caught faker picked the word. */
function imposter_gains(array $votes, int $faker, bool $caught, bool $right): array
{
    $gains = array_map(fn (?int $vote): int => $vote === $faker ? IMPOSTER_VOTE_POINTS : 0, $votes);
    $gains[$faker] = $caught ? ($right ? IMPOSTER_GUESS_POINTS : 0) : IMPOSTER_ESCAPE_POINTS;
    return $gains;
}

/**
 * US-73: as bluff_awards(). $log: a round each, { faker, votes, caught, right: null without a guess, scores }.
 * Each is { key, n, of: null, found: correct votes, escaped }.
 */
function imposter_awards(array $log, int $names): ?array
{
    if ($log === []) {
        return null;
    }
    $stats = array_fill(0, $names, ['found' => 0, 'astray' => 0, 'suspect' => 0, 'escaped' => 0, 'thief' => 0, 'behind' => 0, 'sent' => 0]);
    foreach ($log as $round) {
        $faker = $round['faker'];
        foreach ($round['scores'] as $who => $score) {
            $stats[$who]['behind'] = max($stats[$who]['behind'], max($round['scores']) - $score);
        }
        foreach ($round['votes'] as $who => $vote) {
            if ($vote === null) {
                continue;
            }
            $stats[$who]['sent']++;
            if ($vote === $faker) {
                $stats[$who]['found']++;
            } else {
                $stats[$vote]['suspect']++;
                $stats[$who]['astray'] += $who === $faker ? 0 : 1;
            }
        }
        $stats[$faker]['escaped'] += $round['caught'] ? 0 : 1;
        $stats[$faker]['thief'] += $round['right'] === true ? 1 : 0;
        $stats[$faker]['sent'] += $round['right'] === null ? 0 : 1;
    }
    $final = end($log)['scores'];
    $leaders = array_keys($final, max($final), true);
    $titles = party_titles($stats, [
        'comeback' => [PARTY_COMEBACK_MIN, fn (array $s, int $who): int => $leaders === [$who] ? $s['behind'] : 0],
        'escape' => [1, fn (array $s): int => $s['escaped']],
        'thief' => [1, fn (array $s): int => $s['thief']],
        'detective' => [3, fn (array $s): int => $s['found']],
        'suspect' => [3, fn (array $s): int => $s['suspect']],
        'astray' => [3, fn (array $s): int => $s['astray']],
    ]);
    $awards = [];
    foreach ($stats as $who => $s) {
        [$key, $n] = $titles[$who] ?? [$s['sent'] === 0 ? 'snacks' : 'sport', 0];
        $awards[] = ['key' => $key, 'n' => $n, 'of' => null, 'found' => $s['found'], 'escaped' => $s['escaped']];
    }
    return $awards;
}

/** US-75: the players with the most votes, or none when nobody has FINA_AGREE. $votes: the contestant each one voted for, or null. */
function fina_top(array $votes): array
{
    $counts = array_count_values(array_filter($votes, 'is_int'));
    return $counts !== [] && max($counts) >= FINA_AGREE ? array_keys($counts, max($counts), true) : [];
}

/**
 * US-75: as bluff_awards(). $log: a round each, { votes, top, scores }.
 * Each is { key, n, of: null, found: votes for a top choice, got: votes received }.
 */
function fina_awards(array $log, int $names): ?array
{
    if ($log === []) {
        return null;
    }
    $stats = array_fill(0, $names, ['found' => 0, 'got' => 0, 'self' => 0, 'alone' => 0, 'behind' => 0, 'sent' => 0]);
    foreach ($log as $round) {
        foreach ($round['scores'] as $who => $score) {
            $stats[$who]['behind'] = max($stats[$who]['behind'], max($round['scores']) - $score);
        }
        $counts = array_count_values(array_filter($round['votes'], 'is_int'));
        foreach ($round['votes'] as $who => $vote) {
            if ($vote === null) {
                continue;
            }
            $stats[$who]['sent']++;
            $stats[$vote]['got']++;
            $stats[$who]['found'] += in_array($vote, $round['top'], true) ? 1 : 0;
            $stats[$who]['self'] += $vote === $who ? 1 : 0;
            $stats[$who]['alone'] += $counts[$vote] === 1 ? 1 : 0;
        }
    }
    $final = end($log)['scores'];
    $leaders = array_keys($final, max($final), true);
    $titles = party_titles($stats, [
        'comeback' => [PARTY_COMEBACK_MIN, fn (array $s, int $who): int => $leaders === [$who] ? $s['behind'] : 0],
        'star' => [5, fn (array $s): int => $s['got']],
        'knows' => [4, fn (array $s): int => $s['found']],
        'ownfan' => [2, fn (array $s): int => $s['self']],
        'mind' => [3, fn (array $s): int => $s['alone']],
    ]);
    $awards = [];
    foreach ($stats as $who => $s) {
        [$key, $n] = $titles[$who] ?? [$s['sent'] === 0 ? 'snacks' : 'sport', 0];
        $awards[] = ['key' => $key, 'n' => $n, 'of' => null, 'found' => $s['found'], 'got' => $s['got']];
    }
    return $awards;
}

/**
 * US-74: who counts: the controller's page when the controller does not play ($plays), else the first active player
 * who is not the bidder. The controller is contestant 0, so they come first. null: nobody is left to count.
 */
function auction_judge(bool $plays, ?int $bidder, array $active): ?int
{
    return $plays ? (array_values(array_diff($active, [$bidder]))[0] ?? null) : AUCTION_HOST;
}

/** Points of the round, one per contestant. $outcome: nobids, delivered, failed or nojudge. */
function auction_gains(?int $bidder, int $bid, string $outcome, int $names): array
{
    $gains = array_fill(0, $names, 0);
    $sign = ['delivered' => 1, 'failed' => -1][$outcome] ?? 0;
    if ($sign !== 0) {
        $gains[$bidder] = $sign * AUCTION_POINTS * $bid;
    }
    return $gains;
}

/**
 * US-74: as bluff_awards(). $log: a round each, { bidder, bid, count, outcome, bids: how many each one made, scores }.
 * Each is { key, n, of: null, won: rounds they won the bidding of, kept: bids delivered }.
 */
function auction_awards(array $log, int $names): ?array
{
    if ($log === []) {
        return null;
    }
    $stats = array_fill(0, $names, ['won' => 0, 'kept' => 0, 'failed' => 0, 'close' => 0, 'top' => 0, 'raised' => 0, 'behind' => 0, 'sent' => 0]);
    foreach ($log as $round) {
        foreach ($round['scores'] as $who => $score) {
            $stats[$who]['behind'] = max($stats[$who]['behind'], max($round['scores']) - $score);
            $stats[$who]['sent'] += $round['bids'][$who];
            $stats[$who]['raised'] += $who === $round['bidder'] ? 0 : $round['bids'][$who];
        }
        if ($round['bidder'] === null) {
            continue;
        }
        $bidder = &$stats[$round['bidder']];
        $bidder['won']++;
        $bidder['top'] = max($bidder['top'], $round['bid']);
        $bidder['kept'] += $round['outcome'] === 'delivered' ? 1 : 0;
        $bidder['failed'] += $round['outcome'] === 'failed' ? 1 : 0;
        $bidder['close'] += $round['outcome'] === 'failed' && $round['count'] === $round['bid'] - 1 ? 1 : 0;
        unset($bidder);
    }
    $final = end($log)['scores'];
    $leaders = array_keys($final, max($final), true);
    $titles = party_titles($stats, [
        'comeback' => [PARTY_COMEBACK_MIN, fn (array $s, int $who): int => $leaders === [$who] ? $s['behind'] : 0],
        'kept' => [2, fn (array $s): int => $s['kept']],
        'talk' => [2, fn (array $s): int => $s['failed']],
        'close' => [1, fn (array $s): int => $s['close']],
        'spender' => [10, fn (array $s): int => $s['top']],
        'raiser' => [5, fn (array $s): int => $s['raised']],
    ]);
    $awards = [];
    foreach ($stats as $who => $s) {
        [$key, $n] = $titles[$who] ?? [$s['sent'] === 0 ? 'snacks' : 'sport', 0];
        $awards[] = ['key' => $key, 'n' => $n, 'of' => null, 'won' => $s['won'], 'kept' => $s['kept']];
    }
    return $awards;
}

/**
 * US-77: the score (right answers) and the hearts left of each player. $log: a question each, { right: [bool, bool] }.
 * Both get every question, so whoever has more hearts has the higher score, and losing the last heart together is a draw.
 */
function duel_standing(array $log, int $names): array
{
    $scores = array_fill(0, $names, 0);
    foreach ($log as $round) {
        $scores = array_map(fn (int $score, bool $right): int => $score + (int) $right, $scores, $round['right']);
    }
    return ['scores' => $scores, 'hearts' => array_map(fn (int $score): int => max(0, DUEL_HEARTS - (count($log) - $score)), $scores)];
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
 * the authors and the pickers are added at the result and nowhere else. US-73: the word or the faker's role goes to
 * their own seat at the talk step, the choices to the caught faker's seat; nothing else may differ between phones.
 * $now: when $party was read, if that was not under the lock; the pages drop a view older than the one they show.
 */
function party_view(PDO $pdo, array $room, array $party, ?int $you, ?int $now = null): array
{
    [, $players] = room_view($pdo, $room);
    $phones = party_phones($pdo, $room);
    $active = party_active($party, $phones);
    $seat = in_array($you, $active, true) ? $you : null; // a phone that took over a name must not see what the first one sent
    $phase = $party['phase'];
    $game = $party['game'];
    $input = in_array($phase, PARTY_ENTRY, true);
    $sent = $input ? party_entries($pdo, $room, $party['step']) : [];
    $duel = $game === 'duel' && $phase !== 'lobby' ? duel_standing($party['log'], $room['names']) : null;
    $scores = $duel['scores'] ?? $party['scores'];
    $places = party_places($scores);
    foreach ($players as $i => $player) {
        $players[$i] += [
            'avatar' => $party['avatars'][$i] ?? '', // not in a room made before US-78
            'score' => $scores[$i],
            'place' => $places[$i],
            'playing' => in_array($i, $active, true),
            'sent' => isset($sent[$i]),
        ] + ($duel ? ['hearts' => $duel['hearts'][$i]] : []);
    }
    $now = $now ?? now_ms();
    $view = [
        'now' => $now,
        'you' => $you,
        'players' => $players,
        'game' => $game,
        'phase' => $phase,
        'step' => $party['step'],
        'round' => $party['round'],
        'rounds' => $duel ? null : (['imposter' => IMPOSTER_ROUNDS, 'auction' => AUCTION_ROUNDS, 'fina' => FINA_ROUNDS][$game] ?? BLUFF_ROUNDS), // a duel ends by hearts
        'lang' => $party['lang'],
    ];
    if ($phase === 'end') {
        $log = $party['log'] ?? [];
        $awards = ['imposter' => 'imposter_awards', 'auction' => 'auction_awards', 'fina' => 'fina_awards'][$game] ?? 'bluff_awards';
        $view['awards'] = $duel ? null : $awards($log, $room['names']);
    }
    if ($phase === 'lobby' || $phase === 'end') {
        return $view;
    }
    $question = $party['question'];
    $view['question'] = $question['text']; // imposter: the theme
    if ($phase !== 'result') {
        $waiting = $phase === 'guess' ? array_intersect([$question['faker']], $active) : $active;
        $allIn = $input && array_diff($waiting, array_keys($sent)) === [];
        $mine = $seat === null ? null : ($sent[$seat] ?? null);
        $view['deadline'] = $party['deadline'];
        $view['ready'] = $game === 'auction' ? auction_ready($party, $active, $now) : $now > $party['deadline'] + PARTY_GRACE_MS || $allIn;
        $view['mine'] = $mine !== null && $phase !== 'write' ? (int) $mine : $mine;
    }
    if ($phase === 'pick') {
        $view['options'] = array_map(fn (array $o): array => [
            'text' => $o['text'],
            'own' => $seat !== null && in_array($seat, $o['authors'], true),
        ], $party['options']);
    }
    if ($phase === 'talk') {
        $isFaker = $seat === $question['faker'];
        $view['secret'] = $seat === null ? null : ['faker' => $isFaker, 'word' => $isFaker ? null : $question['word']];
    }
    if ($phase === 'vote') {
        $view['candidates'] = party_candidates($party);
    }
    if ($phase === 'guess') {
        $view['faker'] = $question['faker'];
        $view['options'] = $seat === $question['faker'] ? array_map(fn (string $text): array => ['text' => $text], $question['choices']) : null;
    }
    if ($duel) {
        $view['other'] = $question['other']; // the same in the other language, or null; in the order of the options
    }
    if ($game === 'auction') { // no secrets here: all of it is said aloud
        $view += ['bidder' => $question['bidder'], 'bid' => $question['bid']];
        if ($phase !== 'bid') {
            $view['count'] = $question['count'];
        }
        if ($phase === 'deliver') {
            $view['judge'] = auction_judge($question['plays'], $question['bidder'], $active);
        }
    }
    if ($phase === 'result') {
        $fields = ['imposter' => ['word', 'faker', 'votes', 'caught', 'guess'], 'auction' => ['outcome'], 'fina' => ['votes', 'top']][$game] ?? null;
        $view += $fields ? array_intersect_key($question, array_flip($fields)) : ['options' => $party['options']];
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
// Imposter (US-73): moving between steps. The round's word, faker, votes and guess are in $party['question'],
// which bluff also empties when a game ends.
// ---------------------------------------------------------------------------

/** Who can be voted for, also in Meen Fina?: everyone who started the round. A released faker must stay in the list. */
function party_candidates(array $party): array
{
    return array_keys(array_filter($party['devices']));
}

/** The next round's talk step with the phones joined now, or the end when the rounds or words are over. */
function imposter_next_round(PDO $pdo, array $room, array $party): array
{
    $question = null;
    $used = $party['words'] ?? []; // not in a room made before US-73
    if ($party['round'] < IMPOSTER_ROUNDS) {
        $columns = $party['lang'] === 'ar' ? 'text_ar AS text, theme_ar AS theme' : 'text, theme';
        $rows = $pdo->query("SELECT id, $columns FROM party_prompts WHERE game = 'imposter' AND enabled = 1")->fetchAll();
        $question = imposter_draw($rows, $used);
    }
    $party['step']++;
    $party['options'] = [];
    if ($question === null) {
        $party['question'] = null;
        $party['phase'] = 'end';
        return $party;
    }
    $phones = party_phones($pdo, $room);
    if (count($phones) < PARTY_GAMES['imposter']) {
        party_refuse_few('imposter');
    }
    $party['phase'] = 'talk';
    $party['round']++;
    $party['words'] = array_merge($used, [$question['id']]);
    $party['question'] = $question + [
        'faker' => array_rand($phones), 'votes' => array_fill(0, $room['names'], null), 'caught' => false, 'guess' => null,
    ];
    $party['devices'] = array_map(fn (int $i): ?string => $phones[$i] ?? null, range(0, $room['names'] - 1));
    $party['deadline'] = now_ms() + IMPOSTER_TALK_MS;
    return $party;
}

/** Leave the current step. */
function imposter_advance(PDO $pdo, array $room, array $party): array
{
    if ($party['phase'] === 'result') {
        return imposter_next_round($pdo, $room, $party);
    }
    $entries = array_map('intval', party_entries($pdo, $room, $party['step']));
    $faker = $party['question']['faker'];
    $party['step']++;
    if ($party['phase'] === 'talk') {
        $party['phase'] = 'vote';
        $party['deadline'] = now_ms() + IMPOSTER_VOTE_MS;
        return $party;
    }
    if ($party['phase'] === 'vote') {
        $party['question']['votes'] = array_replace($party['question']['votes'], $entries);
        $party['question']['caught'] = imposter_caught($party['question']['votes'], $faker);
        if ($party['question']['caught'] && in_array($faker, party_active($party, party_phones($pdo, $room)), true)) {
            $party['phase'] = 'guess';
            $party['deadline'] = now_ms() + IMPOSTER_GUESS_MS;
            return $party;
        }
    } elseif (isset($entries[$faker])) {
        $party['question']['guess'] = $party['question']['choices'][$entries[$faker]];
    }
    return imposter_result($party);
}

/** Score the round: after the last chance, or after the vote when there is none. */
function imposter_result(array $party): array
{
    ['faker' => $faker, 'votes' => $votes, 'caught' => $caught, 'guess' => $guess, 'word' => $word] = $party['question'];
    $right = $guess === null ? null : $guess === $word;
    $party['gains'] = imposter_gains($votes, $faker, $caught, $right === true);
    $party['scores'] = array_map(fn (int $score, int $gain): int => $score + $gain, $party['scores'], $party['gains']);
    $party['log'][] = ['faker' => $faker, 'votes' => $votes, 'caught' => $caught, 'right' => $right, 'scores' => $party['scores']];
    $party['phase'] = 'result';
    return $party;
}

// ---------------------------------------------------------------------------
// Auction (US-74): the round's prompt, top bid and count are in $party['question']
// ---------------------------------------------------------------------------

/** A random prompt of the game not used in this room, { id, text }, or null. `words` holds ids of party_prompts, those of imposter too; not in a room made before US-73. */
function party_prompt(PDO $pdo, string $game, array $party): ?array
{
    $text = $party['lang'] === 'ar' ? 'text_ar' : 'text';
    $stmt = $pdo->prepare("SELECT id, $text AS text FROM party_prompts WHERE game = ? AND enabled = 1");
    $stmt->execute([$game]);
    $prompts = array_filter($stmt->fetchAll(), fn (array $row): bool => !in_array((int) $row['id'], $party['words'] ?? [], true));
    if (!$prompts) {
        return null;
    }
    $prompt = $prompts[array_rand($prompts)];
    return ['id' => (int) $prompt['id'], 'text' => $prompt['text']];
}

/**
 * The next round's bidding with the phones joined now, or the end when the rounds or prompts are over.
 * $plays: the controller plays on the host page. Asked again each round, so a room made before US-74 works too.
 */
function auction_next_round(PDO $pdo, array $room, array $party, bool $plays): array
{
    $prompt = $party['round'] < AUCTION_ROUNDS ? party_prompt($pdo, 'auction', $party) : null;
    $party['step']++;
    $party['options'] = [];
    if ($prompt === null) {
        $party['question'] = null;
        $party['phase'] = 'end';
        return $party;
    }
    $phones = party_phones($pdo, $room);
    $party['phase'] = 'bid';
    $party['round']++;
    $party['words'][] = $prompt['id'];
    $party['question'] = [
        'text' => $prompt['text'], 'plays' => $plays, 'bidder' => null, 'bid' => 0, 'count' => 0, 'outcome' => null,
        'bids' => array_fill(0, $room['names'], 0),
    ];
    $party['devices'] = array_map(fn (int $i): ?string => $phones[$i] ?? null, range(0, $room['names'] - 1));
    $party['deadline'] = now_ms() + AUCTION_BID_MS;
    return $party;
}

/** The step may be left: the bidding only by the clock, without the grace (D-90 ag); the delivery also when nobody can count. */
function auction_ready(array $party, array $active, int $now): bool
{
    if ($party['phase'] === 'bid') {
        return $now > $party['deadline'];
    }
    return $now > $party['deadline'] + PARTY_GRACE_MS || auction_judge($party['question']['plays'], $party['question']['bidder'], $active) === null;
}

/** Leave the current step, or change nothing when it is too early. */
function auction_advance(PDO $pdo, array $room, array $party, bool $plays): array
{
    if ($party['phase'] === 'result') {
        return auction_next_round($pdo, $room, $party, $plays);
    }
    $active = party_active($party, party_phones($pdo, $room));
    if (!auction_ready($party, $active, now_ms())) {
        return $party;
    }
    if ($party['phase'] === 'bid') {
        return auction_deliver($party, $active);
    }
    $judge = auction_judge($party['question']['plays'], $party['question']['bidder'], $active);
    return auction_result($party, $judge === null ? 'nojudge' : 'failed');
}

/** The bidding is over: the top bidder's turn, when there is one and someone can count. */
function auction_deliver(array $party, array $active): array
{
    if ($party['question']['bidder'] === null) {
        return auction_result($party, 'nobids');
    }
    if (auction_judge($party['question']['plays'], $party['question']['bidder'], $active) === null) {
        return auction_result($party, 'nojudge');
    }
    $party['step']++;
    $party['phase'] = 'deliver';
    $party['deadline'] = now_ms() + AUCTION_DELIVER_MS;
    return $party;
}

/** Score the round. */
function auction_result(array $party, string $outcome): array
{
    $party['question']['outcome'] = $outcome;
    ['bidder' => $bidder, 'bid' => $bid, 'count' => $count, 'bids' => $bids] = $party['question'];
    $party['gains'] = auction_gains($bidder, $bid, $outcome, count($party['scores']));
    $party['scores'] = array_map(fn (int $score, int $gain): int => $score + $gain, $party['scores'], $party['gains']);
    $party['log'][] = ['bidder' => $bidder, 'bid' => $bid, 'count' => $count, 'outcome' => $outcome, 'bids' => $bids, 'scores' => $party['scores']];
    $party['step']++;
    $party['phase'] = 'result';
    return $party;
}

/** A bid or a count, checked under the lock. $you: null for the controller's page when they don't play. */
function auction_submit(PDO $pdo, array $room, array $party, ?int $you, array $body): array
{
    $now = now_ms();
    $grace = ['bid' => 0, 'deliver' => PARTY_GRACE_MS][$party['phase']] ?? null;
    if (($body['step'] ?? null) !== $party['step'] || $grace === null || $now > $party['deadline'] + $grace) {
        party_refuse('late', 'Too late: this step is over.');
    }
    $active = party_active($party, party_phones($pdo, $room));
    return $party['phase'] === 'bid' ? auction_bid($body, $party, $you, $active, $now) : auction_count($body, $party, $you, $active);
}

function auction_bid(array $body, array $party, ?int $you, array $active, int $now): array
{
    if (!in_array($you, $active, true)) {
        party_refuse('wait', 'You play from the next round.');
    }
    $bid = $body['bid'] ?? null;
    if (!is_int($bid) || $bid < 1 || $bid > AUCTION_BID_MAX) {
        bad_request('bid must be a whole number from 1 to ' . AUCTION_BID_MAX);
    }
    if ($you === $party['question']['bidder']) {
        party_refuse('leading', 'You already have the top bid.');
    }
    if ($bid <= $party['question']['bid']) {
        party_refuse('outbid', 'Someone was faster. Bid higher.');
    }
    $party['question']['bidder'] = $you;
    $party['question']['bid'] = $bid;
    $party['question']['bids'][$you]++;
    $party['deadline'] = max($party['deadline'], $now + AUCTION_LATE_BID_MS);
    return $bid === AUCTION_BID_MAX ? auction_deliver($party, $active) : $party;
}

/** The new count, or the judge's "Gave up". */
function auction_count(array $body, array $party, ?int $you, array $active): array
{
    if (($you ?? AUCTION_HOST) !== auction_judge($party['question']['plays'], $party['question']['bidder'], $active)) {
        party_refuse('judge', 'Someone else is counting.');
    }
    if (($body['gave_up'] ?? null) === true) {
        return auction_result($party, 'failed');
    }
    $count = $body['count'] ?? null;
    if (!is_int($count) || $count < 0 || $count > $party['question']['bid']) {
        bad_request('count must be a whole number from 0 to the bid');
    }
    $party['question']['count'] = $count;
    return $count === $party['question']['bid'] ? auction_result($party, 'delivered') : $party;
}

// ---------------------------------------------------------------------------
// Meen Fina? (US-75): the round's prompt, votes and top choices are in $party['question']
// ---------------------------------------------------------------------------

/** The next round's vote with the phones joined now, or the end when the rounds or prompts are over. */
function fina_next_round(PDO $pdo, array $room, array $party): array
{
    $prompt = $party['round'] < FINA_ROUNDS ? party_prompt($pdo, 'fina', $party) : null;
    $party['step']++;
    $party['options'] = [];
    if ($prompt === null) {
        $party['question'] = null;
        $party['phase'] = 'end';
        return $party;
    }
    $phones = party_phones($pdo, $room);
    if (count($phones) < PARTY_GAMES['fina']) {
        party_refuse_few('fina');
    }
    $party['phase'] = 'vote';
    $party['round']++;
    $party['words'][] = $prompt['id'];
    $party['question'] = ['text' => $prompt['text'], 'votes' => array_fill(0, $room['names'], null), 'top' => []];
    $party['devices'] = array_map(fn (int $i): ?string => $phones[$i] ?? null, range(0, $room['names'] - 1));
    $party['deadline'] = now_ms() + FINA_VOTE_MS;
    return $party;
}

/** Leave the current step: score the vote, or go on after the result. */
function fina_advance(PDO $pdo, array $room, array $party): array
{
    if ($party['phase'] === 'result') {
        return fina_next_round($pdo, $room, $party);
    }
    $votes = array_replace($party['question']['votes'], array_map('intval', party_entries($pdo, $room, $party['step'])));
    $top = fina_top($votes);
    $party['question'] = ['votes' => $votes, 'top' => $top] + $party['question'];
    $party['gains'] = array_map(fn (?int $vote): int => in_array($vote, $top, true) ? FINA_POINTS : 0, $votes);
    $party['scores'] = array_map(fn (int $score, int $gain): int => $score + $gain, $party['scores'], $party['gains']);
    $party['log'][] = ['votes' => $votes, 'top' => $top, 'scores' => $party['scores']];
    $party['step']++;
    $party['phase'] = 'result';
    return $party;
}

// ---------------------------------------------------------------------------
// Duel (US-77): Sudden Death for two. The choices are bluff's options without authors, so the pick is bluff's too.
// ---------------------------------------------------------------------------

/** A random question with its 3 choices, not used in this room, or null. shortcut: no picture questions, until the party pages can show one. */
function duel_question(PDO $pdo, string $lang, array $used): ?array
{
    $arabic = $lang === 'ar';
    [$shown, $hidden] = $arabic ? ['text_ar', 'text'] : ['text', 'text_ar'];
    $rows = $pdo->query(
        'SELECT ' . CELL_COLUMNS . " FROM questions
          WHERE image = '' AND points IN (SELECT points FROM point_values WHERE enabled = 1) ORDER BY RAND()"
    );
    foreach ($rows as $r) {
        if (in_array((int) $r['id'], $used, true) || ($arabic && !has_arabic($r))) {
            continue;
        }
        $drawn = streak_choices($r, []); // only its own wrong options
        if ($drawn !== null) {
            return [
                'id' => (int) $r['id'],
                'text' => $arabic ? $r['question_ar'] : $r['question'],
                'options' => array_map(fn (array $choice, int $i): array => [
                    'text' => $choice[$shown], 'real' => $i === $drawn['correct'], 'authors' => [], 'pickers' => [],
                ], $drawn['choices'], array_keys($drawn['choices'])),
                'other' => has_arabic($r) ? [ // for a player who reads the other language
                    'lang' => $arabic ? 'en' : 'ar',
                    'question' => $arabic ? $r['question'] : $r['question_ar'],
                    'options' => array_column($drawn['choices'], $hidden),
                ] : null,
            ];
        }
    }
    return null;
}

/** The next question, or the end when a player has no hearts left or the questions are over. */
function duel_next_round(PDO $pdo, array $room, array $party): array
{
    $over = in_array(0, duel_standing($party['log'], $room['names'])['hearts'], true);
    $question = $over ? null : duel_question($pdo, $party['lang'], $party['used']);
    $party['step']++;
    $party['options'] = [];
    $party['question'] = null;
    if ($question === null) {
        $party['phase'] = 'end';
        return $party;
    }
    $phones = party_phones($pdo, $room);
    if (count($phones) < PARTY_GAMES['duel']) {
        party_refuse_few('duel'); // a released phone can come back before the next question
    }
    $party['phase'] = 'pick';
    $party['round']++;
    $party['used'][] = $question['id'];
    $party['options'] = $question['options'];
    $party['question'] = ['text' => $question['text'], 'other' => $question['other']];
    $party['devices'] = array_map(fn (int $i): ?string => $phones[$i] ?? null, range(0, $room['names'] - 1));
    $party['deadline'] = now_ms() + DUEL_PICK_MS;
    return $party;
}

/** Leave the current step. The question only when both have answered or the time is up: no pick is a miss. */
function duel_advance(PDO $pdo, array $room, array $party): array
{
    if ($party['phase'] === 'result') {
        return duel_next_round($pdo, $room, $party);
    }
    $entries = array_map('intval', party_entries($pdo, $room, $party['step']));
    $waiting = array_diff(party_active($party, party_phones($pdo, $room)), array_keys($entries));
    if ($waiting && now_ms() <= $party['deadline'] + PARTY_GRACE_MS) {
        return $party;
    }
    $party['options'] = bluff_picked($party['options'], $entries);
    $right = array_map(fn (int $i): bool => isset($entries[$i]) && $party['options'][$entries[$i]]['real'], range(0, $room['names'] - 1));
    $party['gains'] = array_map('intval', $right);
    $party['log'][] = ['right' => $right];
    $party['step']++;
    $party['phase'] = 'result';
    return $party;
}

// ---------------------------------------------------------------------------
// Calls
// ---------------------------------------------------------------------------

function party_refuse_few(string $game): void
{
    $min = PARTY_GAMES[$game];
    party_refuse($min > PARTY_MIN ? 'few' . $min : 'few', "At least $min players must join first.");
}

function party_create(PDO $pdo, array $body): void
{
    $session = require_session($body['session'] ?? null);
    $list = state_list($body['contestants'] ?? null, 'contestants', PARTY_MIN, PARTY_MAX);
    $avatars = [];
    foreach ($list as $i => $c) {
        $c = state_object($c, "contestants[$i]");
        $avatars[] = state_text($c['avatar'] ?? null, "contestants[$i].avatar", PARTY_AVATAR_MAX, true) ?? '';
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
        'avatars' => $avatars,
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
    if (!is_string($game) || !isset(PARTY_GAMES[$game])) {
        bad_request('game must be one of: ' . implode(', ', array_keys(PARTY_GAMES)));
    }
    if (!in_array($lang, ['en', 'ar'], true)) {
        bad_request('lang must be en or ar');
    }
    $party = party_lock($pdo, $room, $body['session']);
    if ($party['phase'] !== 'lobby' && $party['phase'] !== 'end') {
        party_refuse('running', 'A game is already running.');
    }
    if ($game === 'duel' && $room['names'] !== 2) {
        party_refuse('pair', 'This game needs a room with exactly 2 names.');
    }
    if (count(party_phones($pdo, $room)) < PARTY_GAMES[$game]) {
        party_refuse_few($game);
    }
    $party = ['game' => $game, 'lang' => $lang, 'round' => 0, 'log' => []] + $party;
    $seat = party_seat($pdo, $room, $body['device_token'] ?? null);
    $party = match ($game) {
        'bluff' => bluff_next_round($pdo, $room, $party),
        'imposter' => imposter_next_round($pdo, $room, $party),
        'auction' => auction_next_round($pdo, $room, $party, $seat !== null),
        'fina' => fina_next_round($pdo, $room, $party),
        'duel' => duel_next_round($pdo, $room, $party),
    };
    if ($party['phase'] === 'end') {
        party_refuse(['bluff' => 'questions', 'imposter' => 'words', 'auction' => 'prompts', 'fina' => 'prompts', 'duel' => 'questions'][$game], 'There is nothing left to play in this game.');
    }
    party_save($pdo, $room, $party);
    $view = party_view($pdo, $room, $party, $seat);
    try { // the game is already running: a log that can't be written must not fail the start
        $names = array_column(array_filter($view['players'], fn (array $p): bool => $p['playing']), 'name');
        write_game_log('party', array_map('log_text', $names), [PARTY_TITLES[$game]]);
    } catch (Throwable $e) {
        error_log('BrainRush API: the party game log line was not written: ' . $e->getMessage());
    }
    json_response($view);
}

function party_advance(PDO $pdo, array $body): void
{
    $room = require_question_host($pdo, $body);
    $step = parse_int($body['step'] ?? null);
    if ($step === null) {
        bad_request('step must be the step to leave');
    }
    $party = party_lock($pdo, $room, $body['session']);
    $seat = party_seat($pdo, $room, $body['device_token'] ?? null);
    if ($step === $party['step'] && $party['phase'] !== 'lobby' && $party['phase'] !== 'end') {
        $party = match ($party['game']) {
            'bluff' => bluff_advance($pdo, $room, $party),
            'imposter' => imposter_advance($pdo, $room, $party),
            'auction' => auction_advance($pdo, $room, $party, $seat !== null),
            'fina' => fina_advance($pdo, $room, $party),
            'duel' => duel_advance($pdo, $room, $party),
        };
        party_save($pdo, $room, $party);
    } else {
        $pdo->commit();
    }
    json_response(party_view($pdo, $room, $party, $seat));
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
    $now = now_ms(); // before the read: a poll that a bid or a count overtakes must not look newer than it
    $stmt = $pdo->prepare('SELECT party FROM game_rooms WHERE id = ?');
    $stmt->execute([$room['id']]);
    $party = json_decode((string) $stmt->fetchColumn(), true);
    if (!is_array($party)) { // closed since find_room()
        not_found('This game has ended or the code is wrong.');
    }
    json_response(party_view($pdo, $room, $party, $you, $now));
}

/**
 * A fake at the writing step, a number (option, contestant or word) at the others: once per player and step.
 * US-74: bids and counts, as often as the game allows.
 */
function party_submit(PDO $pdo, array $body): void
{
    $hosted = !isset($body['device_token']) && isset($body['host_token']); // US-74: a controller who only runs the page counts
    if ($hosted) {
        $room = require_question_host($pdo, $body);
        $party = party_lock($pdo, $room, $body['session']);
        $you = null; // not a player: every entry but a count is refused
    } else {
        $room = find_room($pdo, require_room_code($body['code'] ?? null));
        require_player($pdo, $room, $body['device_token'] ?? null); // 401 / 403 before the lock
        $party = party_lock($pdo, $room, null);
        $you = require_player($pdo, $room, $body['device_token']); // a release may have come in between
    }
    if ($party['game'] === 'auction') {
        $party = auction_submit($pdo, $room, $party, $you, $body);
        party_save($pdo, $room, $party);
        json_response(party_view($pdo, $room, $party, $you), 201);
    }
    $now = now_ms();
    if (($body['step'] ?? null) !== $party['step'] || !in_array($party['phase'], PARTY_ENTRY, true) ||
        $now > $party['deadline'] + PARTY_GRACE_MS) {
        party_refuse('late', 'Too late: this step is over.');
    }
    if (!in_array($you, party_active($party, party_phones($pdo, $room)), true)) {
        party_refuse('wait', 'You play from the next round.');
    }
    if (isset(party_entries($pdo, $room, $party['step'])[$you])) { // before the truth check: no more guessing once locked
        party_refuse('sent', 'You have already sent yours.');
    }
    $check = ['write' => 'bluff_fake', 'pick' => 'bluff_pick', 'vote' => 'party_vote', 'guess' => 'imposter_guess'][$party['phase']];
    $text = $check($body, $party, $you);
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

/** US-75: in Meen Fina? a player may vote for themselves. */
function party_vote(array $body, array $party, int $you): string
{
    $vote = $body['option'] ?? null;
    if (!is_int($vote) || !in_array($vote, party_candidates($party), true)) {
        bad_request('option must be a player of this round');
    }
    if ($vote === $you && $party['game'] === 'imposter') {
        party_refuse('own', 'You can\'t vote for yourself.');
    }
    return (string) $vote;
}

function imposter_guess(array $body, array $party, int $you): string
{
    if ($you !== $party['question']['faker']) {
        party_refuse('faker', 'Only the faker can guess the word.');
    }
    $option = $body['option'] ?? null;
    if (!is_int($option) || !isset($party['question']['choices'][$option])) {
        bad_request('option must be one of the words shown');
    }
    return (string) $option;
}
