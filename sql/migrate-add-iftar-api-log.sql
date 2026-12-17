-- BrainRush migration: log of the calls to the prayer-times service (RAMADAN, US-67, D-85)
--
-- Adds the `iftar_api_log` table. api/iftar.php writes one row for every call it makes to
-- Aladhan (about one a day per city, because the answer is cached in the settings row
-- ramadan_iftar_cache): the time, the city and country sent, the date asked for, the outcome,
-- the HTTP status, the Maghrib time and timezone returned, the cURL error (if any) and how long
-- the call took. No player data is stored. It replaces the PHP error_log lines.
-- Seasonal: it is NOT in sql/schema.sql or sql/schema-hosted.sql; drop it after Eid (FU-144).
--
--   local:   mysql -u root brainrush < sql/migrate-add-iftar-api-log.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- No CREATE DATABASE / USE line: it runs on whichever database is selected.
-- Safe to run again (CREATE TABLE IF NOT EXISTS).
-- Run it BEFORE deploying the matching code. Without it the countdown still works, but no call is logged.
--
-- Read it:   SELECT * FROM iftar_api_log ORDER BY id DESC LIMIT 50;
-- Remove:    DROP TABLE IF EXISTS iftar_api_log;

CREATE TABLE IF NOT EXISTS iftar_api_log (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  called_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  city         VARCHAR(60)  NOT NULL,
  country      VARCHAR(60)  NOT NULL,
  request_date DATE         NOT NULL,
  outcome      ENUM('ok', 'http_error', 'bad_answer', 'no_curl') NOT NULL,
  http_status  SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  maghrib      CHAR(5)      NULL,
  timezone     VARCHAR(64)  NULL,
  error        VARCHAR(255) NOT NULL DEFAULT '',
  duration_ms  INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_iftar_log_called_at (called_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci;
