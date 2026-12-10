-- BrainRush: automatic top-up batch 2026-12-10 (second batch of the day)
-- (question-bank-manager brief, AUTO BATCH 2026-12-10, branch auto-questions-2026-12-10-2, dated 2026-12-10)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards). IDs 1210-14 to 1210-23 (1210-01 to 1210-13 were used by the earlier
-- batch of the day, sql/add-auto-2026-12-10-questions.sql, which this file does not touch).
--   AI 500 = McDonald's (ended its AI drive-thru test with IBM in 2024).
--   AI 600 = TSMC (chipmaker founded by Morris Chang in 1987, replaced Mo Gawdat on 2026-12-10).
--   Food & Drink 600 = Buldak (Samyang fire noodles, recalled in Denmark 2024).
--   Technology 600 = Near Field Communication (NFC).
--   Flags 500 = Malaysia (picture, img/questions/flag-malaysia.svg).
--   Who Am I? 500 = Adi Dassler (Adidas founder, replaced Tim Berners-Lee on 2026-12-10).
--   Movies 600 = 456 (Squid Game, Seong Gi-hun's player number).
--   Landmarks 500 = United States Capitol (picture, img/questions/landmark-us-capitol.jpg).
--   Cartoons & Childhood 500 = Mr. Freeze.
--   Science 600 = Monkeypox (renamed mpox by the WHO in 2022, replaced Graphene, then Artemis, on 2026-12-10).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-10-2-review.md.
--
-- Count per point value: 500 = 4, 600 = 6 (10).
-- Per category: 2 in AI, 1 each in Food & Drink, Technology, Flags, Who Am I?, Movies,
-- Landmarks, Cartoons & Childhood and Science.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-10-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-malaysia.svg and img/questions/landmark-us-capitol.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_10_2_seed (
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

INSERT INTO auto_2026_12_10_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 500, 'In 2024, which fast-food giant switched off its AI drive-thru ordering test with IBM, after viral videos showed the AI getting customers'' orders wrong?',
   'McDonald''s (accept McDonalds)',
   'في عام 2024، أي سلسلة وجبات سريعة عملاقة أوقفت تجربتها لطلب الطعام من السيارة بالذكاء الاصطناعي مع شركة IBM، بعد أن انتشرت فيديوهات تُظهر الذكاء الاصطناعي وهو يخطئ في طلبات الزبائن؟',
   'ماكدونالدز', '', '',
   'Burger King', 'KFC', 'برجر كينج', 'كنتاكي'),  -- 1210-14
  ('AI', 600, 'Which chipmaker, founded in 1987 by Morris Chang, built the AI chips that companies such as Nvidia designed for the AI boom of the 2020s?',
   'TSMC (accept Taiwan Semiconductor Manufacturing Company, Taiwan Semiconductor)',
   'ما شركة تصنيع الرقائق، التي أسسها موريس تشانغ عام 1987، والتي صنعت رقائق الذكاء الاصطناعي التي صممتها شركات مثل إنفيديا خلال طفرة الذكاء الاصطناعي في عشرينيات القرن الحادي والعشرين؟',
   'تي إس إم سي (يُقبل: TSMC، شركة تايوان لصناعة أشباه الموصلات)', '', '',
   'Intel', 'Qualcomm', 'إنتل', 'كوالكوم'),  -- 1210-15
  ('Food & Drink', 600, 'Which extra-spicy Korean instant noodles went viral in YouTube "fire noodle challenges" and were recalled in Denmark in 2024 for being too hot?',
   'Buldak (accept Samyang, Samyang Buldak, Buldak ramen, fire noodles)',
   'ما نوع النودلز الكورية سريعة التحضير شديدة الحرارة، التي انتشرت في تحديات "نودلز النار" على يوتيوب، وسُحبت من الأسواق في الدنمارك عام 2024 لأنها حارة أكثر من اللازم؟',
   'بولداك (يُقبل: سام يانج، نودلز النار)', '', '',
   'Shin Ramyun', 'Jin Ramen', 'شين راميون', 'جين رامن'),  -- 1210-16
  ('Technology', 600, 'What does "NFC" stand for, the technology that lets you pay by tapping your phone or bank card on a card reader?',
   'Near Field Communication (accept near-field communication)',
   'ما معنى اختصار "NFC"، التقنية التي تتيح لك الدفع بمجرد تقريب هاتفك أو بطاقتك البنكية من جهاز الدفع؟',
   'الاتصال قريب المدى (Near Field Communication)', '', '',
   'Near Frequency Connection', 'Network Field Control', 'الاتصال قريب التردد', 'التحكم في مجال الشبكة'),  -- 1210-17
  ('Flags', 500, 'Which country does this flag belong to?',
   'Malaysia',
   'إلى أي دولة ينتمي هذا العلم؟',
   'ماليزيا', 'img/questions/flag-malaysia.svg', 'Flag: Wikimedia Commons, public domain',
   'Liberia', 'USA', 'ليبيريا', 'الولايات المتحدة الأمريكية'),  -- 1210-18
  ('Who Am I?', 500, 'I was a German shoemaker who pioneered modern sports shoes. After a bitter split with my brother, who set up a rival company in the same town, I named my own brand after my nickname and surname, and it became famous for its three stripes. Who am I?',
   'Adi Dassler (accept Adolf Dassler)',
   'كنت صانع أحذية ألمانيًا ورائدًا في صناعة الأحذية الرياضية الحديثة. بعد خلاف حاد مع أخي، الذي أسّس شركة أحذية منافسة في المدينة نفسها، سمّيت علامتي التجارية باسم يجمع اسم الدلع الخاص بي واسم عائلتي، واشتهرت بخطوطها الثلاثة. من أنا؟',
   'آدي داسلر (يُقبل: أدولف داسلر)', '', '',
   'Rudolf Dassler', 'Horst Dassler', 'رودولف داسلر', 'هورست داسلر'),  -- 1210-19
  ('Movies', 600, 'In the Netflix series "Squid Game" (2021), what player number is printed on the green tracksuit of the main character, Seong Gi-hun?',
   '456',
   'في مسلسل نتفليكس "لعبة الحبار" (Squid Game) عام 2021، ما رقم اللاعب المطبوع على البدلة الرياضية الخضراء للبطل سونغ جي-هون؟',
   '456', '', '',
   '001', '218', '001', '218'),  -- 1210-20
  ('Landmarks', 500, 'Which landmark is this?',
   'United States Capitol (accept Capitol, US Capitol, Congress building)',
   'ما هذا المعلم؟',
   'مبنى الكابيتول الأمريكي (يُقبل: الكابيتول، مبنى الكونغرس)', 'img/questions/landmark-us-capitol.jpg', 'Photo: Martin Falbisoner, CC BY-SA 3.0, resized',
   'Library of Congress', 'Lincoln Memorial', 'مكتبة الكونغرس', 'نصب لينكولن التذكاري'),  -- 1210-21
  ('Cartoons & Childhood', 500, 'Which Batman villain, a scientist who must live inside a chilled suit to stay alive, fires a cold ray that traps people in ice while he tries to save his sick wife Nora?',
   'Mr. Freeze (accept Mister Freeze, Victor Fries)',
   'من هو شرير باتمان، العالِم الذي يجب أن يعيش داخل بدلة مبرَّدة ليبقى على قيد الحياة، ويطلق شعاعًا باردًا يحبس الناس في الجليد، بينما يحاول إنقاذ زوجته المريضة نورا؟',
   'مستر فريز (يُقبل: فيكتور فرايز)', '', '',
   'Bane', 'Two-Face', 'بين', 'ذو الوجهين'),  -- 1210-22
  ('Science', 600, 'In 2022, the World Health Organization gave which viral disease the new name "mpox", saying its old name was stigmatising?',
   'Monkeypox (accept monkey pox)',
   'في عام 2022، أي مرض فيروسي أطلقت عليه منظمة الصحة العالمية اسمًا جديدًا هو "إم بوكس" (mpox)، قائلةً إن اسمه القديم يسبب الوصم؟',
   'جدري القرود', '', '',
   'Chickenpox', 'Cowpox', 'جدري الماء', 'جدري البقر');  -- 1210-23


INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_10_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_10_2_seed;
