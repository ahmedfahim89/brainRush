-- BrainRush: automatic top-up batch 2026-12-03
-- (question-bank-manager brief, AUTO BATCH 2026-12-03, dated 2026-12-03)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?) and the request
-- of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1203-01 to 1203-10.
--   AI 100 = Autocorrect (AI language model on iPhone keyboards since 2023).
--   Who Am I? 100 = Walt Disney (text, animation, Mickey Mouse and Disneyland).
--   Cartoons & Childhood 200 = Aang (Nickelodeon, "Avatar: The Last Airbender", 2005).
--   Flags 200 = Austria (picture, img/questions/flag-austria.svg).
--   Food & Drink 300 = Shakshuka.
--   Gen Z 300 = Clash of Clans (Supercell, 2012).
--   Landmarks 300 = The Forbidden City (picture, img/questions/landmark-forbidden-city.jpg).
--   Technology 400 = Universal Serial Bus (what "USB" stands for).
--   History 500 = Ever Given (blocked the Suez Canal, March 2021).
--   Movies 500 = Chris Hemsworth (Thor in the Marvel films from 2011).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-03-review.md.
--
-- Count per point value: 100 = 2, 200 = 2, 300 = 3, 400 = 1, 500 = 2 (10).
-- Per category: AI 1, Who Am I? 1, Cartoons & Childhood 1, Flags 1, Food & Drink 1,
-- Gen Z 1, History 1, Landmarks 1, Movies 1, Technology 1.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-03-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-austria.svg and img/questions/landmark-forbidden-city.jpg
-- with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_03_seed;

CREATE TEMPORARY TABLE auto_2026_12_03_seed (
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

INSERT INTO auto_2026_12_03_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 100, 'Which phone keyboard feature fixes your spelling mistakes as you type, and on iPhones since 2023 uses an AI language model, though it still sometimes changes a word you did not mean to change?',
   'Autocorrect (accept auto-correct, autocorrection)',
   'ما ميزة لوحة مفاتيح الهاتف التي تصلح أخطاءك الإملائية أثناء الكتابة، وتعتمد في هواتف آيفون منذ عام 2023 على نموذج لغوي بالذكاء الاصطناعي، لكنها أحيانًا تغيّر كلمة لم تكن تقصد تغييرها؟',
   'التصحيح التلقائي (Autocorrect)', '', '',
   'Predictive text', 'Live Text', 'النص التنبؤي', 'النص المباشر'),  -- 1203-01
  ('Who Am I?', 100, 'I was an American animation pioneer. In 1928 I co-created a famous cartoon mouse and was the first to give him his voice, and in 1955 I opened my first theme park, in California. Who am I?',
   'Walt Disney (accept Disney, Walter Elias Disney)',
   'كنت رائدًا أمريكيًا في فن الرسوم المتحركة. في عام 1928 شاركت في ابتكار فأر كرتوني شهير وكنت أول من أدّى صوته، وفي عام 1955 افتتحت أول مدينة ملاهٍ لي في ولاية كاليفورنيا. من أنا؟',
   'والت ديزني (يُقبل: ديزني)', '', '',
   'Jim Henson', 'Stan Lee', 'جيم هينسون', 'ستان لي'),  -- 1203-02
  ('Cartoons & Childhood', 200, 'In the Nickelodeon cartoon "Avatar: The Last Airbender" (2005), what is the name of the young monk with blue arrow tattoos, the last airbender, who must master all four elements?',
   'Aang (accept Avatar Aang)',
   'في مسلسل الرسوم المتحركة "أفاتار: آخر مسخّري الهواء" على قناة نيكلوديون عام 2005، ما اسم الراهب الصغير صاحب الوشم الأزرق على شكل سهم، آخر مسخّري الهواء، الذي يجب أن يتقن العناصر الأربعة؟',
   'آنج (Aang)', '', '',
   'Zuko', 'Sokka', 'زوكو', 'سوكا'),  -- 1203-03
  ('Flags', 200, 'Which country does this flag belong to?',
   'Austria',
   'إلى أي دولة ينتمي هذا العلم؟',
   'النمسا', 'img/questions/flag-austria.svg', '',
   'Latvia', 'Peru', 'لاتفيا', 'بيرو'),  -- 1203-04
  ('Food & Drink', 300, 'Which breakfast dish, popular across North Africa and the Middle East, is made of eggs poached in a spicy sauce of tomatoes, peppers and onions, and is often served in the pan?',
   'Shakshuka (accept shakshouka, chakchouka)',
   'ما طبق الإفطار المنتشر في شمال أفريقيا والشرق الأوسط، المكوّن من بيض مطهو داخل صلصة حارة من الطماطم والفلفل والبصل، ويُقدَّم غالبًا في المقلاة نفسها؟',
   'الشكشوكة', '', '',
   'Eggs Benedict', 'Huevos rancheros', 'بيض بنديكت', 'أويبوس رانشيروس'),  -- 1203-05
  ('Gen Z', 300, 'Which mobile strategy game by the Finnish company Supercell, released in 2012, has players build a village and raid other players with troops such as Barbarians and Archers?',
   'Clash of Clans',
   'ما لعبة الاستراتيجية على الهاتف من شركة سوبرسيل الفنلندية، التي صدرت عام 2012، ويبني فيها اللاعبون قرية ويهاجمون قرى لاعبين آخرين بجنود مثل البرابرة والرماة؟',
   'كلاش أوف كلانس (Clash of Clans)', '', '',
   'Clash Royale', 'Boom Beach', 'كلاش رويال', 'بوم بيتش'),  -- 1203-06
  ('Landmarks', 300, 'Which landmark is this?',
   'The Forbidden City (accept the Palace Museum, the Hall of Supreme Harmony)',
   'ما هذا المعلم؟',
   'المدينة المحرمة (يُقبل: متحف القصر، قاعة الانسجام الأعظم)', 'img/questions/landmark-forbidden-city.jpg', 'Photo: Perry Li, CC BY-SA 2.0, resized',
   'The Summer Palace', 'Gyeongbokgung Palace', 'القصر الصيفي', 'قصر كيونغبوكغونغ'),  -- 1203-07
  ('Technology', 400, 'What does "USB" stand for, as in a USB cable or a USB flash drive?',
   'Universal Serial Bus',
   'ما معنى اختصار "USB"، كما في كابل USB أو فلاشة USB؟',
   'الناقل التسلسلي العام (Universal Serial Bus)', '', '',
   'Universal System Bus', 'Unified Serial Bus', 'ناقل النظام العام', 'الناقل التسلسلي الموحد'),  -- 1203-08
  ('History', 500, 'In March 2021, which giant container ship got stuck sideways for six days in the canal that links the Mediterranean and the Red Sea, holding up hundreds of other ships?',
   'Ever Given (accept the Ever Given)',
   'في مارس 2021، ما اسم سفينة الحاويات العملاقة التي علقت بالعرض لمدة ستة أيام في القناة التي تربط البحر المتوسط بالبحر الأحمر، فعطّلت مئات السفن الأخرى؟',
   'إيفر جيفن (Ever Given)', '', '',
   'Ever Forward', 'Maersk Alabama', 'إيفر فوروارد', 'ميرسك ألاباما'),  -- 1203-09
  ('Movies', 500, 'Which actor plays Thor, the hammer-wielding god of thunder, in the Marvel films, starting with "Thor" in 2011?',
   'Chris Hemsworth (accept Hemsworth)',
   'من الممثل الذي يؤدي دور ثور، إله الرعد صاحب المطرقة، في أفلام مارفل بدءًا من فيلم "Thor" عام 2011؟',
   'كريس هيمسوورث (يُقبل: هيمسوورث)', '', '',
   'Chris Evans', 'Chris Pratt', 'كريس إيفانز', 'كريس برات');  -- 1203-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_03_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_03_seed;
