-- BrainRush: automatic top-up batch 2026-12-23
-- (question-bank-manager brief, AUTO BATCH 2026-12-23, dated 2026-12-23)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target is 15 per category and point value (the owner's decision of
-- 2026-12-16). Written to the owner's standing preference of 2026-11-11 (easier,
-- mostly from 2000 onwards). IDs 1223-02 to 1223-05,
-- 1223-07, 1223-09 to 1223-11, 1223-13 and 1223-14 (the owner replaced 1223-01, 06, 08
-- and 12 on 2026-12-23).
--   AI 600 = The em dash, 1223-02.
--   Food & Drink 600 = Truffle, 1223-03.
--   Science 600 = The northern lights, 1223-04.
--   Flags 600 = Estonia (picture, img/questions/flag-estonia.svg), 1223-05.
--   Movies 600 = A wardrobe, 1223-07.
--   Gen Z 600 = Six-seven, 1223-09.
--   History 600 = A volcanic eruption, 1223-10.
--   Who Am I? 500 = Bob Marley, 1223-11.
--   Landmarks 600 = The Bosphorus Bridge (picture, img/questions/landmark-bosphorus-bridge.jpg), 1223-13.
--   Cartoons & Childhood 600 = Cards ("Yu-Gi-Oh!"), 1223-14.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-23-review.md.
--
-- Count per point value: 500 = 1, 600 = 9.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Science and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-23-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-estonia.svg and img/questions/landmark-bosphorus-bridge.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_23_seed;

CREATE TEMPORARY TABLE auto_2026_12_23_seed (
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

INSERT INTO auto_2026_12_23_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 600, 'In 2025, which punctuation mark became famous as a supposed sign that a text was written by AI, because ChatGPT used it so often?',
   'The em dash (accept dash, long dash)',
   'ما علامة الترقيم التي اشتهرت في عام 2025 بأنها دليل مزعوم على أن النص كتبه الذكاء الاصطناعي، لأن شات جي بي تي كان يستخدمها بكثرة؟',
   'الشرطة الطويلة (يُقبل: الشرطة، الداش، Em dash)', '', '',
   'The semicolon', 'The exclamation mark', 'الفاصلة المنقوطة', 'علامة التعجب'),  -- 1223-02
  ('Food & Drink', 600, 'Which very expensive fungus grows underground near tree roots, is sniffed out by trained dogs, and is often shaved in thin slices over pasta in fancy restaurants?',
   'Truffle (accept truffles, black truffle, white truffle)',
   'ما الفطر الباهظ الثمن الذي ينمو تحت الأرض قرب جذور الأشجار، وتبحث عنه كلاب مدربة بحاسة الشم، ويُقدَّم غالبًا شرائح رقيقة فوق المكرونة في المطاعم الفاخرة؟',
   'الكمأة (يُقبل: الترافل، الترفل، الكمأ، الفقع)', '', '',
   'Porcini', 'Morel', 'البورتشيني', 'الموريل'),  -- 1223-03
  ('Science', 600, 'In May 2024, a powerful solar storm let people as far south as Mexico see which colourful glow in the night sky, normally seen in places like Norway and Iceland?',
   'The northern lights (accept aurora, aurora borealis, polar lights)',
   'في مايو 2024، سمحت عاصفة شمسية قوية لسكان مناطق بعيدة جنوبًا مثل المكسيك برؤية أي وهج ملون في سماء الليل، يُرى عادةً في بلاد مثل النرويج وآيسلندا؟',
   'الشفق القطبي (يُقبل: الشفق، أضواء الشمال، الشفق الشمالي، الأورورا)', '', '',
   'The zodiacal light', 'St Elmo''s fire', 'ضوء البروج', 'نار القديس إلمو'),  -- 1223-04
  ('Flags', 600, 'Which country does this flag belong to?',
   'Estonia',
   'إلى أي دولة ينتمي هذا العلم؟',
   'إستونيا (يُقبل: استونيا)', 'img/questions/flag-estonia.svg', 'Flag: Wikimedia Commons, public domain',
   'Latvia', 'Botswana', 'لاتفيا', 'بوتسوانا'),  -- 1223-05
  ('Movies', 600, 'In the first "Chronicles of Narnia" film (2005), four children staying in a big country house discover a secret way into a snowy magical land. Which piece of furniture do they walk through to get there?',
   'A wardrobe (accept closet, cupboard, armoire)',
   'في أول أفلام "سجلات نارنيا" (The Chronicles of Narnia) عام 2005، يكتشف أربعة أطفال يقيمون في منزل ريفي كبير طريقًا سريًا إلى عالم سحري تغطيه الثلوج. ما قطعة الأثاث التي يعبرون من خلالها إليه؟',
   'خزانة الملابس (يُقبل: دولاب، دولاب الملابس، خزانة)', '', '',
   'A bookcase', 'A grandfather clock', 'رف الكتب', 'ساعة خشبية كبيرة'),  -- 1223-07
  ('Gen Z', 600, 'Which slang term, made of two numbers, did kids shout in 2025 while moving their open palms up and down? Dictionary.com made it its Word of the Year, even though nobody can really say what it means.',
   'Six-seven (accept 6-7, 67, sixty-seven)',
   'ما التعبير المكوّن من رقمين الذي انتشر عام 2025 وكان الأطفال يصيحون به وهم يحركون أكفهم المفتوحة إلى أعلى وأسفل؟ اختاره موقع Dictionary.com كلمة العام، مع أنه لا أحد يعرف معناه بالضبط.',
   'سيكس سيفن (يُقبل: 6-7، 67، ستة سبعة، سبعة وستون)', '', '',
   'Seven-eleven', 'Eight-nine', 'سيفن إليفن', 'إيت ناين'),  -- 1223-09
  ('History', 600, 'In April 2010, about 100,000 flights were cancelled in around a week, and millions of travellers were stranded because planes could not fly over much of Europe. What caused it?',
   'A volcanic eruption (accept a volcano, a volcanic ash cloud, Eyjafjallajokull)',
   'في أبريل 2010 أُلغيت نحو 100 ألف رحلة جوية خلال أسبوع تقريبًا، وعلق ملايين المسافرين لأن الطائرات لم تستطع التحليق فوق أجزاء واسعة من أوروبا. ما السبب؟',
   'ثوران بركان (يُقبل: بركان، سحابة رماد بركاني، بركان أيسلندا)', '', '',
   'A giant snowstorm', 'An air traffic control strike', 'عاصفة ثلجية ضخمة', 'إضراب المراقبين الجويين'),  -- 1223-10
  ('Who Am I?', 500, 'I was a Jamaican singer and a pioneer who took reggae music to the whole world, with songs like "One Love" and "No Woman, No Cry". I died in 1981, aged only 36, and a film about my life came out in 2024. Who am I?',
   'Bob Marley (accept Marley)',
   'كنت مغنيًا من جامايكا، ومن الرواد الذين نشروا موسيقى الريغي في العالم كله بأغانٍ مثل "One Love" و"No Woman, No Cry". توفيت عام 1981 وعمري 36 عامًا فقط، وصدر فيلم عن حياتي عام 2024. من أنا؟',
   'بوب مارلي (يُقبل: مارلي)', '', '',
   'Jimmy Cliff', 'Desmond Dekker', 'جيمي كليف', 'ديزموند ديكر'),  -- 1223-11
  ('Landmarks', 600, 'Which bridge is this?',
   'The Bosphorus Bridge (accept the 15 July Martyrs Bridge, the First Bridge)',
   'ما هذا الجسر؟',
   'جسر البوسفور (يُقبل: كوبري البوسفور، جسر شهداء 15 يوليو، الجسر الأول)', 'img/questions/landmark-bosphorus-bridge.jpg', 'Photo: Dosseman, CC BY-SA 4.0, cropped and resized',
   'The Galata Bridge', 'The Canakkale Bridge', 'جسر غلطة', 'جسر جنق قلعة'),  -- 1223-13
  ('Cartoons & Childhood', 600, 'In the anime "Yu-Gi-Oh!", a shy schoolboy called Yugi solves an ancient Egyptian puzzle, and the spirit inside it helps him win duels where monsters fight each other. What do the players use to bring their monsters into the duel?',
   'Cards (accept trading cards, playing cards, a deck of cards)',
   'في الأنمي "يوغي يو" (Yu-Gi-Oh!)، يحل تلميذ خجول اسمه يوغي أحجية مصرية قديمة، فتساعده الروح التي بداخلها على الفوز في مبارزات تتقاتل فيها الوحوش. ماذا يستخدم اللاعبون لإدخال وحوشهم إلى المبارزة؟',
   'البطاقات (يُقبل: الكروت، الورق، الكوتشينة، كروت اللعب)', '', '',
   'Spinning tops', 'Marbles', 'النحل الدوّار', 'البلي');  -- 1223-14

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_23_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_23_seed;
