-- BrainRush: automatic top-up batch 2026-12-10 (third batch of the day)
-- (question-bank-manager brief, AUTO BATCH 2026-12-10, dated 2026-12-10)
--
-- Adds 4 questions to existing categories (no new category): 2 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards). IDs 1210-25 to 1210-28 (1210-01 to 1210-23 were used by the two
-- earlier batches of the day, which this file does not touch; 1210-24 was removed by
-- the owner on 2026-12-10 and replaced by 1210-28).
--   Cartoons & Childhood 600 = Ice Bear (We Bare Bears), 1210-28, the owner's replacement for 1210-24.
--   Who Am I? 600 = Elie Saab.
--   Flags 600 = North Macedonia (picture, img/questions/flag-north-macedonia.svg).
--   Landmarks 600 = The Brooklyn Bridge (picture, img/questions/landmark-brooklyn-bridge.jpg).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-10-3-review.md.
--
-- Count per point value: 600 = 4 (4).
-- Per category: 1 each in Cartoons & Childhood, Who Am I?, Flags and Landmarks.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-10-3-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-north-macedonia.svg and img/questions/landmark-brooklyn-bridge.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_3_seed;

CREATE TEMPORARY TABLE auto_2026_12_10_3_seed (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  category_name VARCHAR(100) NOT NULL,
  points        INT UNSIGNED NOT NULL,
  question      TEXT         NOT NULL,
  answer        TEXT         NOT NULL,
  question_ar   TEXT         NOT NULL,
  answer_ar     TEXT         NOT NULL,
  image         VARCHAR(255) NOT NULL,
  image_credit  VARCHAR(255) NOT NULL,
  wrong_1       VARCHAR(255) NOT NULL,
  wrong_2       VARCHAR(255) NOT NULL,
  wrong_1_ar    VARCHAR(255) NOT NULL,
  wrong_2_ar    VARCHAR(255) NOT NULL,
  PRIMARY KEY (id)
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci;

INSERT INTO auto_2026_12_10_3_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Who Am I?', 600, 'I am a Lebanese fashion designer. I opened my first workshop in Beirut in 1982, aged 18, and in 2002 Halle Berry won the Best Actress Oscar wearing my burgundy gown, which made my name famous worldwide. Who am I?',
   'Elie Saab (accept Saab)',
   'أنا مصمم أزياء لبناني. افتتحت أول مشغل لي في بيروت عام 1982 وأنا في الثامنة عشرة، وفي عام 2002 فازت هالي بيري بأوسكار أفضل ممثلة وهي ترتدي فستاني العنابي، فاشتهر اسمي في العالم كله. من أنا؟',
   'إيلي صعب (يُقبل: صعب)',
   '', '',
   'Zuhair Murad', 'Reem Acra', 'زهير مراد', 'ريم عكرا'),  -- 1210-25
  ('Flags', 600, 'Which country does this flag belong to?',
   'North Macedonia (accept Macedonia)',
   'إلى أي دولة ينتمي هذا العلم؟',
   'مقدونيا الشمالية (يُقبل: مقدونيا)', 'img/questions/flag-north-macedonia.svg', 'Flag: Wikimedia Commons, public domain',
   'Kyrgyzstan', 'Montenegro', 'قيرغيزستان', 'الجبل الأسود'),  -- 1210-26
  ('Landmarks', 600, 'Which landmark is this?',
   'The Brooklyn Bridge (accept the New York and Brooklyn Bridge, the East River Bridge)',
   'ما هذا المعلم؟',
   'جسر بروكلين', 'img/questions/landmark-brooklyn-bridge.jpg', 'Photo: Jakub Hałun, CC BY-SA 4.0, resized',
   'The Manhattan Bridge', 'The Williamsburg Bridge', 'جسر مانهاتن', 'جسر ويليامزبرغ'),  -- 1210-27
  ('Cartoons & Childhood', 600, 'In Cartoon Network''s "We Bare Bears" (2015), three bear brothers live together. Which of them is the quiet one who talks about himself in the third person?',
   'Ice Bear',
   'في مسلسل الرسوم المتحركة "وي بير بيرز" (We Bare Bears) على كرتون نتورك (2015)، يعيش ثلاثة إخوة من الدببة معًا. أيّهم الهادئ الذي يتحدث عن نفسه بصيغة الغائب؟',
   'آيس بير (يُقبل: الدب الثلجي)',
   '', '',
   'Grizzly', 'Panda', 'غريزلي', 'باندا');  -- 1210-28


INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_10_3_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_3_seed;
