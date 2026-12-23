-- BrainRush migration: Party games (US-72, D-90, Party Sprint 1: Bluff)
--
-- Adds one column to the Phone buzzer rooms (sql/migrate-add-rooms.sql must have run before):
--   game_rooms.party   the running party game as JSON: game, step, deadline, players of the round, totals and
--                      the secrets (the real answer, who wrote each fake). Read only by api/party.php, never
--                      sent as it is. NULL in a Phone buzzer room.
-- Fake answers and picks go into the existing table room_answers. Deleting a room deletes them too.
-- New installs use sql/schema.sql or sql/schema-hosted.sql, which already include the column.
-- The Party games card is off until Admin > Game settings > Party games is ticked (a missing row means off).
--
-- BACK UP THE DATABASE FIRST (phpMyAdmin: Export; locally: mysqldump).
--   local:   mysql -u root brainrush < sql/migrate-add-party.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- No CREATE DATABASE / USE line: it runs on whichever database is selected.
-- Safe to run again (ADD COLUMN IF NOT EXISTS).
-- Run it BEFORE deploying the matching code. Without it only the party calls answer 503; Phone buzzer works.

ALTER TABLE game_rooms ADD COLUMN IF NOT EXISTS party JSON NULL AFTER q_hint;
