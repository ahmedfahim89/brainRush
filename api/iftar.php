<?php
// RAMADAN (US-67, D-85, D-88): GET /api/iftar.php?tz=<IANA timezone> -> { date: "YYYY-MM-DD", maghrib: "HH:MM", timezone } (public).
// Today's Maghrib (iftar) time for the countdown in js/ramadan.js. D-88: the player's browser timezone picks
// a city from IFTAR_CITIES; an unknown or missing tz uses the city and country set in Admin.
// The server calls Aladhan (timingsByCity, method 5 = Egyptian General Authority of Survey); players'
// browsers never contact it, and only the city and country names are sent (tz is only a lookup key).
// The answer is cached once a day per city in a settings row ("date|maghrib|timezone|city|country"):
// ramadan_iftar_cache for the Admin city (api/settings.php deletes it when the city or country changes)
// and ramadan_iftar_cache:<tz> for a listed timezone.
// 404 {"error":"Not set"} when the theme is off, or the tz is not listed and no Admin city is set; 503 {"error":"Unavailable"} when the
// service fails or answers something unexpected. Other methods -> 405.
// Every call to Aladhan (ok or failed) is logged as one row in iftar_api_log (sql/migrate-add-iftar-api-log.sql);
// nothing goes to PHP's error_log, and no upstream text reaches the player.
// Remove after Eid with the rest of the Ramadan theme (FU-144).
require_once __DIR__ . '/db.php';

const IFTAR_FALLBACK_TZ = 'Africa/Cairo'; // the date asked for before the Admin city's timezone is known

// D-88: browser timezone -> [city, country] sent to Aladhan. Each was checked on 2026-12-18: Aladhan answers
// with this same timezone. shortcut: one city per timezone (Jeddah gets Riyadh's time, about 25 min off); add
// entries if players ask. "State of Palestine": with "Palestine" Aladhan guessed places in other countries.
const IFTAR_CITIES = [
    'Asia/Dubai'        => ['Dubai', 'United Arab Emirates'],
    'Africa/Cairo'      => ['Cairo', 'Egypt'],
    'Asia/Riyadh'       => ['Riyadh', 'Saudi Arabia'],
    'Asia/Kuwait'       => ['Kuwait City', 'Kuwait'],
    'Asia/Qatar'        => ['Doha', 'Qatar'],
    'Asia/Bahrain'      => ['Manama', 'Bahrain'],
    'Asia/Muscat'       => ['Muscat', 'Oman'],
    'Asia/Amman'        => ['Amman', 'Jordan'],
    'Asia/Beirut'       => ['Beirut', 'Lebanon'],
    'Asia/Damascus'     => ['Damascus', 'Syria'],
    'Asia/Baghdad'      => ['Baghdad', 'Iraq'],
    'Asia/Aden'         => ['Sanaa', 'Yemen'],
    'Asia/Gaza'         => ['Gaza', 'State of Palestine'],
    'Asia/Hebron'       => ['Hebron', 'State of Palestine'],
    'Africa/Khartoum'   => ['Khartoum', 'Sudan'],
    'Africa/Tripoli'    => ['Tripoli', 'Libya'],
    'Africa/Tunis'      => ['Tunis', 'Tunisia'],
    'Africa/Algiers'    => ['Algiers', 'Algeria'],
    'Africa/Casablanca' => ['Casablanca', 'Morocco'],
    'Europe/Istanbul'   => ['Istanbul', 'Turkey'],
    'Europe/London'     => ['London', 'United Kingdom'],
];

/** Settings rows this endpoint needs; a missing row is "". */
function iftar_settings(PDO $pdo): array
{
    $stmt = $pdo->prepare('SELECT name, value FROM settings WHERE name IN (?, ?, ?)');
    $stmt->execute(['ramadan_theme', 'ramadan_city', 'ramadan_country']);
    $rows = $stmt->fetchAll(PDO::FETCH_KEY_PAIR);
    return [
        'theme'   => (string) ($rows['ramadan_theme'] ?? ''),
        'city'    => trim((string) ($rows['ramadan_city'] ?? '')),
        'country' => trim((string) ($rows['ramadan_country'] ?? '')),
    ];
}

/** The cached answer row for $key; "" when missing. */
function iftar_cache(PDO $pdo, string $key): string
{
    $stmt = $pdo->prepare('SELECT value FROM settings WHERE name = ?');
    $stmt->execute([$key]);
    return (string) $stmt->fetchColumn();
}

/** One row per call to Aladhan. A failed insert (e.g. the table is missing) never breaks the countdown. */
function log_call(array $row): void
{
    try {
        db()->prepare(
            'INSERT INTO iftar_api_log (city, country, request_date, outcome, http_status, maghrib, timezone, error, duration_ms)
             VALUES (:city, :country, :request_date, :outcome, :http_status, :maghrib, :timezone, :error, :duration_ms)'
        )->execute($row + ['http_status' => 0, 'maghrib' => null, 'timezone' => null, 'error' => '', 'duration_ms' => 0]);
    } catch (Throwable $e) {
        // shortcut: the log is best effort, so a lost row is silent; check the table exists after deploy
    }
}

/** Log the failed call and send 503 with no details. */
function unavailable(array $log): void
{
    log_call($log);
    json_response(['error' => 'Unavailable'], 503);
}

/** "YYYY-MM-DD" today in $timezone. */
function today_in(string $timezone): string
{
    return (new DateTimeImmutable('now', new DateTimeZone($timezone)))->format('Y-m-d');
}

/** Ask Aladhan for $date ("YYYY-MM-DD"); returns [date, maghrib, timezone] or sends 503. */
function fetch_iftar(string $city, string $country, string $date): array
{
    $log = ['city' => $city, 'country' => $country, 'request_date' => $date];
    if (!function_exists('curl_init')) {
        unavailable($log + ['outcome' => 'no_curl', 'error' => 'cURL is not enabled in PHP']);
    }
    [$y, $m, $d] = explode('-', $date);
    $url = 'https://api.aladhan.com/v1/timingsByCity/' . "$d-$m-$y"
        . '?city=' . rawurlencode($city) . '&country=' . rawurlencode($country) . '&method=5';
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 5,
        CURLOPT_CONNECTTIMEOUT => 3,
        CURLOPT_SSL_VERIFYPEER => true,
        CURLOPT_SSL_VERIFYHOST => 2,
        CURLOPT_FOLLOWLOCATION => false, // the dated path answers directly; never follow to another host
        CURLOPT_HTTPHEADER => ['Accept: application/json'],
    ]);
    $started = microtime(true);
    $body = curl_exec($ch);
    $log['duration_ms'] = (int) round((microtime(true) - $started) * 1000);
    $log['http_status'] = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $error = curl_error($ch);
    curl_close($ch);
    if (!is_string($body) || $log['http_status'] !== 200) {
        unavailable($log + ['outcome' => 'http_error', 'error' => substr($error, 0, 255)]);
    }

    $json = json_decode($body, true);
    $data = is_array($json) && ($json['code'] ?? null) === 200 && is_array($json['data'] ?? null) ? $json['data'] : [];
    $maghrib = $data['timings']['Maghrib'] ?? null;
    $timezone = $data['meta']['timezone'] ?? null;
    $gregorian = $data['date']['gregorian']['date'] ?? null;
    if (!is_string($maghrib) || !preg_match('/^(\d{2}:\d{2})/', $maghrib, $time)
        || !is_string($timezone) || !in_array($timezone, DateTimeZone::listIdentifiers(), true)
        || !is_string($gregorian) || !preg_match('/^(\d{2})-(\d{2})-(\d{4})$/', $gregorian, $g)) {
        unavailable($log + ['outcome' => 'bad_answer']);
    }
    log_call($log + ['outcome' => 'ok', 'maghrib' => $time[1], 'timezone' => $timezone]);
    return ["$g[3]-$g[2]-$g[1]", $time[1], $timezone]; // $time[1] drops a " (EET)" suffix
}

switch ($_SERVER['REQUEST_METHOD']) {
    case 'GET':
        $pdo = db();
        $s = iftar_settings($pdo);
        $tz = is_string($_GET['tz'] ?? null) ? $_GET['tz'] : ''; // only a key into IFTAR_CITIES, never sent on
        if ($s['theme'] !== '1' || (!isset(IFTAR_CITIES[$tz]) && $s['city'] === '')) {
            not_found('Not set');
        }
        if (isset(IFTAR_CITIES[$tz])) {
            [$city, $country] = IFTAR_CITIES[$tz];
            $cacheKey = 'ramadan_iftar_cache:' . $tz; // at most 37 characters (settings.name is VARCHAR(50))
        } else {
            [$city, $country] = [$s['city'], $s['country']];
            $cacheKey = 'ramadan_iftar_cache';
        }

        // Cache hit: same city and country, and its date is still today in its timezone
        $cached = explode('|', iftar_cache($pdo, $cacheKey));
        $cachedTz = count($cached) === 5 && in_array($cached[2], DateTimeZone::listIdentifiers(), true) ? $cached[2] : '';
        if ($cachedTz !== '' && $cached[3] === $city && $cached[4] === $country
            && $cached[0] === today_in($cachedTz)) {
            json_response(['date' => $cached[0], 'maghrib' => $cached[1], 'timezone' => $cachedTz]);
        }

        // A listed tz is the city's own timezone, so its date is right even on the first call after midnight
        $askTz = isset(IFTAR_CITIES[$tz]) ? $tz : ($cachedTz ?: IFTAR_FALLBACK_TZ);
        [$date, $maghrib, $timezone] = fetch_iftar($city, $country, today_in($askTz));
        // shortcut: no lock, so a burst of first visitors after midnight may each call Aladhan once; add GET_LOCK if the logs show repeats
        $stmt = $pdo->prepare(
            'INSERT INTO settings (name, value) VALUES (:name, :value)
             ON DUPLICATE KEY UPDATE value = VALUES(value)'
        );
        $stmt->execute([
            ':name' => $cacheKey,
            ':value' => implode('|', [$date, $maghrib, $timezone, $city, $country]),
        ]);
        json_response(['date' => $date, 'maghrib' => $maghrib, 'timezone' => $timezone]);
        break;

    default:
        method_not_allowed(['GET']);
}
