-- BrainRush: automatic top-up batch 2026-12-16
-- (question-bank-manager brief, AUTO BATCH 2026-12-16, dated 2026-12-16)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions, one in each of 10 categories. The target this run was 15 per category and
-- point value (the owner's decision of 2026-12-16, up from 13). Written to the owner's
-- standing preference of 2026-11-11 (easier, mostly from 2000 onwards). IDs 1216-01 to
-- 1216-10.
--   AI 100 = A news presenter (Fedha, Kuwait, 2023), 1216-01.
--   Cartoons & Childhood 100 = Dora the Explorer, 1216-02.
--   Flags 100 = Wales (picture, img/questions/flag-wales.svg), 1216-03.
--   Food & Drink 100 = Avocado, 1216-04.
--   Gen Z 100 = Fruit Ninja, 1216-05.
--   History 100 = George W. Bush, 1216-06.
--   Landmarks 100 = The Grand Canyon (picture, img/questions/landmark-grand-canyon.jpg), 1216-07.
--   Movies 200 = Night at the Museum, 1216-08.
--   Science 300 = Three (octopus hearts), 1216-09.
--   Technology 200 = Chrome, 1216-10.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-16-review.md.
--
-- Count per point value: 100 = 7, 200 = 2, 300 = 1.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Science and Technology.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-16-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-wales.svg and img/questions/landmark-grand-canyon.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_16_seed;

CREATE TEMPORARY TABLE auto_2026_12_16_seed (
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

INSERT INTO auto_2026_12_16_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 100, 'In 2023, a Kuwaiti news website introduced "Fedha", a virtual woman created with AI and described as the first of her kind in Kuwait. Which job was she made to do?',
   'A news presenter (accept newsreader, news anchor, reading the news)',
   'في عام 2023، قدّم موقع إخباري كويتي "فضة"، وهي امرأة افتراضية صُنعت بالذكاء الاصطناعي ووُصفت بأنها الأولى من نوعها في الكويت. ما الوظيفة التي صُنعت لتقوم بها؟',
   'مذيعة أخبار (يُقبل: قارئة نشرة الأخبار، مقدمة الأخبار)',
   '', '',
   'A football commentator', 'A school teacher', 'معلقة كرة قدم', 'معلمة مدرسة'),  -- 1216-01
  ('Cartoons & Childhood', 100, 'Which Nickelodeon cartoon, first shown in 2000, follows a young explorer who goes on adventures with two friends called Backpack and Map, and stops a sneaky fox called Swiper from stealing?',
   'Dora the Explorer (accept Dora)',
   'أي مسلسل رسوم متحركة من نيكلوديون، عُرض لأول مرة عام 2000، تخوض فيه الشخصية الرئيسية المغامرات مع صديقين اسمهما "الحقيبة" و"الخريطة"، وتمنع ثعلبًا ماكرًا اسمه "سوايبر" من السرقة؟',
   'دورا المستكشفة (يُقبل: دورا)',
   '', '',
   'Go, Diego, Go!', 'Blue''s Clues', 'انطلق يا دييغو', 'بلوز كلوز'),  -- 1216-02
  ('Flags', 100, 'Which country does this flag belong to?',
   'Wales',
   'إلى أي دولة ينتمي هذا العلم؟',
   'ويلز', 'img/questions/flag-wales.svg', 'Flag: Wikimedia Commons, public domain',
   'Bhutan', 'England', 'بوتان', 'إنجلترا'),  -- 1216-03
  ('Food & Drink', 100, 'Which creamy green fruit, with one big stone in the middle, is mashed to make the Mexican dip guacamole?',
   'Avocado (accept avocados)',
   'ما الفاكهة الخضراء ذات القوام الكريمي، التي تحتوي على بذرة كبيرة واحدة في وسطها، وتُهرس لصنع صلصة الغواكامولي المكسيكية؟',
   'الأفوكادو',
   '', '',
   'Mango', 'Olive', 'المانجو', 'الزيتون'),  -- 1216-04
  ('Gen Z', 100, 'In which 2010 phone game do you swipe the screen to slice flying fruit, but must not slice the bombs?',
   'Fruit Ninja',
   'في أي لعبة هاتف صدرت عام 2010 تمرر إصبعك على الشاشة لتقطيع الفواكه الطائرة، لكن يجب ألا تقطع القنابل؟',
   'فروت نينجا (Fruit Ninja)',
   '', '',
   'Cut the Rope', 'Doodle Jump', 'كت ذا روب', 'دودل جامب'),  -- 1216-05
  ('History', 100, 'The September 11 attacks of 2001 happened in the first year in office of which US president?',
   'George W. Bush (accept Bush, George Bush)',
   'وقعت هجمات 11 سبتمبر عام 2001 في السنة الأولى من حكم أي رئيس أمريكي؟',
   'جورج دبليو بوش (يُقبل: بوش، جورج بوش)',
   '', '',
   'Bill Clinton', 'Barack Obama', 'بيل كلينتون', 'باراك أوباما'),  -- 1216-06
  ('Landmarks', 100, 'Which landmark is this?',
   'The Grand Canyon (accept Grand Canyon, Grand Canyon National Park)',
   'ما هذا المعلم؟',
   'جراند كانيون (يُقبل: غراند كانيون، الخانق العظيم)', 'img/questions/landmark-grand-canyon.jpg', 'Photo: Luca Galuzzi, CC BY-SA 2.5, resized',
   'Monument Valley', 'Wadi Rum', 'مونومنت فالي', 'وادي رم'),  -- 1216-07
  ('Movies', 200, 'In which 2006 comedy does Ben Stiller play a night guard at a New York museum where the exhibits come to life after dark, thanks to a golden Egyptian tablet?',
   'Night at the Museum',
   'في أي فيلم كوميدي عام 2006 يلعب بن ستيلر دور حارس ليلي في متحف بنيويورك تدب فيه الحياة في المعروضات بعد حلول الظلام بفضل لوح مصري ذهبي؟',
   'ليلة في المتحف', '', '',
   'Paul Blart: Mall Cop', 'Jumanji', 'بول بلارت: شرطي المول', 'جومانجي'),  -- 1216-08
  ('Science', 300, 'How many hearts does an octopus have?',
   'Three (accept 3)',
   'كم قلبًا يملك الأخطبوط؟',
   'ثلاثة (يُقبل: 3)', '', '',
   'Two', 'Eight', 'اثنان', 'ثمانية'),  -- 1216-09
  ('Technology', 200, 'Which web browser did Google launch in 2008?',
   'Chrome (accept Google Chrome)',
   'ما متصفح الإنترنت الذي أطلقته جوجل عام 2008؟',
   'كروم (يُقبل: جوجل كروم)', '', '',
   'Firefox', 'Safari', 'فايرفوكس', 'سفاري');  -- 1216-10


INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_16_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_16_seed;
