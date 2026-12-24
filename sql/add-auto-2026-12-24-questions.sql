-- BrainRush: automatic top-up batch 2026-12-24
-- (question-bank-manager brief, AUTO BATCH 2026-12-24)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target is 15 per category and point value (the owner's decision of
-- 2026-12-16). Written to the owner's standing preference of 2026-11-11 (easier,
-- mostly from 2000 onwards). IDs 1224-01 to 1224-11, without 1224-06
-- (replaced by 1224-11 at the owner's request).
--   Flags 200 = Czechia (picture, img/questions/flag-czechia.svg), 1224-01.
--   Technology 100 = A password, 1224-02.
--   AI 200 = Drowning, 1224-03.
--   Gen Z 200 = Crocs, 1224-04.
--   Landmarks 200 = Milan Cathedral (picture, img/questions/landmark-milan-cathedral.jpg), 1224-05.
--   Cartoons & Childhood 200 = Casper, 1224-11.
--   History 200 = Royal mummies, 1224-07.
--   Who Am I? 100 = Bassem Youssef, 1224-08.
--   Food & Drink 200 = Macarons, 1224-09.
--   Movies 200 = The Devil Wears Prada, 1224-10.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-24-review.md.
--
-- Count per point value: 100 = 2, 200 = 8.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-24-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-czechia.svg and img/questions/landmark-milan-cathedral.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_24_seed;

CREATE TEMPORARY TABLE auto_2026_12_24_seed (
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

INSERT INTO auto_2026_12_24_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 200, 'Which country does this flag belong to?',
   'Czechia (accept Czech Republic)',
   'إلى أي دولة ينتمي هذا العلم؟',
   'التشيك (يُقبل: جمهورية التشيك، تشيكيا)', 'img/questions/flag-czechia.svg', '',
   'Slovakia', 'Poland', 'سلوفاكيا', 'بولندا'),  -- 1224-01
  ('Technology', 100, 'Year after year, "123456" is at or near the top of lists of the world''s most common and easiest to guess what, used to log in to websites?',
   'A password (accept passwords, passcode)',
   'ما الشيء الذي نكتبه لدخول حساباتنا على المواقع، ويُعد "123456" عامًا بعد عام من أكثر أمثلته شيوعًا في العالم وأسهلها تخمينًا؟',
   'كلمة السر (يُقبل: كلمة المرور، الباسورد، الرقم السري)', '', '',
   'A username', 'A phone number', 'اسم المستخدم', 'رقم الهاتف'),  -- 1224-02
  ('AI', 200, 'Some swimming pools now have AI cameras that watch the people in the water and send an alert to the lifeguard''s smartwatch. Which danger are they looking for?',
   'Drowning (accept someone drowning, a swimmer in trouble)',
   'في بعض حمامات السباحة الآن كاميرات ذكاء اصطناعي تراقب الناس في الماء وترسل تنبيهًا إلى ساعة المنقذ الذكية. ما الخطر الذي تبحث عنه هذه الكاميرات؟',
   'الغرق (يُقبل: شخص يغرق، سبّاح في خطر)', '', '',
   'Hypothermia', 'Heatstroke', 'انخفاض حرارة الجسم', 'ضربة الشمس'),  -- 1224-03
  ('Gen Z', 200, 'Which brand of chunky foam clogs was once laughed at as ugly, but became a Gen Z favourite, with people snapping little charms into the holes on top?',
   'Crocs (accept Croc)',
   'ما ماركة الأحذية المطاطية الخفيفة التي سخر منها الناس يومًا لأنها قبيحة، ثم أحبها جيل زد وصار يزيّن الثقوب التي فوقها بقطع زينة صغيرة؟',
   'كروكس (يُقبل: Crocs، كروك)', '', '',
   'Birkenstock', 'Skechers', 'بيركنستوك', 'سكيتشرز'),  -- 1224-04
  ('Landmarks', 200, 'Which landmark is this?',
   'Milan Cathedral (accept the Duomo, Duomo di Milano)',
   'ما هذا المعلم؟',
   'كاتدرائية ميلانو (يُقبل: دومو ميلانو، الدومو)', 'img/questions/landmark-milan-cathedral.jpg', 'Photo: Jiuguang Wang, CC BY-SA 3.0, resized',
   'Cologne Cathedral', 'Seville Cathedral', 'كاتدرائية كولونيا', 'كاتدرائية إشبيلية'),  -- 1224-05
  ('Cartoons & Childhood', 200, 'Which little cartoon ghost, who also got his own film in 1995, never wants to scare anyone and only wants to make friends, even though people are often frightened as soon as they see him?',
   'Casper (accept Casper the Friendly Ghost)',
   'ما اسم الشبح الكرتوني الصغير، بطل الفيلم الذي يحمل اسمه عام 1995، الذي لا يريد أن يخيف أحدًا ويتمنى فقط أن يكوّن صداقات، مع أن الناس كثيرًا ما يخافون منه بمجرد أن يروه؟',
   'كاسبر (يُقبل: كاسبر الشبح اللطيف، الشبح الطيب كاسبر)', '', '',
   'Danny Phantom', 'Slimer', 'داني فانتوم', 'سلايمر'),  -- 1224-11
  ('History', 200, 'In April 2021, Egypt held a spectacular parade through the streets of Cairo to move 22 of what to a new museum?',
   'Royal mummies (accept mummies, mummies of kings and queens, pharaohs)',
   'ما الذي نُقل إلى متحف جديد في موكب مهيب جاب شوارع القاهرة في أبريل 2021، وكان عدده 22؟',
   'المومياوات الملكية (يُقبل: مومياوات، مومياوات الملوك والملكات، الفراعنة)', '', '',
   'Royal statues', 'Golden masks', 'التماثيل الملكية', 'الأقنعة الذهبية'),  -- 1224-07
  ('Who Am I?', 100, 'I am an Egyptian who gave up heart surgery for comedy. In 2011 I began making funny videos about the news in my laundry room, and they became "El Bernameg", the first show in the Middle East to move from the internet to TV. Who am I?',
   'Bassem Youssef (accept Bassem)',
   'أنا مصري تركت جراحة القلب من أجل الكوميديا. في عام 2011 بدأت أصوّر في غرفة الغسيل ببيتي فيديوهات ساخرة عن الأخبار، ثم تحولت إلى "البرنامج"، أول برنامج في الشرق الأوسط ينتقل من الإنترنت إلى التلفزيون. من أنا؟',
   'باسم يوسف (يُقبل: باسم)', '', '',
   'Akram Hosny', 'Amr Adib', 'أكرم حسني', 'عمرو أديب'),  -- 1224-08
  ('Food & Drink', 200, 'Which small, round French treats, sold in a rainbow of colours, are made of two smooth almond shells stuck together with a filling of cream, chocolate or jam?',
   'Macarons (accept macaron, macaroons)',
   'ما الحلوى الفرنسية الصغيرة المستديرة التي تُباع بألوان كثيرة زاهية، وتتكون من قطعتين ملساوين من اللوز المطحون بينهما حشوة من الكريمة أو الشوكولاتة أو المربى؟',
   'الماكرون (يُقبل: ماكارون، ماكرونز)', '', '',
   'Madeleines', 'Profiteroles', 'المادلين', 'البروفيترول'),  -- 1224-09
  ('Movies', 200, 'In which 2000s comedy does a young woman, played by Anne Hathaway, become the assistant of a terrifying fashion magazine boss, played by Meryl Streep?',
   'The Devil Wears Prada',
   'في أي فيلم كوميدي من العقد الأول من الألفية تعمل شابة، تؤدي دورها آن هاثاواي، مساعدةً لرئيسة تحرير مرعبة لمجلة أزياء، تؤدي دورها ميريل ستريب؟',
   'الشيطان يرتدي برادا (يُقبل: The Devil Wears Prada)', '', '',
   'Confessions of a Shopaholic', 'The Princess Diaries', 'اعترافات مدمنة تسوق', 'مذكرات أميرة');  -- 1224-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_24_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_24_seed;
