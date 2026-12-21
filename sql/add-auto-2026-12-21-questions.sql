-- BrainRush: automatic top-up batch 2026-12-21
-- (question-bank-manager brief, AUTO BATCH 2026-12-21, dated 2026-12-21)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target this run was 15 per category and point value (the owner's
-- decision of 2026-12-16). Written to the owner's standing preference of 2026-11-11
-- (easier, mostly from 2000 onwards). IDs 1221-01 to 1221-10.
--   Who Am I? 200 = Enzo Ferrari, 1221-01.
--   AI 300 = Night mode, 1221-02.
--   Cartoons & Childhood 300 = The Fairly OddParents, 1221-03.
--   Food & Drink 300 = Tabbouleh, 1221-04.
--   Flags 300 = Scotland (picture, img/questions/flag-scotland.svg), 1221-05.
--   Gen Z 300 = PewDiePie, 1221-06.
--   History 300 = Fukushima, 1221-07.
--   Landmarks 300 = The Tower of London (picture, img/questions/landmark-tower-of-london.jpg), 1221-08.
--   Movies 400 = Las Vegas (Ocean's Eleven), 1221-09.
--   Science 400 = Microplastics, 1221-10.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-21-review.md.
--
-- Count per point value: 200 = 1, 300 = 7, 400 = 2.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Science and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-21-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-scotland.svg and img/questions/landmark-tower-of-london.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_21_seed;

CREATE TEMPORARY TABLE auto_2026_12_21_seed (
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

INSERT INTO auto_2026_12_21_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Who Am I?', 200, 'I was an Italian racing driver who became a pioneer of sports cars. In 1947 the first car carrying my name rolled out of my factory in Maranello, and my cars are famous for their red colour and prancing horse badge. Who am I?',
   'Enzo Ferrari (accept Ferrari)',
   'كنت سائق سباقات إيطاليًا وأصبحت من رواد السيارات الرياضية. في عام 1947 خرجت أول سيارة تحمل اسمي من مصنعي في مارانيلو، وسياراتي مشهورة بلونها الأحمر وشعار الحصان الجامح. من أنا؟',
   'إنزو فيراري (يُقبل فيراري)', '', '',
   'Ferruccio Lamborghini', 'Ferdinand Porsche', 'فيروتشيو لامبورغيني', 'فرديناند بورشه'),  -- 1221-01
  ('AI', 300, 'Which smartphone camera setting uses AI to combine a quick burst of shots, so that photos taken in the dark come out bright and clear?',
   'Night mode (accept Night Sight, Nightography, night shot)',
   'ما إعداد كاميرا الهاتف الذكي الذي يستخدم الذكاء الاصطناعي لدمج مجموعة سريعة من اللقطات، لتخرج الصور الملتقطة في الظلام مضيئة وواضحة؟',
   'الوضع الليلي (يُقبل Night Sight أو Nightography)', '', '',
   'Portrait mode', 'Burst mode', 'وضع البورتريه', 'وضع التصوير المتتابع'),  -- 1221-02
  ('Cartoons & Childhood', 300, 'In which Nickelodeon cartoon does a 10-year-old boy named Timmy Turner have two fairy godparents, Cosmo and Wanda, who grant his wishes?',
   'The Fairly OddParents (accept Fairly OddParents, Fairly Odd Parents)',
   'في أي كرتون من قناة نيكلوديون يملك فتى في العاشرة اسمه تيمي تيرنر جنّيين عرّابين، كوزمو وواندا، يحققان له أمنياته؟',
   'ذا فيرلي أود بيرنتس (The Fairly OddParents)', '', '',
   'Danny Phantom', 'Jimmy Neutron', 'داني فانتوم', 'جيمي نيوترون'),  -- 1221-03
  ('Food & Drink', 300, 'Which mezze dish from Lebanon and Syria is made mostly of finely chopped parsley, with tomato, mint, onion and a little fine bulgur wheat, dressed with lemon juice and olive oil?',
   'Tabbouleh (accept tabouli, tabouleh, tabbouli)',
   'ما طبق المازة اللبناني والسوري المكوّن أساسًا من البقدونس المفروم ناعمًا مع الطماطم والنعناع والبصل وقليل من البرغل الناعم، ويُتبّل بعصير الليمون وزيت الزيتون؟',
   'التبولة', '', '',
   'Fattoush', 'Baba ghanoush', 'الفتوش', 'بابا غنوج'),  -- 1221-04
  ('Flags', 300, 'Which country does this flag belong to?',
   'Scotland',
   'إلى أي دولة ينتمي هذا العلم؟',
   'اسكتلندا', 'img/questions/flag-scotland.svg', 'Flag: Wikimedia Commons, public domain',
   'Finland', 'Jamaica', 'فنلندا', 'جامايكا'),  -- 1221-05
  ('Gen Z', 300, 'Which gaming YouTuber had a famous race in 2018 and 2019 against the Indian music label T-Series to be the most-subscribed channel on YouTube?',
   'PewDiePie (accept Felix Kjellberg)',
   'أي يوتيوبر مشهور بفيديوهات الألعاب خاض سباقًا شهيرًا في 2018 و2019 ضد شركة الموسيقى الهندية "تي سيريز" على لقب القناة الأكثر اشتراكًا على يوتيوب؟',
   'بيوديباي (يُقبل: فيليكس كيلبرغ)', '', '',
   'MrBeast', 'Markiplier', 'مستر بيست', 'ماركيبلاير'),  -- 1221-06
  ('History', 300, 'In March 2011, a huge earthquake and tsunami caused meltdowns at which nuclear power plant?',
   'Fukushima (accept Fukushima Daiichi)',
   'في مارس 2011، تسبب زلزال هائل وتسونامي في انصهار المفاعلات في أي محطة للطاقة النووية؟',
   'فوكوشيما (يُقبل: فوكوشيما دايتشي)', '', '',
   'Chernobyl', 'Three Mile Island', 'تشيرنوبل', 'جزيرة الثلاثة أميال'),  -- 1221-07
  ('Landmarks', 300, 'Which landmark is this?',
   'The Tower of London (accept the White Tower)',
   'ما هذا المعلم؟',
   'برج لندن (يُقبل: البرج الأبيض)', 'img/questions/landmark-tower-of-london.jpg', 'Photo: Tristan Surtel, CC BY-SA 4.0',
   'Windsor Castle', 'Edinburgh Castle', 'قلعة وندسور', 'قلعة إدنبرة'),  -- 1221-08
  ('Movies', 400, 'In "Ocean''s Eleven" (2001), George Clooney''s crew of thieves plans to steal the money of three big casinos in a single night. In which US city are the casinos?',
   'Las Vegas (accept Vegas)',
   'في فيلم "أوشنز إليفن" (2001)، يخطط فريق اللصوص بقيادة جورج كلوني لسرقة أموال ثلاثة كازينوهات كبيرة في ليلة واحدة. في أي مدينة أمريكية تقع هذه الكازينوهات؟',
   'لاس فيغاس (يُقبل: فيغاس)',
   '', '',
   'Atlantic City', 'Reno', 'أتلانتيك سيتي', 'رينو'),  -- 1221-09
  ('Science', 400, 'Which name is given to tiny pieces of plastic less than 5 mm long, now found in the oceans, in our food and even in human blood?',
   'Microplastics (accept microplastic)',
   'ما الاسم الذي يُطلق على قطع البلاستيك الصغيرة جدًا التي يقل طولها عن 5 ملم، والتي أصبحت موجودة في المحيطات وفي طعامنا بل وفي دم الإنسان؟',
   'الميكروبلاستيك (يُقبل: اللدائن الدقيقة، الجسيمات البلاستيكية الدقيقة)',
   '', '',
   'Microbes', 'Micronutrients', 'الميكروبات', 'المغذيات الدقيقة');  -- 1221-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_21_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_21_seed;
