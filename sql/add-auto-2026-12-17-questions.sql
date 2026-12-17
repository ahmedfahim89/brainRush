-- BrainRush: automatic top-up batch 2026-12-17
-- (question-bank-manager brief, AUTO BATCH 2026-12-17, dated 2026-12-17)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions, one in each of 10 categories. The target this run was 15 per category and
-- point value (the owner's decision of 2026-12-16). Written to the owner's standing
-- preference of 2026-11-11 (easier, mostly from 2000 onwards). IDs 1217-01 to 1217-10.
--   Flags 200 = Cameroon (picture, img/questions/flag-cameroon.svg), 1217-01.
--   AI 200 = Karaoke (Apple Music "Sing"), 1217-02.
--   Food & Drink 200 = Latte, 1217-03.
--   Movies 300 = Benedict Cumberbatch, 1217-04.
--   Landmarks 200 = Santorini (picture, img/questions/landmark-santorini.jpg), 1217-05.
--   Cartoons & Childhood 200 = Splinter, 1217-06.
--   Gen Z 200 = The dab, 1217-07.
--   Who Am I? 100 = Alfred Nobel, 1217-08.
--   History 200 = Concorde, 1217-09.
--   Technology 300 = BlackBerry, 1217-10.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-17-review.md.
--
-- Count per point value: 100 = 1, 200 = 7, 300 = 2.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-17-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-cameroon.svg and img/questions/landmark-santorini.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_17_seed;

CREATE TEMPORARY TABLE auto_2026_12_17_seed (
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

INSERT INTO auto_2026_12_17_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 200, 'Which country does this flag belong to?',
   'Cameroon',
   'إلى أي دولة ينتمي هذا العلم؟',
   'الكاميرون', 'img/questions/flag-cameroon.svg', 'Flag: Wikimedia Commons, public domain',
   'Senegal', 'Ghana', 'السنغال', 'غانا'),  -- 1217-01
  ('AI', 200, 'In 2022, Apple Music added a "Sing" mode that uses AI to turn down the singer''s voice in a song as it plays, so you can take over the vocals yourself. Which popular sing-along pastime is it made for?',
   'Karaoke',
   'في عام 2022، أضافت Apple Music وضع "Sing" الذي يستخدم الذكاء الاصطناعي لخفض صوت المغني في الأغنية أثناء تشغيلها، لتغني أنت بدلًا منه. لأي هواية غنائية شهيرة صُمم هذا الوضع؟',
   'الكاريوكي',
   '', '',
   'Lip-syncing', 'A cappella', 'الليب سينك', 'الأكابيلا'),  -- 1217-02
  ('Food & Drink', 200, 'Which coffee-shop drink, made of a shot of strong coffee topped with plenty of steamed milk, takes its name from the Italian word for "milk"?',
   'Latte (accept caffe latte, cafe latte)',
   'ما مشروب القهوة الشهير في المقاهي، المكوّن من جرعة من القهوة القوية تعلوها كمية كبيرة من الحليب المبخّر، والذي يعني اسمه "الحليب" باللغة الإيطالية؟',
   'اللاتيه (يُقبل: كافيه لاتيه)',
   '', '',
   'Mocha', 'Macchiato', 'الموكا', 'الماكياتو'),  -- 1217-03
  ('Movies', 300, 'Which British actor plays the sorcerer Stephen Strange in the Marvel films, starting with "Doctor Strange" (2016)?',
   'Benedict Cumberbatch (accept Cumberbatch)',
   'أي ممثل بريطاني يؤدي دور الساحر ستيفن سترينج في أفلام مارفل، بدءًا من فيلم "دكتور سترينج" (2016)؟',
   'بنديكت كمبرباتش (يُقبل: كمبرباتش)',
   '', '',
   'Tom Hiddleston', 'Benedict Wong', 'توم هيدلستون', 'بنديكت وونغ'),  -- 1217-04
  ('Landmarks', 200, 'Which landmark is this?',
   'Santorini (accept Oia, Thira, Thera)',
   'ما هذا المعلم؟',
   'سانتوريني (يُقبل: أويا، ثيرا)', 'img/questions/landmark-santorini.jpg', 'Giles Laurent / CC BY-SA 4.0, cropped',
   'Mykonos', 'Capri', 'ميكونوس', 'كابري'),  -- 1217-05
  ('Cartoons & Childhood', 200, 'In "Teenage Mutant Ninja Turtles", including the 2012 Nickelodeon series and the 2023 film "Mutant Mayhem", what is the name of the turtles'' wise martial arts teacher, who raised them as their father?',
   'Splinter (accept Master Splinter)',
   'في "سلاحف النينجا"، ومنها مسلسل نيكلوديون عام 2012 وفيلم "فوضى المتحولين" عام 2023، ما اسم المعلم الحكيم الذي علّم السلاحف فنون القتال وربّاها كأنه أبوها؟',
   'سبلنتر (يُقبل: المعلم سبلنتر)', '', '',
   'Shredder', 'Shifu', 'شريدر', 'شيفو'),  -- 1217-06
  ('Gen Z', 200, 'Which dance move, where you drop your head into the bend of one elbow while stretching the other arm out straight, became a worldwide craze in 2015 and 2016, with footballers like Paul Pogba doing it after goals?',
   'The dab (accept dab, dabbing)',
   'ما حركة الرقص التي تُخفض فيها رأسك داخل ثنية أحد المرفقين وتمد الذراع الأخرى مستقيمة، وانتشرت حول العالم في 2015 و2016، وكان لاعبو كرة القدم مثل بول بوغبا يؤدونها بعد تسجيل الأهداف؟',
   'رقصة الداب (يُقبل: الداب، الدابينغ)', '', '',
   'The floss', 'The Nae Nae', 'رقصة الفلوس', 'رقصة الناي ناي'),  -- 1217-07
  ('Who Am I?', 100, 'I was a Swedish chemist and engineer. In 1867 I patented dynamite, and in my will I left most of my fortune to set up famous yearly prizes that carry my name. Who am I?',
   'Alfred Nobel (accept Nobel)',
   'كنت كيميائيًا ومهندسًا سويديًا. سجّلت براءة اختراع الديناميت عام 1867، وفي وصيتي تركت معظم ثروتي لإنشاء جوائز سنوية شهيرة تحمل اسمي. من أنا؟',
   'ألفريد نوبل (يُقبل: نوبل)', '', '',
   'Anders Celsius', 'Carl Linnaeus', 'أندرس سيلسيوس', 'كارل لينيوس'),  -- 1217-08
  ('History', 200, 'In 2003, British Airways and Air France retired which famous passenger jet, which could fly from London to New York in about three and a half hours?',
   'Concorde (accept the Concorde)',
   'في عام 2003، أوقفت الخطوط الجوية البريطانية والخطوط الجوية الفرنسية عن الخدمة أي طائرة ركاب شهيرة كانت تطير من لندن إلى نيويورك في نحو ثلاث ساعات ونصف؟',
   'الكونكورد (يُقبل: كونكورد)', '', '',
   'Boeing 747', 'Airbus A380', 'بوينغ 747', 'إيرباص A380'),  -- 1217-09
  ('Technology', 300, 'Which phone brand, hugely popular in the late 2000s with business people and teenagers alike, was famous for its small built-in keyboard and its own PIN-based messaging service?',
   'BlackBerry (accept Research In Motion, RIM)',
   'أي علامة هواتف، كانت تحظى بشعبية هائلة في أواخر العقد الأول من الألفية بين رجال الأعمال والمراهقين على حد سواء، اشتهرت بلوحة مفاتيحها الصغيرة المدمجة وبخدمة الرسائل الخاصة بها التي تعمل برمز PIN؟',
   'بلاك بيري (يُقبل: ريسيرش إن موشن، RIM)', '', '',
   'Nokia', 'Motorola', 'نوكيا', 'موتورولا');  -- 1217-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_17_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_17_seed;
