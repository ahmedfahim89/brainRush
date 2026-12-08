-- BrainRush: automatic top-up batch 2026-12-09-2
-- (question-bank-manager brief, AUTO BATCH 2026-12-09-2, dated 2026-12-09)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards). IDs 1209-11 to 1209-20.
--   Flags 200 = Malta (picture, img/questions/flag-malta.svg).
--   AI 200 = Thumbnails.
--   Cartoons & Childhood 200 = The Penguin.
--   Food & Drink 300 = Churros.
--   Landmarks 200 = St Peter's Basilica (picture, img/questions/landmark-st-peters-basilica.jpg).
--   Gen Z 300 = Delusional.
--   Technology 300 = Huawei.
--   Who Am I? 200 = Richard Branson (text).
--   Movies 400 = Mjolnir.
--   Science 400 = Haemoglobin.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-09-2-review.md.
--
-- Count per point value: 200 = 5, 300 = 3, 400 = 2 (10).
-- Per category: 1 each in Flags, AI, Cartoons & Childhood, Food & Drink, Landmarks,
-- Gen Z, Technology, Who Am I?, Movies and Science.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-09-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-malta.svg and img/questions/landmark-st-peters-basilica.jpg
-- with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_09_2_seed (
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

INSERT INTO auto_2026_12_09_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 200, 'Which country does this flag belong to?',
   'Malta',
   'إلى أي دولة ينتمي هذا العلم؟',
   'مالطا', 'img/questions/flag-malta.svg', '',
   'Poland', 'Monaco', 'بولندا', 'موناكو'),  -- 1209-11
  ('AI', 200, 'Netflix uses AI to choose which picture you see for each film or series, so two people may see different pictures for the same show. What are these small preview pictures called?',
   'Thumbnails (accept thumbnail, artwork, cover art, poster)',
   'تستخدم نتفليكس الذكاء الاصطناعي لتختار الصورة التي تظهر لك لكل فيلم أو مسلسل، فقد يرى شخصان صورتين مختلفتين للعمل نفسه. ماذا تُسمى هذه الصور الصغيرة التي تعرض لمحة عن العمل؟',
   'الصور المصغرة (يُقبل: ثمبنيل، صور الغلاف، البوستر)', '', '',
   'Wallpapers', 'Avatars', 'خلفيات الشاشة', 'الصور الرمزية'),  -- 1209-12
  ('Cartoons & Childhood', 200, 'In Batman cartoons such as "Batman: The Animated Series" (1992), which short, round villain in a top hat, a monocle and a formal suit carries trick umbrellas?',
   'The Penguin (accept Penguin, Oswald Cobblepot)',
   'في كرتون باتمان مثل "باتمان: السلسلة المتحركة" (1992)، من هو الشرير القصير البدين الذي يرتدي قبعة عالية ونظارة بعدسة واحدة وبدلة رسمية، ويحمل مظلات مليئة بالحيل؟',
   'البطريق (يُقبل: بنجوين، أوزوالد كوبلبوت)', '', '',
   'The Riddler', 'The Joker', 'الريدلر', 'الجوكر'),  -- 1209-13
  ('Food & Drink', 300, 'Which long, ridged sticks of fried dough, piped through a star-shaped nozzle and rolled in sugar, are often dipped in thick hot chocolate in Spain and Latin America?',
   'Churros (accept churro)',
   'ما أصابع العجين المقلية الطويلة المضلّعة التي تُضغط من فوهة على شكل نجمة وتُغطّى بالسكر، وتُغمس غالبًا في الشوكولاتة الساخنة الكثيفة في إسبانيا وأمريكا اللاتينية؟',
   'تشوروز (يُقبل: تشورو)', '', '',
   'Eclairs', 'Beignets', 'إكلير', 'بينييه'),  -- 1209-14
  ('Landmarks', 200, 'Which landmark is this?',
   'St Peter''s Basilica (accept St Peter''s, Saint Peter''s Basilica, the Vatican)',
   'ما هذا المعلم؟',
   'كاتدرائية القديس بطرس (يُقبل: بازيليكا القديس بطرس، الفاتيكان)', 'img/questions/landmark-st-peters-basilica.jpg', 'Alvesgaspar / CC BY-SA 4.0',
   'St Paul''s Cathedral', 'St Isaac''s Cathedral', 'كاتدرائية القديس بولس', 'كاتدرائية القديس إسحاق'),  -- 1209-15
  ('Gen Z', 300, 'In Gen Z slang, if a friend calls you "delulu" for believing your crush will text back, which longer word is "delulu" short for?',
   'Delusional',
   'في لغة جيل زد العامية، إذا وصفك صديق بأنك "ديلولو" لأنك تصدّق أن الشخص الذي تُعجب به سيرد على رسائلك، فما الكلمة الإنجليزية الأطول التي اختُصرت منها "ديلولو"؟',
   'Delusional (أي واهم يعيش في الأوهام)', '', '',
   'Delightful', 'Delicious', 'Delightful', 'Delicious'),  -- 1209-16
  ('Technology', 300, 'Which Chinese smartphone maker was put on a US trade blacklist in 2019, so that its new phones had to launch without Google apps such as the Play Store?',
   'Huawei',
   'أي شركة صينية لصناعة الهواتف الذكية وُضعت على قائمة الحظر التجاري الأمريكية عام 2019، فاضطرت إلى إطلاق هواتفها الجديدة من دون تطبيقات جوجل مثل متجر بلاي؟',
   'هواوي', '', '',
   'Xiaomi', 'Oppo', 'شاومي', 'أوبو'),  -- 1209-17
  ('Who Am I?', 200, 'I am a British businessman. I started my Virgin brand with a record shop and record label in the early 1970s, founded the airline Virgin Atlantic in 1984, and in 2021 I flew to the edge of space aboard my own company''s rocket plane. Who am I?',
   'Richard Branson (accept Branson, Sir Richard Branson)',
   'أنا رجل أعمال بريطاني. بدأت علامتي "فيرجن" بمتجر أسطوانات وشركة تسجيلات في أوائل السبعينيات، وأسست شركة الطيران "فيرجن أتلانتيك" عام 1984، وفي عام 2021 طرت إلى حافة الفضاء على متن الطائرة الصاروخية التابعة لشركتي. من أنا؟',
   'ريتشارد برانسون (يُقبل: برانسون)', '', '',
   'Alan Sugar', 'James Dyson', 'آلان شوجر', 'جيمس دايسون'),  -- 1209-18
  ('Movies', 400, 'In the Marvel films, starting with "Thor" in 2011, what is the name of Thor''s magic hammer, which only someone who is "worthy" can lift?',
   'Mjolnir',
   'في أفلام مارفل، بدءًا من فيلم "ثور" عام 2011، ما اسم مطرقة ثور السحرية التي لا يستطيع رفعها إلا من كان "جديرًا" بها؟',
   'ميولنير', '', '',
   'Stormbreaker', 'Gungnir', 'ستورمبريكر', 'جونجنير'),  -- 1209-19
  ('Science', 400, 'Which protein in our blood carries oxygen from the lungs to the rest of the body and gives blood its red colour?',
   'Haemoglobin (accept hemoglobin, Hb)',
   'ما البروتين الموجود في دمنا الذي ينقل الأكسجين من الرئتين إلى باقي الجسم ويمنح الدم لونه الأحمر؟',
   'الهيموجلوبين (يُقبل: خضاب الدم)', '', '',
   'Keratin', 'Collagen', 'الكيراتين', 'الكولاجين');  -- 1209-20

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_09_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_2_seed;
