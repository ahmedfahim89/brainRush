-- Clean-up of old data. Safe to run again and again (run it monthly in phpMyAdmin, or whenever).
-- Change @keep_days to keep more or less history. Leaderboards (streaks, speed_scores,
-- integration_scores), questions and settings are never touched; game_rooms already clean
-- themselves (api/rooms.php).
--
-- What goes:
--   daily_challenge   days older than @keep_days. The Daily Challenge only uses older days to
--                     prefer questions not asked before, so after this a question can come back
--                     once its last day is older than @keep_days.
--   daily_crossword   puzzles older than @keep_days (a day is rebuilt on request, never read back
--                     after its day).
--   question_reports  reports already resolved or dismissed and older than @keep_days
--                     (open reports are kept).

SET @keep_days = 90;

-- Preview: what would go.
SELECT 'daily_challenge' AS tbl, COUNT(*) AS rows_to_delete
  FROM daily_challenge WHERE challenge_date < UTC_DATE() - INTERVAL @keep_days DAY
UNION ALL
SELECT 'daily_crossword', COUNT(*)
  FROM daily_crossword WHERE puzzle_date < UTC_DATE() - INTERVAL @keep_days DAY
UNION ALL
SELECT 'question_reports', COUNT(*)
  FROM question_reports
  WHERE status <> 'open' AND created_at < UTC_TIMESTAMP() - INTERVAL @keep_days DAY;

-- Delete (DELETE, not TRUNCATE: shared hosting users may lack the DDL privilege).
DELETE FROM daily_challenge WHERE challenge_date < UTC_DATE() - INTERVAL @keep_days DAY;
DELETE FROM daily_crossword WHERE puzzle_date < UTC_DATE() - INTERVAL @keep_days DAY;
DELETE FROM question_reports
  WHERE status <> 'open' AND created_at < UTC_TIMESTAMP() - INTERVAL @keep_days DAY;
