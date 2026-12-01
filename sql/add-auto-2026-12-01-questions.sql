-- BrainRush: automatic top-up batch 2026-12-01
-- (question-bank-manager brief, AUTO BATCH 2026-12-01, dated 2026-12-01)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?) and the request
-- of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1201-01 to 1201-10.
--   AI 600 = Demis Hassabis (DeepMind co-founder, 2024 Nobel Prize in Chemistry).
--   Who Am I? 600 = James Dyson (text, home appliances, bagless vacuum cleaner).
--   Cartoons & Childhood 100 = Gotham City ("Batman: The Animated Series").
--   Flags 100 = Somalia (picture, img/questions/flag-somalia.svg).
--   Food & Drink 100 = Ketchup (Heinz, 1876).
--   Gen Z 200 = Skibidi Toilet (YouTube series, 2023).
--   History 200 = Hosni Mubarak (stepped down on 11 February 2011).
--   Landmarks 200 = Wembley Stadium (picture, img/questions/landmark-wembley-stadium.jpg).
--   Movies 200 = Gollum ("The Lord of the Rings" films, 2001 to 2003).
--   Technology 300 = Threads (Meta, July 2023).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-01-review.md.
--
-- Count per point value: 100 = 3, 200 = 4, 300 = 1, 600 = 2 (10).
-- Per category: AI 1, Who Am I? 1, Cartoons & Childhood 1, Flags 1, Food & Drink 1,
-- Gen Z 1, History 1, Landmarks 1, Movies 1, Technology 1.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-01-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-somalia.svg and img/questions/landmark-wembley-stadium.jpg
-- with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_01_seed;

CREATE TEMPORARY TABLE auto_2026_12_01_seed (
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

INSERT INTO auto_2026_12_01_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 600, 'Which co-founder of the AI lab DeepMind, a former child chess prodigy from London, shared the 2024 Nobel Prize in Chemistry for AI that predicts the shapes of proteins?',
   'Demis Hassabis (accept Hassabis, Sir Demis Hassabis)',
   'من هو الشريك المؤسس لمختبر الذكاء الاصطناعي DeepMind، وهو لاعب شطرنج موهوب منذ طفولته من لندن، الذي تقاسم جائزة نوبل في الكيمياء لعام 2024 عن ذكاء اصطناعي يتنبأ بأشكال البروتينات؟',
   'ديميس هاسابيس (يُقبل: هاسابيس)', '', '',
   'Mustafa Suleyman', 'Geoffrey Hinton', 'مصطفى سليمان', 'جيفري هينتون'),  -- 1201-01
  ('Who Am I?', 600, 'I am a British inventor. After building 5,127 prototypes, I launched my own bagless vacuum cleaner in 1993, and my company, which carries my name, went on to make bladeless fans and hair dryers. Who am I?',
   'James Dyson (accept Sir James Dyson, Dyson)',
   'أنا مخترع بريطاني. بعد أن صنعت 5127 نموذجًا تجريبيًا، أطلقت عام 1993 مكنستي الكهربائية الخاصة التي تعمل بلا كيس، ثم صنعت شركتي التي تحمل اسمي مراوح بلا شفرات ومجففات شعر. من أنا؟',
   'جيمس دايسون (يُقبل: السير جيمس دايسون، دايسون)', '', '',
   'Clive Sinclair', 'Trevor Baylis', 'كلايف سنكلير', 'تريفور بايليس'),  -- 1201-02
  ('Cartoons & Childhood', 100, 'In "Batman: The Animated Series" (1992) and the other Batman cartoons, which dark, crime-ridden city does Batman protect?',
   'Gotham City (accept Gotham)',
   'في مسلسل الرسوم المتحركة "Batman: The Animated Series" عام 1992 وغيره من كرتون باتمان، ما اسم المدينة المظلمة المليئة بالجريمة التي يحميها باتمان؟',
   'مدينة جوثام (يُقبل: جوثام)', '', '',
   'Metropolis', 'Central City', 'ميتروبوليس', 'سنترال سيتي'),  -- 1201-03
  ('Flags', 100, 'Which country does this flag belong to?',
   'Somalia',
   'إلى أي دولة ينتمي هذا العلم؟',
   'الصومال', 'img/questions/flag-somalia.svg', '',
   'Djibouti', 'Vietnam', 'جيبوتي', 'فيتنام'),  -- 1201-04
  ('Food & Drink', 100, 'Which thick red sauce, made mainly from tomatoes and sold by Heinz since 1876, is the classic dip for French fries?',
   'Ketchup (accept tomato ketchup, catsup)',
   'ما الصلصة الحمراء الكثيفة المصنوعة أساسًا من الطماطم، التي تبيعها شركة هاينز منذ عام 1876، وتُعد الصلصة الكلاسيكية لغمس البطاطس المقلية؟',
   'الكاتشب (يُقبل: كاتشب الطماطم)', '', '',
   'Barbecue sauce', 'Sweet chilli sauce', 'صلصة الباربكيو', 'صلصة الفلفل الحلو'),  -- 1201-05
  ('Gen Z', 200, 'Which viral YouTube animated series, started in 2023, shows singing human heads popping out of toilets and fighting an army of men with cameras for heads?',
   'Skibidi Toilet (accept Skibidi)',
   'ما اسم سلسلة الرسوم المتحركة التي انتشرت على يوتيوب منذ عام 2023، وفيها رؤوس بشرية تغني وهي تخرج من المراحيض وتحارب جيشًا من رجال رؤوسهم كاميرات؟',
   'سكيبيدي تويلت (يُقبل: سكيبيدي)', '', '',
   'The Amazing Digital Circus', 'Murder Drones', 'ذا أميزينج ديجيتال سيركس', 'ميردر درونز'),  -- 1201-06
  ('History', 200, 'Which Egyptian president stepped down on 11 February 2011, after 18 days of mass protests that began on 25 January, ending about 30 years in power?',
   'Hosni Mubarak (accept Mubarak, Mohamed Hosni Mubarak)',
   'أي رئيس مصري تنحّى عن الحكم في 11 فبراير 2011، بعد 18 يومًا من الاحتجاجات الشعبية التي بدأت في 25 يناير، منهيًا نحو 30 عامًا في السلطة؟',
   'محمد حسني مبارك (يُقبل: حسني مبارك، مبارك)', '', '',
   'Anwar Sadat', 'Gamal Abdel Nasser', 'محمد أنور السادات', 'جمال عبد الناصر'),  -- 1201-07
  ('Landmarks', 200, 'Which landmark is this?',
   'Wembley Stadium (accept Wembley, the new Wembley)',
   'ما هذا المعلم؟',
   'ملعب ويمبلي (يُقبل: ويمبلي)', 'img/questions/landmark-wembley-stadium.jpg', 'Photo: J Williams (Geograph), CC BY-SA 2.0, resized',
   'Old Trafford', 'The Emirates Stadium', 'ملعب أولد ترافورد', 'ملعب الإمارات'),  -- 1201-08
  ('Movies', 200, 'In "The Lord of the Rings" films (2001 to 2003), which pale, hunched creature lived for centuries in a cave under the Misty Mountains and calls the One Ring "my precious"?',
   'Gollum (accept Smeagol)',
   'في أفلام "سيد الخواتم" من 2001 إلى 2003، ما اسم المخلوق الشاحب المنحني الذي عاش قرونًا في كهف تحت الجبال الضبابية ويسمّي الخاتم الأوحد "my precious" أي "يا كنزي الثمين"؟',
   'جولوم (يُقبل: سميغول)', '', '',
   'Dobby', 'Yoda', 'دوبي', 'يودا'),  -- 1201-09
  ('Technology', 300, 'Which text-based social media app did Meta launch in July 2023 as a rival to Elon Musk''s X, passing 100 million sign-ups within five days?',
   'Threads (accept Threads by Meta)',
   'ما تطبيق التواصل الاجتماعي القائم على المنشورات النصية الذي أطلقته شركة ميتا في يوليو 2023 منافسًا لمنصة X التي يملكها إيلون ماسك، وتجاوز 100 مليون تسجيل خلال خمسة أيام؟',
   'ثريدز (Threads)', '', '',
   'Bluesky', 'Mastodon', 'بلوسكاي', 'ماستودون');  -- 1201-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_01_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_01_seed;
