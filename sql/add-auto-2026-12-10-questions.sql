-- BrainRush: automatic top-up batch 2026-12-10
-- (question-bank-manager brief, AUTO BATCH 2026-12-10, dated 2026-12-10)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards). IDs 1210-01 to 1210-13: the owner removed 1210-02, 1210-03 and
-- 1210-06 on 2026-12-10, and 1210-11 to 1210-13 replace them.
--   Flags 400 = Uganda (picture, img/questions/flag-uganda.svg).
--   Gen Z 600 = Wegz.
--   Landmarks 400 = The Moscow Kremlin (picture, img/questions/landmark-moscow-kremlin.jpg).
--   Science 500 = A sheep (Dolly).
--   Who Am I? 400 = Naguib Sawiris.
--   Technology 500 = Shazam.
--   History 600 = Mohamed Bouazizi.
--   AI 400 = Truecaller.
--   Food & Drink 500 = Qamar El Din.
--   Cartoons & Childhood 400 = Mojo Jojo.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-10-review.md.
--
-- Count per point value: 400 = 5, 500 = 3, 600 = 2 (10).
-- Per category: 1 each in Flags, Gen Z, Landmarks, Science, Who Am I?, Technology,
-- History, AI, Food & Drink and Cartoons & Childhood.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-10-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-uganda.svg and img/questions/landmark-moscow-kremlin.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_seed;

CREATE TEMPORARY TABLE auto_2026_12_10_seed (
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

INSERT INTO auto_2026_12_10_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 400, 'Which country does this flag belong to?',
   'Uganda',
   'إلى أي دولة ينتمي هذا العلم؟',
   'أوغندا', 'img/questions/flag-uganda.svg', '',
   'Zimbabwe', 'Malawi', 'زيمبابوي', 'مالاوي'),  -- 1210-01
  ('Gen Z', 600, 'Which Egyptian rapper became famous with "Dorak Gai" ("You''re Next") and then had a huge 2022 hit with the love song "El Bakht" ("Luck")?',
   'Wegz (accept Ahmed Ali)',
   'أي مغني راب مصري اشتهر بأغنية "دورك جاي" ثم حقق نجاحًا ضخمًا عام 2022 بالأغنية العاطفية "البخت"؟',
   'ويجز (يُقبل: أحمد علي)', '', '',
   'Marwan Pablo', 'Marwan Moussa', 'مروان بابلو', 'مروان موسى'),  -- 1210-04
  ('Landmarks', 400, 'Which landmark is this?',
   'The Moscow Kremlin (accept the Kremlin)',
   'ما هذا المعلم؟',
   'الكرملين في موسكو (يُقبل: الكرملين)', 'img/questions/landmark-moscow-kremlin.jpg', 'Vyacheslav Argenberg / CC BY 4.0',
   'The Kazan Kremlin', 'The Winter Palace', 'كرملين قازان', 'قصر الشتاء'),  -- 1210-05
  ('Science', 500, 'In 1996, scientists in Scotland made history with Dolly, the first mammal ever cloned from an adult cell. What kind of animal was Dolly?',
   'A sheep (accept Dolly the sheep, a ewe)',
   'في عام 1996، صنع علماء في اسكتلندا التاريخ بـ"دوللي"، أول حيوان ثديي يُستنسخ من خلية بالغة. ما نوع الحيوان الذي كانت عليه دوللي؟',
   'نعجة (يُقبل: خروف، النعجة دوللي)', '', '',
   'A cow', 'A mouse', 'بقرة', 'فأر'),  -- 1210-07
  ('Who Am I?', 400, 'I am an Egyptian businessman and a pioneer of mobile phone networks. In 1998 my company Orascom Telecom helped launch Mobinil, one of Egypt''s first mobile networks, and in 2008 it launched North Korea''s first 3G network. Who am I?',
   'Naguib Sawiris (accept Naguib)',
   'أنا رجل أعمال مصري ومن رواد شبكات الهاتف المحمول. في عام 1998 ساهمت شركتي أوراسكوم تيليكوم في إطلاق موبينيل، إحدى أولى شبكات المحمول في مصر، وفي عام 2008 أطلقت أول شبكة جيل ثالث في كوريا الشمالية. من أنا؟',
   'نجيب ساويرس (يُقبل: نجيب)', '', '',
   'Samih Sawiris', 'Mohamed Mansour', 'سميح ساويرس', 'محمد منصور'),  -- 1210-08
  ('Technology', 500, 'Which app, bought by a big tech company in 2018, can name almost any song after listening to just a few seconds of it through your phone''s microphone?',
   'Shazam',
   'ما التطبيق الذي اشترته إحدى كبرى شركات التكنولوجيا عام 2018، ويستطيع أن يتعرف على أي أغنية تقريبًا بعد أن يستمع إلى بضع ثوانٍ منها عبر ميكروفون هاتفك؟',
   'شازام', '', '',
   'SoundHound', 'SoundCloud', 'ساوند هاوند', 'ساوند كلاود'),  -- 1210-09
  ('History', 600, 'In December 2010, a young street vendor in the Tunisian town of Sidi Bouzid set himself on fire after officials took his goods, and the protests that followed forced President Ben Ali out. What was the vendor''s name?',
   'Mohamed Bouazizi (accept Bouazizi, Mohammed Bouazizi, Tarek Bouazizi)',
   'في ديسمبر 2010 أضرم بائع متجول شاب في مدينة سيدي بوزيد التونسية النار في نفسه بعد أن صادر المسؤولون بضاعته، فاندلعت احتجاجات أجبرت الرئيس بن علي على الرحيل. ما اسم هذا البائع؟',
   'محمد البوعزيزي (يُقبل: البوعزيزي، طارق البوعزيزي)', '', '',
   'Chokri Belaid', 'Mohamed Brahmi', 'شكري بلعيد', 'محمد البراهمي'),  -- 1210-10
  ('AI', 400, 'Which caller ID app, first launched in 2009, shows you who is calling from an unknown number and uses AI to warn you about scam and unwanted calls?',
   'Truecaller',
   'ما تطبيق معرفة هوية المتصل، الذي أُطلق لأول مرة عام 2009، ويُظهر لك من يتصل بك من رقم غير معروف، ويستخدم الذكاء الاصطناعي لتحذيرك من مكالمات النصب والمكالمات المزعجة؟',
   'تروكولر', '', '',
   'Whoscall', 'Hiya', 'هوز كول', 'هايا'),  -- 1210-11
  ('Food & Drink', 500, 'Which thick Ramadan drink, a favourite at iftar in Egypt, is made by soaking thin sheets of dried fruit paste in water?',
   'Qamar El Din (accept Amar El Din, Qamar al-Din, Qamardeen)',
   'ما المشروب الرمضاني الكثيف، المحبوب على مائدة الإفطار في مصر، الذي يُحضَّر بنقع رقائق رفيعة من عجينة الفاكهة المجففة في الماء؟',
   'قمر الدين', '', '',
   'Sobia', 'Tamr Hindi', 'سوبيا', 'تمر هندي'),  -- 1210-12
  ('Cartoons & Childhood', 400, 'In Cartoon Network''s "The Powerpuff Girls", what is the name of the girls'' archenemy, an evil genius monkey who wants to rule the world?',
   'Mojo Jojo (accept Mojo)',
   'في كرتون "فتيات القوة" (The Powerpuff Girls) على قناة كرتون نتورك، ما اسم العدو اللدود للفتيات، القرد العبقري الشرير الذي يريد أن يحكم العالم؟',
   'موجو جوجو (يُقبل: موجو)', '', '',
   'Him', 'Fuzzy Lumpkins', 'هيم', 'فازي لامبكنز');  -- 1210-13


INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_10_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_seed;
