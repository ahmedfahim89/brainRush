-- BrainRush: automatic top-up batch 2026-12-23, second run
-- (question-bank-manager brief, AUTO BATCH 2026-12-23 "-2")
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target is 15 per category and point value (the owner's decision of
-- 2026-12-16). Written to the owner's standing preference of 2026-11-11 (easier,
-- mostly from 2000 onwards). IDs 1223-15 to 1223-24.
--   Technology 600 = Starlink, 1223-15.
--   Who Am I? 600 = Giorgio Armani, 1223-16.
--   AI 100 = A waiter, 1223-17.
--   Cartoons & Childhood 100 = Shaun the Sheep, 1223-18.
--   Flags 100 = England (picture, img/questions/flag-england.svg), 1223-19.
--   Food & Drink 100 = Pancakes, 1223-20.
--   Gen Z 100 = A bottle, 1223-21.
--   History 100 = Donald Trump, 1223-22.
--   Landmarks 100 = The Prophet's Mosque (picture, img/questions/landmark-prophets-mosque.jpg), 1223-23.
--   Movies 100 = Transformers, 1223-24.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-23-2-review.md.
--
-- Count per point value: 100 = 8, 600 = 2.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-23-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-england.svg and img/questions/landmark-prophets-mosque.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_23_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_23_2_seed (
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

INSERT INTO auto_2026_12_23_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Technology', 600, 'Which service, built by the space company Elon Musk founded, uses thousands of satellites to bring internet to remote places, through a dish you can put on your roof?',
   'Starlink',
   'ما الخدمة التي أنشأتها شركة الفضاء التي أسسها إيلون ماسك، وتستخدم آلاف الأقمار الصناعية لتوصيل الإنترنت إلى الأماكن النائية، عن طريق طبق يمكنك تركيبه على سطح بيتك؟',
   'ستارلينك (يُقبل: Starlink)', '', '',
   'OneWeb', 'Viasat', 'ون ويب', 'فياسات'),  -- 1223-15
  ('Who Am I?', 600, 'I was an Italian fashion designer who changed the way men dress by making suit jackets softer and more relaxed. I founded my company in Milan in 1975, and a luxury hotel in Dubai carries my name. I died in 2025, aged 91. Who am I?',
   'Giorgio Armani (accept Armani)',
   'كنت مصمم أزياء إيطاليًا غيّرت طريقة لبس الرجال بتصميم سترات بدل أكثر نعومة وراحة. أسست شركتي في ميلانو عام 1975، ويحمل فندق فاخر في دبي اسمي. توفيت عام 2025 وعمري 91 عامًا. من أنا؟',
   'جورجيو أرماني (يُقبل: أرماني)', '', '',
   'Valentino Garavani', 'Roberto Cavalli', 'فالنتينو غارافاني', 'روبرتو كافالي'),  -- 1223-16
  ('AI', 100, 'There are now restaurant robots, some with a cute cat face on a screen, that find their own way between the tables. Which restaurant worker''s job do they help with?',
   'A waiter (accept waitress, server)',
   'في بعض المطاعم الآن روبوتات، لبعضها وجه قطة لطيف على شاشة، وتجد طريقها وحدها بين الطاولات. وظيفة أي عامل في المطعم تساعد فيها هذه الروبوتات؟',
   'النادل (يُقبل: الجرسون، الويتر، النادلة)', '', '',
   'A chef', 'A cashier', 'الطباخ', 'الكاشير'),  -- 1223-17
  ('Cartoons & Childhood', 100, 'Which British animated series, first shown in 2007 and made with no spoken words, follows a clever farm animal and his flock, who get up to mischief behind the farmer''s back?',
   'Shaun the Sheep (accept Shaun)',
   'ما مسلسل الرسوم المتحركة البريطاني الذي بدأ عرضه عام 2007 بلا أي كلام منطوق، ويحكي عن حيوان مزرعة ذكي وقطيعه الذين يدبرون المقالب من وراء ظهر المزارع؟',
   'الخروف شون (يُقبل: شون ذا شيب، شون)', '', '',
   'Timmy Time', 'Back at the Barnyard', 'تيمي تايم', 'مزرعة المشاغبين'),  -- 1223-18
  ('Flags', 100, 'Which country does this flag belong to?',
   'England',
   'إلى أي دولة ينتمي هذا العلم؟',
   'إنجلترا (يُقبل: انجلترا)', 'img/questions/flag-england.svg', '',
   'Georgia', 'Denmark', 'جورجيا', 'الدنمارك'),  -- 1223-19
  ('Food & Drink', 100, 'Which soft, round breakfast treats are made by pouring batter onto a hot griddle and flipping it, then piled up in a stack with butter and maple syrup?',
   'Pancakes (accept pancake, hotcakes, flapjacks)',
   'ما الأقراص الطرية المستديرة التي تُؤكل على الفطور، وتُحضَّر بصب عجينة سائلة على سطح ساخن ثم قلبها، وتُقدَّم مرصوصة بعضها فوق بعض مع الزبدة وشراب القيقب؟',
   'البان كيك (يُقبل: بانكيك، الفطائر المحلاة)', '', '',
   'Waffles', 'Doughnuts', 'الوافل', 'الدونتس'),  -- 1223-20
  ('Gen Z', 100, 'In a viral challenge of 2016, which object, partly filled with water, did kids and teenagers flip in the air, trying to make it land standing up?',
   'A bottle (accept water bottle, plastic bottle)',
   'في تحدٍّ انتشر على الإنترنت عام 2016، ما الشيء المملوء جزئيًا بالماء الذي كان الأطفال والمراهقون يقلبونه في الهواء محاولين أن يهبط واقفًا؟',
   'زجاجة (يُقبل: زجاجة مياه، زجاجة بلاستيك، قارورة، إزازة)', '', '',
   'A cup', 'A bucket', 'كوب', 'دلو'),  -- 1223-21
  ('History', 100, 'Which businessman surprised the world by beating Hillary Clinton in the 2016 US presidential election?',
   'Donald Trump (accept Trump)',
   'من رجل الأعمال الذي فاجأ العالم بفوزه على هيلاري كلينتون في انتخابات الرئاسة الأمريكية عام 2016؟',
   'دونالد ترامب (يُقبل: ترامب، ترمب)', '', '',
   'Michael Bloomberg', 'Mark Cuban', 'مايكل بلومبرغ', 'مارك كوبان'),  -- 1223-22
  ('Landmarks', 100, 'Which landmark is this?',
   'The Prophet''s Mosque (accept Al-Masjid an-Nabawi, the Green Dome)',
   'ما هذا المعلم؟',
   'المسجد النبوي (يُقبل: الحرم النبوي، مسجد الرسول، القبة الخضراء)', 'img/questions/landmark-prophets-mosque.jpg', 'Photo: Kaliper1, CC BY-SA 4.0, resized',
   'The Great Mosque of Mecca', 'Quba Mosque', 'المسجد الحرام', 'مسجد قباء'),  -- 1223-23
  ('Movies', 100, 'Which live-action film series, which began in 2007, is about giant robots from another planet that disguise themselves as cars and trucks, like the yellow car Bumblebee?',
   'Transformers (accept The Transformers)',
   'ما سلسلة الأفلام غير الكرتونية التي بدأت عام 2007 وتدور حول روبوتات عملاقة من كوكب آخر تتخفى في شكل سيارات وشاحنات، مثل السيارة الصفراء بامبلبي (Bumblebee)؟',
   'ترانسفورمرز (يُقبل: المتحولون، Transformers)', '', '',
   'Pacific Rim', 'Terminator', 'باسيفيك ريم', 'ترمينيتور');  -- 1223-24

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_23_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_23_2_seed;
