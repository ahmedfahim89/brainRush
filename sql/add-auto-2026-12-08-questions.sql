-- BrainRush: automatic top-up batch 2026-12-08
-- (question-bank-manager brief, AUTO BATCH 2026-12-08, dated 2026-12-08)
--
-- Adds 10 questions to existing categories (no new category): 7 text and 3 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?) and the request
-- of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1208-01 to 1208-10.
--   AI 300 = Pac-Man (each ghost has its own simple AI personality).
--   AI 600 = Mustafa Suleyman (co-founder of DeepMind, son of a Syrian taxi driver).
--   Cartoons & Childhood 600 = Freej (Emirati cartoon, 2006).
--   Flags 500 = Mauritania (picture, img/questions/flag-mauritania.svg).
--   Flags 600 = Bosnia and Herzegovina (picture, img/questions/flag-bosnia-and-herzegovina.svg).
--   Food & Drink 600 = Karak (Gulf milk tea).
--   Landmarks 600 = Oriental Pearl Tower (picture, img/questions/landmark-oriental-pearl-tower.jpg).
--   Who Am I? 500 = Ferruccio Lamborghini (text, sports cars).
--   Who Am I? 600 = Sultan Al Neyadi (text, first Arab spacewalk, 2023).
--   Gen Z 100 = A selfie.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-08-review.md.
--
-- Count per point value: 100 = 1, 300 = 1, 500 = 2, 600 = 6 (10).
-- Per category: AI 2, Flags 2, Who Am I? 2, Cartoons & Childhood 1, Food & Drink 1,
-- Landmarks 1, Gen Z 1.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-08-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-mauritania.svg, img/questions/flag-bosnia-and-herzegovina.svg
-- and img/questions/landmark-oriental-pearl-tower.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_08_seed;

CREATE TEMPORARY TABLE auto_2026_12_08_seed (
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

INSERT INTO auto_2026_12_08_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 300, 'In which classic arcade game do four ghosts, Blinky, Pinky, Inky and Clyde, chase you around a maze, each with its own simple AI "personality"?',
   'Pac-Man (accept Pacman)',
   'في أي لعبة أركيد كلاسيكية تطاردك أربعة أشباح، هي بلينكي وبينكي وإنكي وكلايد، داخل متاهة، ولكل شبح منها "شخصية" ذكاء اصطناعي بسيطة خاصة به؟',
   'باك مان', '', '',
   'Space Invaders', 'Donkey Kong', 'سبيس إنفيدرز', 'دونكي كونغ'),  -- 1208-01
  ('AI', 600, 'Which British AI entrepreneur, the son of a Syrian taxi driver, co-founded the AI lab DeepMind in 2010 and wrote the 2023 book "The Coming Wave"?',
   'Mustafa Suleyman (accept Suleyman)',
   'من هو رائد أعمال الذكاء الاصطناعي البريطاني، ابن سائق تاكسي سوري، والذي شارك في تأسيس مختبر الذكاء الاصطناعي "ديب مايند" عام 2010 وألّف كتاب "الموجة القادمة" عام 2023؟',
   'مصطفى سليمان (يُقبل: سليمان)', '', '',
   'Mo Gawdat', 'Andrew Ng', 'مو جودت', 'أندرو إنج'),  -- 1208-02
  ('Cartoons & Childhood', 600, 'Which Emirati 3D cartoon, first shown in 2006, follows four elderly women, including Um Saeed, in an old neighbourhood of a modern Gulf city?',
   'Freej',
   'ما المسلسل الكرتوني الإماراتي ثلاثي الأبعاد، الذي عُرض لأول مرة عام 2006، ويتابع أربع عجائز، منهن أم سعيد، في حيّ قديم من مدينة خليجية حديثة؟',
   'فريج', '', '',
   'Shaabiat Al Cartoon', 'Mansour', 'شعبية الكرتون', 'منصور'),  -- 1208-03
  ('Flags', 500, 'Which country does this flag belong to?',
   'Mauritania',
   'إلى أي دولة ينتمي هذا العلم؟',
   'موريتانيا', 'img/questions/flag-mauritania.svg', '',
   'Algeria', 'Pakistan', 'الجزائر', 'باكستان'),  -- 1208-04
  ('Flags', 600, 'Which country does this flag belong to?',
   'Bosnia and Herzegovina (accept Bosnia)',
   'إلى أي دولة ينتمي هذا العلم؟',
   'البوسنة والهرسك (يُقبل: البوسنة)', 'img/questions/flag-bosnia-and-herzegovina.svg', '',
   'Kosovo', 'Cape Verde', 'كوسوفو', 'الرأس الأخضر'),  -- 1208-05
  ('Food & Drink', 600, 'Which strong, sweet milk tea, boiled with spices and evaporated milk, is a daily favourite across the Gulf, sold in small cups at roadside cafes and tea stalls?',
   'Karak (accept karak chai, karak tea)',
   'ما الشاي القوي المحلّى بالحليب، الذي يُغلى مع البهارات والحليب المبخّر، ويُعد المشروب اليومي المفضل في دول الخليج، ويُباع في أكواب صغيرة في المقاهي وأكشاك الشاي على جوانب الطرق؟',
   'كرك (يُقبل: شاي كرك)', '', '',
   'Teh tarik', 'Thai tea', 'تيه تاريك', 'الشاي التايلاندي'),  -- 1208-06
  ('Landmarks', 600, 'Which landmark is this?',
   'The Oriental Pearl Tower (accept Oriental Pearl TV Tower, Oriental Pearl Radio and Television Tower)',
   'ما هذا المعلم؟',
   'برج اللؤلؤة الشرقية (يُقبل: برج تلفزيون اللؤلؤة الشرقية)', 'img/questions/landmark-oriental-pearl-tower.jpg', 'Photo: Gary Todd, CC0, resized',
   'Canton Tower', 'Macau Tower', 'برج كانتون', 'برج ماكاو'),  -- 1208-07
  ('Who Am I?', 500, 'I was an Italian tractor maker. In 1963 I started my own sports car company, and I chose a raging bull, for my star sign Taurus, as its badge. Who am I?',
   'Ferruccio Lamborghini (accept Lamborghini)',
   'كنت صانع جرارات زراعية إيطاليًا. في عام 1963 أسست شركتي الخاصة للسيارات الرياضية، واخترت ثورًا هائجًا شعارًا لها لأن برجي الفلكي هو برج الثور. من أنا؟',
   'فيروتشيو لامبورغيني (يُقبل: لامبورغيني)', '', '',
   'Enzo Ferrari', 'Ettore Bugatti', 'إنزو فيراري', 'إيتوري بوغاتي'),  -- 1208-08
  ('Who Am I?', 600, 'I am an Arab astronaut. In 2023 I spent six months on the International Space Station, and on 28 April that year I became the first Arab ever to do a spacewalk. Who am I?',
   'Sultan Al Neyadi (accept Sultan AlNeyadi, Al Neyadi)',
   'أنا رائد فضاء عربي. في عام 2023 أمضيت ستة أشهر على متن محطة الفضاء الدولية، وفي 28 أبريل من ذلك العام أصبحت أول عربي يسير في الفضاء. من أنا؟',
   'سلطان النيادي (يُقبل: النيادي)', '', '',
   'Hazza Al Mansouri', 'Sultan bin Salman', 'هزاع المنصوري', 'سلطان بن سلمان'),  -- 1208-09
  ('Gen Z', 100, 'What do we call a photo you take of yourself, usually with your phone''s front camera?',
   'A selfie (accept selfie)',
   'ماذا نسمي الصورة التي تلتقطها لنفسك، عادةً بالكاميرا الأمامية لهاتفك؟',
   'سيلفي (يُقبل: صورة ذاتية)', '', '',
   'A screenshot', 'A thumbnail', 'لقطة شاشة', 'صورة مصغّرة');  -- 1208-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_08_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_08_seed;
