-- BrainRush: automatic top-up batch 2026-12-09-3
-- (question-bank-manager brief, AUTO BATCH 2026-12-09-3, dated 2026-12-09)
--
-- Adds 10 questions to existing categories (no new category): 7 text and 3 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards). IDs 1209-21 to 1209-30.
--   Flags 300 = Maldives (picture, img/questions/flag-maldives.svg).
--   AI 300 = The Sims (replaces the Harrison Ford question, removed by the owner 2026-12-09).
--   Cartoons & Childhood 300 = Courage the Cowardly Dog.
--   Food & Drink 400 = Pringles.
--   Landmarks 300 = The Sydney Harbour Bridge (picture, img/questions/landmark-sydney-harbour-bridge.jpg).
--   Gen Z 400 = This is fine.
--   Technology 400 = Dynamic Island.
--   Who Am I? 300 = Oprah Winfrey (picture, img/questions/person-oprah-winfrey.jpg).
--   History 500 = Pope Benedict XVI.
--   Movies 500 = Daniel Craig.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-09-3-review.md.
--
-- Count per point value: 300 = 5, 400 = 3, 500 = 2 (10).
-- Per category: 1 each in Flags, AI, Cartoons & Childhood, Food & Drink, Landmarks,
-- Gen Z, Technology, Who Am I?, History and Movies.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-09-3-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-maldives.svg, img/questions/landmark-sydney-harbour-bridge.jpg
-- and img/questions/person-oprah-winfrey.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_3_seed;

CREATE TEMPORARY TABLE auto_2026_12_09_3_seed (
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

INSERT INTO auto_2026_12_09_3_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 300, 'Which country does this flag belong to?',
   'Maldives (accept the Maldives, Maldive Islands)',
   'إلى أي دولة ينتمي هذا العلم؟',
   'جزر المالديف (يُقبل: المالديف)', 'img/questions/flag-maldives.svg', '',
   'Mauritania', 'Pakistan', 'موريتانيا', 'باكستان'),  -- 1209-21
  ('AI', 300, 'In which video game, first released in 2000, do you build a house for a family of virtual people whose game AI makes them eat, use the toilet and chat on their own, in a made-up language called Simlish?',
   'The Sims (accept Sims)',
   'في أي لعبة فيديو، صدرت أول مرة عام 2000، تبني بيتًا لعائلة من الأشخاص الافتراضيين، يجعلهم ذكاء اللعبة الاصطناعي يأكلون ويدخلون الحمّام ويتكلمون مع بعضهم من تلقاء أنفسهم، بلغة مخترعة اسمها "سيمليش"؟',
   'ذا سيمز (يُقبل: سيمز)', '', '',
   'SimCity', 'Second Life', 'سيم سيتي', 'سكند لايف'),  -- 1209-22
  ('Cartoons & Childhood', 300, 'In which Cartoon Network show does a timid pink dog protect his elderly owners, Muriel and Eustace, from monsters and strange visitors at their lonely farmhouse in the middle of Nowhere?',
   'Courage the Cowardly Dog (accept Courage)',
   'في أي مسلسل كرتوني من كرتون نتورك يحمي كلب وردي خائف صاحبَيه العجوزين، موريل ويوستاس، من الوحوش والزوار الغرباء في بيتهما الريفي المنعزل في بلدة اسمها "لا مكان"؟',
   'كوراج الكلب الجبان (يُقبل: كوراج)', '', '',
   'Scooby-Doo', 'Ed, Edd n Eddy', 'سكوبي دو', 'إد وإد وإدي'),  -- 1209-23
  ('Food & Drink', 400, 'When Fredric Baur, the chemist who designed the tall tube-shaped can for which stacked potato crisps, died in 2008, his family buried some of his ashes in one of those cans?',
   'Pringles',
   'عندما توفي فريدريك باور عام 2008، وهو الكيميائي الذي صمّم العلبة الأسطوانية الطويلة لأي رقائق بطاطس مرصوصة فوق بعضها، دفنت عائلته جزءًا من رماده داخل إحدى تلك العلب؟',
   'برينجلز', '', '',
   'Lay''s', 'Doritos', 'ليز', 'دوريتوس'),  -- 1209-24
  ('Landmarks', 300, 'Which landmark is this?',
   'Sydney Harbour Bridge (accept Sydney Bridge)',
   'ما هذا المعلم؟',
   'جسر ميناء سيدني (يُقبل: جسر سيدني)', 'img/questions/landmark-sydney-harbour-bridge.jpg', 'Gary Bembridge / CC BY 2.0',
   'Tyne Bridge', 'Hell Gate Bridge', 'جسر تاين', 'جسر هيل غيت'),  -- 1209-25
  ('Gen Z', 400, 'In a famous internet meme from a 2013 web comic, a cartoon dog sits at a table sipping coffee while the room around him is on fire. What three words does he say?',
   'This is fine',
   'في ميم شهير على الإنترنت مأخوذ من قصة مصورة نُشرت عام 2013، يجلس كلب كرتوني إلى طاولة ويحتسي القهوة بينما تشتعل النار في الغرفة من حوله. ما الكلمات الإنجليزية الثلاث التي يقولها؟',
   'This is fine (أي: كل شيء على ما يرام)', '', '',
   'Not my problem', 'I give up', 'Not my problem', 'I give up'),  -- 1209-26
  ('Technology', 400, 'On the iPhone 14 Pro (2022), what is the name of the pill-shaped black area at the top of the screen that stretches and changes shape to show calls, music and timers?',
   'Dynamic Island',
   'في هاتف آيفون 14 برو (2022)، ما اسم المساحة السوداء البيضاوية الصغيرة أعلى الشاشة التي تتمدد ويتغير شكلها لتعرض المكالمات والموسيقى والمؤقتات؟',
   'الجزيرة الديناميكية', '', '',
   'Control Center', 'Smart Stack', 'مركز التحكم', 'المجموعة الذكية'),  -- 1209-27
  ('Who Am I?', 300, 'Who is this American pioneer of the daytime TV talk show?',
   'Oprah Winfrey (accept Oprah)',
   'من هذه الرائدة الأمريكية في برامج الحوار التلفزيونية النهارية؟',
   'أوبرا وينفري (يُقبل: أوبرا)', 'img/questions/person-oprah-winfrey.jpg', 'Photo: US Embassy South Africa, public domain, resized',
   'Whoopi Goldberg', 'Tyra Banks', 'ووبي غولدبرغ', 'تايرا بانكس'),  -- 1209-28
  ('History', 500, 'In February 2013, which pope surprised the world by announcing that he would resign, becoming the first pope to step down in almost 600 years?',
   'Pope Benedict XVI (accept Benedict XVI, Benedict, Joseph Ratzinger)',
   'في فبراير 2013، أي بابا فاجأ العالم بإعلان استقالته، ليصبح أول بابا يتنحى عن منصبه منذ نحو 600 عام؟',
   'البابا بنديكت السادس عشر (يُقبل: بنديكت، يوزف راتسينغر)', '', '',
   'Pope John Paul II', 'Pope Francis', 'البابا يوحنا بولس الثاني', 'البابا فرنسيس'),  -- 1209-29
  ('Movies', 500, 'Which actor played agent 007 in five films, from "Casino Royale" (2006) to "No Time to Die" (2021)?',
   'Daniel Craig (accept Craig)',
   'أي ممثل جسّد شخصية العميل 007 في خمسة أفلام، من "كازينو رويال" (2006) إلى "لا وقت للموت" (2021)؟',
   'دانيال كريغ (يُقبل: كريغ)', '', '',
   'Pierce Brosnan', 'Idris Elba', 'بيرس بروسنان', 'إدريس إلبا');  -- 1209-30


INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_09_3_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_3_seed;
