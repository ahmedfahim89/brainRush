<?php
// Mokh Rush API helpers: PDO connection, JSON in/out, validation helpers,
// admin protection for writes (require_admin), and a generic error handler
// that never leaks DSN, credentials or traces. Include-only (blocked by .htaccess).

ini_set('display_errors', '0');
error_reporting(E_ALL);

// Turn PHP warnings/notices into exceptions so they hit the generic handler.
set_error_handler(function (int $severity, string $message, string $file, int $line): bool {
    if (!(error_reporting() & $severity)) {
        return false;
    }
    throw new ErrorException($message, 0, $severity, $file, $line);
});

// Any uncaught error: log a short line server-side, return a generic 500.
set_exception_handler(function (Throwable $e): void {
    // Message + location only (no trace: traces may contain constructor args).
    error_log(sprintf('BrainRush API error: %s in %s:%d', $e->getMessage(), $e->getFile(), $e->getLine()));
    json_response(['error' => 'Internal server error'], 500);
});

/** Send $data as JSON with the given HTTP status and stop. */
function json_response($data, int $code = 200): void
{
    if (!headers_sent()) {
        http_response_code($code);
        header('Content-Type: application/json; charset=utf-8');
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: no-store');
    }
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

const GAME_LOG_DIR = __DIR__ . '/../logs';

/** One log field: control characters (newlines, tabs) become spaces, so a name cannot forge a line. */
function log_text(string $text): string
{
    return trim((string) preg_replace('/[\x00-\x1F\x7F]+/u', ' ', $text));
}

/** One line per started game in logs/game-YYYY-MM-DD.log (format: game-log.php). Fields must be log_text()ed. */
function write_game_log(string $mode, array $players, array $categories): void
{
    if (!is_dir(GAME_LOG_DIR)) {
        mkdir(GAME_LOG_DIR, 0755, true);
    }
    $now = time(); // one clock reading, so a game started at midnight lands in the file its line names
    $line = sprintf("%s | %s: %s | categories: %s\n", date('Y-m-d H:i', $now), $mode, implode(', ', $players), implode(', ', $categories));
    // FILE_APPEND adds to today's file, or creates it with this first line if it does not exist yet.
    file_put_contents(GAME_LOG_DIR . '/game-' . date('Y-m-d', $now) . '.log', $line, FILE_APPEND | LOCK_EX);
}

/** Shortcut for 400 responses. */
function bad_request(string $message): void
{
    json_response(['error' => $message], 400);
}

/** Shortcut for 404 responses. */
function not_found(string $message): void
{
    json_response(['error' => $message], 404);
}

/** Shortcut for 409 responses. */
function conflict(string $message): void
{
    json_response(['error' => $message], 409);
}

/** 405 with an Allow header listing the supported methods. */
function method_not_allowed(array $allowed): void
{
    if (!headers_sent()) {
        header('Allow: ' . implode(', ', $allowed));
    }
    json_response(['error' => 'Method not allowed'], 405);
}

/**
 * Decode the request body as a JSON object.
 * 415 unless Content-Type is application/json (forces a CORS preflight, so
 * cross-site form posts are rejected); 400 if the body is not a JSON object.
 */
function read_json_body(): array
{
    $contentType = (string) ($_SERVER['CONTENT_TYPE'] ?? $_SERVER['HTTP_CONTENT_TYPE'] ?? '');
    $mediaType = strtolower(trim(explode(';', $contentType, 2)[0]));
    if ($mediaType !== 'application/json') {
        json_response(['error' => 'Content-Type must be application/json'], 415);
    }

    $raw = file_get_contents('php://input');
    $data = json_decode($raw === false ? '' : $raw, false);
    if (!($data instanceof stdClass)) {
        bad_request('Request body must be a JSON object');
    }
    // Re-decode as an associative array now that we know it is an object.
    return json_decode($raw, true);
}

/** Settings from api/config.php (loaded once), or null if missing/invalid. */
function app_config(): ?array
{
    static $config = false;
    if ($config === false) {
        $configFile = __DIR__ . '/config.php';
        $loaded = is_file($configFile) ? require $configFile : null;
        $config = is_array($loaded) ? $loaded : null;
    }
    return $config;
}

/** Shared PDO connection (utf8mb4, exceptions, real prepared statements). */
function db(): PDO
{
    static $pdo = null;
    if ($pdo !== null) {
        return $pdo;
    }

    $config = app_config();
    if ($config === null) {
        error_log('BrainRush API: api/config.php is missing or invalid (copy api/config.example.php).');
        json_response(['error' => 'Server is not configured'], 500);
    }

    $dsn = sprintf(
        'mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
        $config['host'] ?? '127.0.0.1',
        (int) ($config['port'] ?? 3306),
        $config['dbname'] ?? 'brainrush'
    );
    $pdo = new PDO($dsn, $config['user'] ?? '', $config['password'] ?? '', [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ]);
    return $pdo;
}

/**
 * Parse a whole number from a JSON int or a digit string ("300", "-5").
 * Returns null for floats, booleans, arrays, empty or non-numeric strings.
 */
function parse_int($value): ?int
{
    if (is_int($value)) {
        return $value;
    }
    if (is_string($value) && preg_match('/^\s*-?\d{1,10}\s*$/', $value)) {
        return (int) trim($value);
    }
    return null;
}

/** Read a positive integer id from the query string; 400 if absent/invalid. */
function require_query_id(string $name = 'id'): int
{
    $id = parse_int($_GET[$name] ?? null);
    if ($id === null || $id < 1) {
        bad_request("Query parameter '$name' must be a positive integer");
    }
    return $id;
}

/** Character length of a UTF-8 string (works without mbstring). */
function text_length(string $text): int
{
    return function_exists('mb_strlen') ? mb_strlen($text, 'UTF-8') : (int) preg_match_all('/./su', $text);
}

/** Validate a required text field: trimmed, non-empty, at most $maxChars. */
function require_text($value, string $label, int $maxChars): string
{
    if ($value !== null && !is_string($value)) {
        bad_request("$label must be text");
    }
    $text = trim((string) $value);
    if ($text === '') {
        bad_request("$label is required");
    }
    if (text_length($text) > $maxChars) {
        bad_request("$label must be at most $maxChars characters");
    }
    return $text;
}

/**
 * Playable categories (D-31 amended): the HAVING clause of a query over
 * "categories c LEFT JOIN questions q ON q.category_id = c.id LEFT JOIN point_values pv
 * ON pv.points = q.points GROUP BY c.id, ...". The FK guarantees every question uses an
 * existing point value, so "distinct enabled values used == number of enabled point values"
 * means every board cell has a question to draw from. Disabled values are not on the board,
 * so they are not required. "> 0" excludes the no-enabled-values case.
 * Used by categories.php?playable=1 and the Swap draw in questions.php?random=1.
 */
const PLAYABLE_HAVING =
    'HAVING COUNT(DISTINCT CASE WHEN pv.enabled = 1 THEN q.points END) > 0
        AND COUNT(DISTINCT CASE WHEN pv.enabled = 1 THEN q.points END) =
            (SELECT COUNT(*) FROM point_values WHERE enabled = 1)';

// Kilo Meshakkal (US-53 / D-53, FU-38): the built-in mixed column. It has no row in `categories`,
// so it has a reserved id (real ids are positive, Surprise is 0 in the game) and a fixed name.
// Board and played requests (questions.php), the game log (game-log.php) and the reserved category
// name (categories.php) all use this pair. The game keeps its own copy: MIX / MIX_NAME in js/game.js.
const MIX_ID = -1;
const MIX_NAME = 'Kilo Meshakkal';

// ---------------------------------------------------------------------------
// Game day (D-46)
// ---------------------------------------------------------------------------

// The Daily Challenge day (its date, its number and the countdown to the next one) and the weekly
// Streak leaderboard (Monday to Sunday) follow this time zone, whatever the server's or the
// player's time zone is (D-46). This is the only place it is set.
const GAME_TIME_ZONE = 'UTC';

/** The current time in GAME_TIME_ZONE. */
function game_now(): DateTimeImmutable
{
    return new DateTimeImmutable('now', new DateTimeZone(GAME_TIME_ZONE));
}

/** "YYYY-MM-DD" of a Unix time in GAME_TIME_ZONE (e.g. the date shown for a leaderboard run). */
function game_date(int $timestamp): string
{
    return (new DateTimeImmutable('@' . $timestamp))->setTimezone(new DateTimeZone(GAME_TIME_ZONE))->format('Y-m-d');
}

/** [start, end) of the game day that holds $now: midnight to the next midnight in GAME_TIME_ZONE. */
function game_day_bounds(DateTimeImmutable $now): array
{
    $start = $now->setTimezone(new DateTimeZone(GAME_TIME_ZONE))->setTime(0, 0);
    return [$start, $start->modify('+1 day')];
}

/** [start, end) of the game week that holds $now: Monday 00:00 to the next Monday 00:00 in GAME_TIME_ZONE. */
function game_week_bounds(DateTimeImmutable $now): array
{
    [$today] = game_day_bounds($now);
    $start = $today->modify('-' . ((int) $today->format('N') - 1) . ' days'); // N: 1 = Monday ... 7 = Sunday
    return [$start, $start->modify('+7 days')];
}

/** MySQL error 1062: duplicate entry for a unique key. */
function is_duplicate_key(PDOException $e): bool
{
    return $e->getCode() === '23000' && (int) ($e->errorInfo[1] ?? 0) === 1062;
}

/** MySQL error 1146: the table does not exist (a migration has not run on this database). */
function is_missing_table(PDOException $e): bool
{
    return $e->getCode() === '42S02' && (int) ($e->errorInfo[1] ?? 0) === 1146;
}

/** MySQL errors 1451/1452: foreign key constraint failed. */
function is_foreign_key_error(PDOException $e): bool
{
    return $e->getCode() === '23000' && in_array((int) ($e->errorInfo[1] ?? 0), [1451, 1452], true);
}

// ---------------------------------------------------------------------------
// Admin protection for write requests (US-29 / D-20)
// ---------------------------------------------------------------------------

const ADMIN_REALM = 'Mokh Rush admin';

/**
 * Stop with 401/403 unless the caller may change content:
 * - admin credentials configured -> HTTP Basic Auth must match them;
 * - none configured -> only requests from this machine (loopback) are allowed.
 * Call it before reading the body or touching the database.
 */
function require_admin(): void
{
    $denial = admin_denial();
    if ($denial === null) {
        return;
    }
    [$code, $message] = $denial;
    if ($code === 401 && !headers_sent()) {
        header('WWW-Authenticate: Basic realm="' . ADMIN_REALM . '", charset="UTF-8"');
    }
    json_response(['error' => $message], $code);
}

/** null if admin access is allowed, otherwise [http_status, human message]. */
function admin_denial(): ?array
{
    $config = app_config() ?? [];
    $user = (string) ($config['admin_user'] ?? '');
    $hash = (string) ($config['admin_password_hash'] ?? '');

    if ($user === '' && $hash === '') {
        return is_local_request()
            ? null
            : [403, 'Admin changes are disabled: configure admin credentials in api/config.php (see docs/deploy-hostinger.md).'];
    }
    // Half-configured or a plain-text "hash": fail closed with a clear hint (no values logged).
    if ($user === '' || empty(password_get_info($hash)['algo'])) {
        error_log('BrainRush API: admin_user / admin_password_hash in api/config.php are incomplete or the hash is not password_hash() output.');
        return [500, 'Admin login is not set up correctly on the server: check admin_user and admin_password_hash in api/config.php.'];
    }

    [$givenUser, $givenPassword] = request_basic_credentials();
    if ($givenUser === null) {
        return [401, 'Login required to change content.'];
    }
    // Both checks always run, so timing does not reveal whether the user name matched.
    $userOk = hash_equals($user, $givenUser);
    $passwordOk = password_verify($givenPassword, $hash);
    return ($userOk && $passwordOk) ? null : [401, 'Login failed: wrong user name or password.'];
}

/**
 * Basic Auth credentials of this request as [user, password], or [null, null].
 * PHP fills PHP_AUTH_* under mod_php / php -S; CGI/FastCGI/LiteSpeed setups only
 * see the raw header when .htaccess passes it on (HTTP_AUTHORIZATION, or
 * REDIRECT_HTTP_AUTHORIZATION after an internal rewrite).
 */
function request_basic_credentials(): array
{
    if (isset($_SERVER['PHP_AUTH_USER']) && is_string($_SERVER['PHP_AUTH_USER'])) {
        return [$_SERVER['PHP_AUTH_USER'], (string) ($_SERVER['PHP_AUTH_PW'] ?? '')];
    }
    foreach (['HTTP_AUTHORIZATION', 'REDIRECT_HTTP_AUTHORIZATION'] as $key) {
        $header = (string) ($_SERVER[$key] ?? '');
        if (!preg_match('/^\s*Basic\s+([A-Za-z0-9+\/]+=*)\s*$/i', $header, $m)) {
            continue;
        }
        $decoded = base64_decode($m[1], true);
        if ($decoded !== false && strpos($decoded, ':') !== false) {
            return explode(':', $decoded, 2);
        }
    }
    return [null, null];
}

/**
 * True only for a request made on this machine: loopback REMOTE_ADDR, a local
 * Host name and no proxy headers. The extra checks keep a site that sits behind a
 * local reverse proxy (where every visitor appears as 127.0.0.1) closed.
 * Forwarding headers are never trusted to grant access.
 */
function is_local_request(): bool
{
    $address = (string) ($_SERVER['REMOTE_ADDR'] ?? '');
    if (!in_array($address, ['127.0.0.1', '::1', '::ffff:127.0.0.1'], true)) {
        return false;
    }
    foreach (['HTTP_X_FORWARDED_FOR', 'HTTP_X_REAL_IP', 'HTTP_FORWARDED'] as $proxyHeader) {
        if (!empty($_SERVER[$proxyHeader])) {
            return false;
        }
    }
    $host = strtolower((string) ($_SERVER['HTTP_HOST'] ?? ''));
    $host = (string) preg_replace('/:\d+$/', '', $host);
    return in_array($host, ['localhost', '127.0.0.1', '[::1]'], true);
}
