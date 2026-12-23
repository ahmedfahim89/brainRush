-- BrainRush migration: Party games (US-72 and US-73, D-90: Liar Liar and Who's the Faker?)
--
-- Adds one column to the Phone buzzer rooms (sql/migrate-add-rooms.sql must have run before):
--   game_rooms.party   the running party game as JSON: game, step, deadline, players of the round, totals and
--                      the secrets (the real answer, who wrote each fake). Read only by api/party.php, never
--                      sent as it is. NULL in a Phone buzzer room.
-- Adds one table (US-73):
--   party_prompts      what the party games draw from, English and Arabic; game = 'imposter': the secret words
--                      by theme. Empty until sql/add-party-faker-words.sql is imported.
-- Fake answers, picks and votes go into the existing table room_answers. Deleting a room deletes them too.
-- New installs use sql/schema.sql or sql/schema-hosted.sql, which already include both.
-- The Party games card is off until Admin > Game settings > Party games is ticked (a missing row means off).
--
-- BACK UP THE DATABASE FIRST (phpMyAdmin: Export; locally: mysqldump).
--   local:   mysql -u root brainrush < sql/migrate-add-party.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- No CREATE DATABASE / USE line: it runs on whichever database is selected.
-- Safe to run again (ADD COLUMN IF NOT EXISTS, CREATE TABLE IF NOT EXISTS).
-- Run it BEFORE deploying the matching code. Without the column only the party calls answer 503; without
-- the table only Who's the Faker? does. Phone buzzer works.

ALTER TABLE game_rooms ADD COLUMN IF NOT EXISTS party JSON NULL AFTER q_hint;

CREATE TABLE IF NOT EXISTS party_prompts (
  id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  game     VARCHAR(20)  NOT NULL,
  text     VARCHAR(100) NOT NULL,
  text_ar  VARCHAR(100) NOT NULL,
  theme    VARCHAR(50)  NOT NULL,
  theme_ar VARCHAR(50)  NOT NULL,
  enabled  TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_party_prompts_text (game, text)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci;
