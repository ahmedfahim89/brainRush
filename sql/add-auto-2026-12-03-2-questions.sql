-- BrainRush: automatic top-up batch 2026-12-03 (second batch of the day)
-- (question-bank-manager brief, AUTO BATCH 2026-12-03-2, dated 2026-12-03)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?) and the request
-- of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1203-11 to 1203-20
-- (the first batch of the day, PR #178, used 1203-01 to 1203-10).
--   AI 200 = Dubbing (YouTube's AI auto-dubbing of videos into other languages).
--   Who Am I? 200 = Henry Ford (text, Model T and the moving assembly line).
--   Cartoons & Childhood 300 = A goldfish (Gumball's adopted brother in Cartoon Network's "The Amazing World of Gumball", 2011).
--   Flags 300 = Bulgaria (picture, img/questions/flag-bulgaria.svg).
--   Food & Drink 400 = Mozzarella.
--   Landmarks 400 = The Blue Mosque (picture, img/questions/landmark-blue-mosque.jpg).
--   Technology 500 = Skype (launched 2003, shut down in May 2025).
--   Gen Z 600 = Shaking my head (what "SMH" stands for).
--   History 600 = Lehman Brothers (collapsed in September 2008).
--   Movies 600 = Hedwig (Harry's owl in the "Harry Potter" films).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-03-2-review.md.
--
-- Count per point value: 200 = 2, 300 = 2, 400 = 2, 500 = 1, 600 = 3 (10).
-- Per category: AI 1, Who Am I? 1, Cartoons & Childhood 1, Flags 1, Food & Drink 1,
-- Gen Z 1, History 1, Landmarks 1, Movies 1, Technology 1.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-03-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-bulgaria.svg and img/questions/landmark-blue-mosque.jpg
-- with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_03_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_03_2_seed (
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

INSERT INTO auto_2026_12_03_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                    wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 200, 'YouTube now uses AI to translate what people say in a video and have a computer speak it in another language. What is it called when a video''s spoken audio is replaced with another language?',
   'Dubbing (accept auto-dubbing, auto dubbing)',
   'يستخدم يوتيوب الآن الذكاء الاصطناعي لترجمة ما يقوله الناس في الفيديو وجعل الحاسوب ينطقه بلغة أخرى. ماذا نسمي استبدال الكلام المسموع في الفيديو بلغة أخرى؟',
   'الدبلجة (يُقبل: الدبلجة التلقائية)', '', '',
   'Subtitling', 'Remixing', 'الترجمة على الشاشة', 'إعادة المزج'),  -- 1203-11
  ('Who Am I?', 200, 'I was an American car maker and an industry pioneer. In 1908 my company launched the Model T, and from 1913 it built cars on a moving assembly line, making them cheap enough for ordinary families. Who am I?',
   'Henry Ford (accept Ford)',
   'كنت صانع سيارات أمريكيًا ورائدًا في صناعتها. في عام 1908 أطلقت شركتي السيارة موديل T، ومنذ عام 1913 صارت تصنع السيارات على خط تجميع متحرك، فأصبح سعرها في متناول العائلات العادية. من أنا؟',
   'هنري فورد (يُقبل: فورد)', '', '',
   'Karl Benz', 'Enzo Ferrari', 'كارل بنز', 'إنزو فيراري'),  -- 1203-12
  ('Cartoons & Childhood', 300, 'In Cartoon Network''s "The Amazing World of Gumball" (2011), Gumball''s best friend and adopted brother started out as the family''s pet. What kind of animal is he?',
   'A goldfish (accept a fish)',
   'في مسلسل كرتون نتورك "عالم غامبول المذهل" (2011)، كان أعز أصدقاء غامبول وأخوه بالتبني في البداية حيوانًا أليفًا لدى العائلة. ما نوع هذا الحيوان؟',
   'سمكة ذهبية (يُقبل: سمكة)', '', '',
   'A turtle', 'A frog', 'سلحفاة', 'ضفدع'),  -- 1203-13
  ('Flags', 300, 'Which country does this flag belong to?',
   'Bulgaria',
   'إلى أي دولة ينتمي هذا العلم؟',
   'بلغاريا', 'img/questions/flag-bulgaria.svg', '',
   'Hungary', 'Lithuania', 'المجر', 'ليتوانيا'),  -- 1203-14
  ('Food & Drink', 400, 'Which soft white Italian cheese, made from cow''s milk or buffalo milk, is sliced with tomatoes and basil in a Caprese salad?',
   'Mozzarella (accept buffalo mozzarella, fior di latte)',
   'ما الجبن الإيطالي الأبيض الطري، المصنوع من حليب البقر أو الجاموس، الذي يُقطَّع شرائح مع الطماطم والريحان في سلطة الكابريزي؟',
   'الموتزاريلا (يُقبل: موتزاريلا الجاموس، فيور دي لاتي)', '', '',
   'Scamorza', 'Mascarpone', 'سكامورزا', 'ماسكاربوني'),  -- 1203-15
  ('Landmarks', 400, 'Which landmark is this?',
   'The Blue Mosque (accept the Sultan Ahmed Mosque, Sultanahmet Mosque)',
   'ما هذا المعلم؟',
   'المسجد الأزرق (يُقبل: مسجد السلطان أحمد)', 'img/questions/landmark-blue-mosque.jpg', 'Photo: Filip Maljkovic, CC BY-SA 2.0, resized',
   'Hagia Sophia', 'Suleymaniye Mosque', 'آيا صوفيا', 'جامع السليمانية'),  -- 1203-16
  ('Technology', 500, 'Which video-calling app, launched in 2003 and famous for free calls over the internet, was shut down in May 2025, with its users moved over to Teams?',
   'Skype',
   'ما تطبيق مكالمات الفيديو الذي أُطلق عام 2003 واشتهر بالمكالمات المجانية عبر الإنترنت، ثم أُغلق في مايو 2025 ونُقل مستخدموه إلى تطبيق تيمز؟',
   'سكايب (Skype)', '', '',
   'MSN Messenger', 'Viber', 'إم إس إن ماسنجر', 'فايبر'),  -- 1203-17
  ('Gen Z', 600, 'In texting slang, what does "SMH" stand for, typed when something leaves you disappointed or lost for words?',
   'Shaking my head',
   'في لغة الرسائل العامية، ما معنى اختصار "SMH" الذي يُكتب عندما يخيّب شيء أملك أو يتركك بلا كلام؟',
   'أهزّ رأسي (Shaking my head)', '', '',
   'So much hate', 'Send me help', 'كراهية كثيرة جدًا', 'أرسل لي مساعدة'),  -- 1203-18
  ('History', 600, 'Which big American investment bank collapsed in September 2008, and its bankruptcy helped turn the US housing crisis into a global financial crisis?',
   'Lehman Brothers (accept Lehman)',
   'ما البنك الاستثماري الأمريكي الكبير الذي انهار في سبتمبر 2008، فساهم إفلاسه في تحويل أزمة الرهن العقاري الأمريكية إلى أزمة مالية عالمية؟',
   'ليمان براذرز (Lehman Brothers)', '', '',
   'Bear Stearns', 'Merrill Lynch', 'بير ستيرنز', 'ميريل لينش'),  -- 1203-19
  ('Movies', 600, 'In the "Harry Potter" films, what is the name of Harry''s snowy white owl, a birthday present from Hagrid, who delivers his letters?',
   'Hedwig',
   'في أفلام "هاري بوتر"، ما اسم بومة هاري البيضاء الثلجية، هدية عيد ميلاده من هاغريد، التي توصل رسائله؟',
   'هيدويغ', '', '',
   'Errol', 'Hermes', 'إيرول', 'هيرميس');  -- 1203-20

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_03_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_03_2_seed;
