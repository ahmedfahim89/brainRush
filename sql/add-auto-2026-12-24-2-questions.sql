-- BrainRush: automatic top-up batch 2026-12-24, second run
-- (question-bank-manager brief, AUTO BATCH 2026-12-24 "-2")
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target is 15 per category and point value (the owner's decision of
-- 2026-12-16). Written to the owner's standing preference of 2026-11-11 (easier,
-- mostly from 2000 onwards). IDs 1224-12 to 1224-22
-- without 1224-19 (removed by the owner on 2026-12-24, replaced by 1224-22).
--   Flags 300 = Vatican City (picture, img/questions/flag-vatican-city.svg), 1224-12.
--   Technology 200 = Airplane mode, 1224-13.
--   AI 300 = Hum it, 1224-14.
--   Gen Z 300 = Red flags, 1224-15.
--   Landmarks 300 = Step Pyramid of Djoser (picture, img/questions/landmark-step-pyramid-djoser.jpg), 1224-16.
--   Cartoons & Childhood 300 = Puss in Boots, 1224-17.
--   History 300 = A cave, 1224-18.
--   Who Am I? 200 = Tony Hawk, 1224-22.
--   Food & Drink 300 = Cotton candy, 1224-20.
--   Science 200 = DNA, 1224-21.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-24-2-review.md.
--
-- Count per point value: 200 = 3, 300 = 7.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Science, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-24-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-vatican-city.svg and img/questions/landmark-step-pyramid-djoser.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_24_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_24_2_seed (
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

INSERT INTO auto_2026_12_24_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Flags', 300, 'Which country does this flag belong to?',
   'Vatican City (accept the Vatican, Vatican City State, the Holy See)',
   'إلى أي دولة ينتمي هذا العلم؟',
   'الفاتيكان (يُقبل: مدينة الفاتيكان، دولة الفاتيكان، الكرسي الرسولي)', 'img/questions/flag-vatican-city.svg', 'Flag: Wikimedia Commons, public domain',
   'San Marino', 'Andorra', 'سان مارينو', 'أندورا'),  -- 1224-12
  ('Technology', 200, 'Which phone setting, meant for travellers, cuts off your mobile calls, texts and data all at once?',
   'Airplane mode (accept flight mode, aeroplane mode, plane mode)',
   'ما الإعداد الموجود في الهاتف والمخصص أصلًا للمسافرين، الذي يوقف المكالمات والرسائل النصية وبيانات المحمول كلها دفعة واحدة؟',
   'وضع الطيران (يُقبل: وضع الطائرة، Airplane mode)', '', '',
   'Data roaming', 'Do Not Disturb', 'تجوال البيانات', 'عدم الإزعاج'),  -- 1224-13
  ('AI', 300, 'Is a tune stuck in your head, but you don''t know the words? In 2020, Google launched an AI search that can name the song. What do you do with the tune for 10 to 15 seconds, so that your phone can recognise it?',
   'Hum it (accept humming, sing it, whistle it)',
   'هل علق لحن في رأسك ولا تعرف كلمات الأغنية؟ في عام 2020 أطلقت جوجل بحثًا بالذكاء الاصطناعي يمكنه معرفة اسمها. ماذا تفعل باللحن لمدة 10 إلى 15 ثانية حتى يتعرف عليه هاتفك؟',
   'تدندنه (يُقبل: الدندنة، الهمهمة، تغنيه، تصفّره)', '', '',
   'Clap it', 'Tap it', 'تصفّق إيقاعه', 'تنقر إيقاعه'),  -- 1224-14
  ('Gen Z', 300, 'Your new date is rude to the waiter and keeps asking to check your phone. In social media slang, which two-word name, starting with a colour, is given to warning signs like these?',
   'Red flags (accept red flag)',
   'شخص تعرفت عليه حديثًا يعامل النادل بوقاحة ويطلب دائمًا أن يفتش هاتفك. بلغة السوشيال ميديا، ما الاسم المكوّن من كلمتين، وفيه اسم لون، الذي يُطلق على علامات التحذير هذه؟',
   'ريد فلاج (يُقبل: Red flags، العلامات الحمراء، الأعلام الحمراء)', '', '',
   'Green flags', 'Beige flags', 'جرين فلاج', 'بيج فلاج'),  -- 1224-15
  ('Landmarks', 300, 'Which landmark is this?',
   'The Step Pyramid of Djoser (accept the Step Pyramid, the Pyramid of Djoser or Zoser, the Saqqara Pyramid)',
   'ما هذا المعلم؟',
   'هرم زوسر المدرج (يُقبل: الهرم المدرج، هرم زوسر، هرم سقارة)', 'img/questions/landmark-step-pyramid-djoser.jpg', 'Photo: Gary Todd, CC0, resized',
   'The Bent Pyramid', 'The Red Pyramid', 'الهرم المنحني', 'الهرم الأحمر'),  -- 1224-16
  ('Cartoons & Childhood', 300, 'Which cartoon cat, a sword-fighting hero with a hat and a Spanish accent, wins people over with his huge, pleading eyes, and got his own film in 2011?',
   'Puss in Boots (accept Puss)',
   'ما اسم القط الكرتوني الذي يبارز بالسيف ويرتدي قبعة ويتكلم بلكنة إسبانية، ويكسب تعاطف الناس بعينيه الكبيرتين المتوسلتين، وصار له فيلم خاص به عام 2011؟',
   'القط ذو الحذاء (يُقبل: القط أبو جزمة، القط ذو الجزمة، بوس إن بوتس)', '', '',
   'Garfield', 'The Cat in the Hat', 'غارفيلد', 'القط ذو القبعة'),  -- 1224-17
  ('History', 300, 'In 2018, the world watched as divers rescued 12 boys from a Thai football team and their coach, after floodwater had trapped them for more than two weeks inside what?',
   'A cave (accept caves, the Tham Luang cave)',
   'في عام 2018، تابع العالم غواصين ينقذون 12 صبيًا من فريق كرة قدم تايلاندي ومدربهم، بعد أن حاصرتهم مياه الفيضان أكثر من أسبوعين داخل ماذا؟',
   'داخل كهف (يُقبل: كهف، مغارة، كهف ثام لوانغ)', '', '',
   'A mine', 'A tunnel', 'داخل منجم', 'داخل نفق'),  -- 1224-18
  ('Who Am I?', 200, 'I am an American pioneer of skateboarding. In 1999 I landed the "900", spinning two and a half times in the air on my board, and a hit video game series that began on the PlayStation carries my name. Who am I?',
   'Tony Hawk (accept Hawk)',
   'أنا رائد أمريكي في رياضة التزلج على اللوح (السكيت بورد). في عام 1999 نفذت حركة "900"، إذ درت بلوحي في الهواء دورتين ونصفًا، وتحمل اسمي سلسلة ألعاب فيديو ناجحة بدأت على البلايستيشن. من أنا؟',
   'توني هوك (يُقبل: هوك)', '', '',
   'Shaun White', 'Rodney Mullen', 'شون وايت', 'رودني مولن'),  -- 1224-22
  ('Food & Drink', 300, 'Which fluffy, often pink treat, sold at fairs and funfairs, is made by melting sugar and spinning it into very fine threads, in a machine that a dentist helped to invent?',
   'Cotton candy (accept candy floss, fairy floss)',
   'ما الحلوى الهشة، الوردية غالبًا، التي تُباع في الملاهي والموالد، وتُصنع من سكر مذاب يتحول إلى خيوط رفيعة جدًا، في آلة شارك في اختراعها طبيب أسنان؟',
   'غزل البنات (يُقبل: شعر البنات، حلوى القطن)', '', '',
   'Marshmallow', 'Nougat', 'المارشميلو', 'النوجا'),  -- 1224-20
  ('Science', 200, 'Which molecule, shaped like a twisted ladder, carries the genes you inherit from your parents, and can be tested from a little saliva to show where your ancestors may have come from?',
   'DNA (accept deoxyribonucleic acid)',
   'ما الجزيء الذي يشبه سلمًا ملتويًا، ويحمل الجينات التي ترثها من والديك، ويمكن تحليله من عينة لعاب صغيرة لمعرفة المكان الذي ربما جاء منه أجدادك؟',
   'دي إن إيه (يُقبل: DNA، الحمض النووي، الحمض النووي الريبوزي منقوص الأكسجين)', '', '',
   'RNA', 'ATP', 'آر إن إيه', 'إيه تي بي');  -- 1224-21

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_24_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_24_2_seed;
