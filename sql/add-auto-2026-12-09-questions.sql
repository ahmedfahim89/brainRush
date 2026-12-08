-- BrainRush: automatic top-up batch 2026-12-09
-- (question-bank-manager brief, AUTO BATCH 2026-12-09, dated 2026-12-09)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?) and the request
-- of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1209-01 to 1209-10.
--   AI 100 = A seatbelt (roadside AI cameras that spot phone use and no seatbelt).
--   Cartoons & Childhood 100 = Johnny Bravo (Cartoon Network).
--   Flags 100 = Georgia (picture, img/questions/flag-georgia.svg).
--   Food & Drink 100 = Lava cake.
--   Landmarks 100 = The Dome of the Rock (picture, img/questions/landmark-dome-of-the-rock.jpg).
--   Who Am I? 100 = Louis Braille (text, pioneer of reading for blind people).
--   Gen Z 200 = Discord.
--   History 200 = Saddam Hussein (captured December 2003).
--   Movies 200 = Deadpool.
--   Science 300 = Hibernation.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-09-review.md.
--
-- Count per point value: 100 = 6, 200 = 3, 300 = 1 (10).
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Landmarks,
-- Who Am I?, Gen Z, History, Movies and Science.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-09-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-georgia.svg and img/questions/landmark-dome-of-the-rock.jpg
-- with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_seed;

CREATE TEMPORARY TABLE auto_2026_12_09_seed (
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

INSERT INTO auto_2026_12_09_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 100, 'Some new roadside AI cameras can look inside passing cars and spot drivers who are using a phone or not wearing what?',
   'A seatbelt (accept seat belt)',
   'بعض كاميرات الطرق الجديدة التي تعمل بالذكاء الاصطناعي تستطيع أن ترى داخل السيارات المارّة وتكشف السائقين الذين يستخدمون الهاتف أو لا يرتدون ماذا؟',
   'حزام الأمان', '', '',
   'A helmet', 'A face mask', 'خوذة', 'كمامة'),  -- 1209-01
  ('Cartoons & Childhood', 100, 'Which Cartoon Network hero, a muscle-bound show-off with a tall blond quiff and dark sunglasses, keeps trying to charm women and is always turned down?',
   'Johnny Bravo',
   'من هو بطل كرتون نتورك المغرور مفتول العضلات، صاحب الشعر الأشقر المرفوع والنظارة الشمسية السوداء، الذي يحاول دائمًا التودد إلى الفتيات فيُرفض في كل مرة؟',
   'جوني برافو', '', '',
   'Johnny Test', 'Samurai Jack', 'جوني تست', 'ساموراي جاك'),  -- 1209-02
  ('Flags', 100, 'Which country does this flag belong to?',
   'Georgia',
   'إلى أي دولة ينتمي هذا العلم؟',
   'جورجيا', 'img/questions/flag-georgia.svg', '',
   'Malta', 'Switzerland', 'مالطا', 'سويسرا'),  -- 1209-03
  ('Food & Drink', 100, 'Which warm chocolate dessert is baked so that its middle stays runny, and hot melted chocolate flows out when you cut into it?',
   'Lava cake (accept molten chocolate cake, chocolate fondant, volcano cake)',
   'ما حلوى الشوكولاتة الدافئة التي تُخبز بحيث يبقى قلبها سائلًا، فتسيل منها الشوكولاتة الساخنة الذائبة عندما تقطعها؟',
   'كيكة اللافا (يُقبل: كيك الشوكولاتة الذائبة، فوندان الشوكولاتة)', '', '',
   'Brownie', 'Black Forest cake', 'براونيز', 'كيكة الغابة السوداء'),  -- 1209-04
  ('Landmarks', 100, 'Which landmark is this?',
   'The Dome of the Rock (accept Qubbat al-Sakhra, Al-Aqsa, al-Haram al-Sharif)',
   'ما هذا المعلم؟',
   'قبة الصخرة (يُقبل: المسجد الأقصى، الحرم القدسي الشريف)', 'img/questions/landmark-dome-of-the-rock.jpg', 'Photo: Berthold Werner, public domain, resized',
   'The Umayyad Mosque', 'The Blue Mosque', 'المسجد الأموي', 'المسجد الأزرق'),  -- 1209-05
  ('Who Am I?', 100, 'I was a French boy who lost my sight in an accident when I was small. As a teenager I invented a way to read and write with raised dots that blind people around the world still use, and it carries my name. Who am I?',
   'Louis Braille (accept Braille)',
   'كنت صبيًا فرنسيًا فقدت بصري في حادث وأنا صغير. وفي سن المراهقة اخترعت طريقة للقراءة والكتابة بنقاط بارزة ما زال المكفوفون حول العالم يستخدمونها، وهي تحمل اسمي. من أنا؟',
   'لويس برايل (يُقبل: برايل)', '', '',
   'Charles Barbier', 'Valentin Hauy', 'شارل باربييه', 'فالنتين هاوي'),  -- 1209-06
  ('Gen Z', 200, 'Which chat app, launched in 2015 and loved by gamers, lets friends hang out in text and voice channels inside groups called "servers"?',
   'Discord',
   'ما تطبيق الدردشة الذي أُطلق عام 2015 ويحبه اللاعبون، ويتيح للأصدقاء التجمع في قنوات نصية وصوتية داخل مجموعات تُسمى "سيرفرات"؟',
   'ديسكورد', '', '',
   'Telegram', 'Slack', 'تيليجرام', 'سلاك'),  -- 1209-07
  ('History', 200, 'Which ousted leader was captured by US troops in December 2003, hiding in a small hole in the ground on a farm near his hometown of Tikrit?',
   'Saddam Hussein (accept Saddam)',
   'أي زعيم مخلوع قبضت عليه القوات الأمريكية في ديسمبر 2003 وهو مختبئ في حفرة صغيرة تحت الأرض في مزرعة قرب مسقط رأسه تكريت؟',
   'صدام حسين (يُقبل: صدام)', '', '',
   'Muammar Gaddafi', 'Ali Abdullah Saleh', 'معمر القذافي', 'علي عبد الله صالح'),  -- 1209-08
  ('Movies', 200, 'Which wisecracking Marvel antihero in a red suit, played by Ryan Reynolds in a 2016 film and its sequels, keeps talking straight to the audience?',
   'Deadpool (accept Wade Wilson)',
   'من هو البطل المضاد الساخر من مارفل، صاحب البدلة الحمراء، الذي جسّده رايان رينولدز في فيلم عام 2016 وأجزائه التالية، ويتحدث دائمًا مباشرة إلى الجمهور؟',
   'ديدبول (يُقبل: وايد ويلسون)', '', '',
   'Ant-Man', 'Star-Lord', 'أنت مان', 'ستار لورد'),  -- 1209-09
  ('Science', 300, 'What do we call the long, deep, sleep-like state that animals such as hedgehogs, bats and dormice go into to survive the winter?',
   'Hibernation (accept winter sleep)',
   'ماذا نسمي الحالة الطويلة العميقة الشبيهة بالنوم التي تدخلها حيوانات مثل القنافذ والخفافيش وفئران الزغبة لتنجو من الشتاء؟',
   'السُّبات الشتوي (يُقبل: البيات الشتوي)', '', '',
   'Migration', 'Moulting', 'الهجرة', 'الانسلاخ');  -- 1209-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_09_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_09_seed;
