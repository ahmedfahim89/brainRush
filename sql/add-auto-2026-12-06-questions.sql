-- BrainRush: automatic top-up batch 2026-12-06
-- (question-bank-manager brief, AUTO BATCH 2026-12-06, dated 2026-12-06)
--
-- Adds 10 questions to existing categories (no new category): 7 text and 3 picture
-- questions. Written to the owner's standing preference of 2026-11-11 (easier, mostly
-- from 2000 onwards), the request of 2026-11-25 (pioneers in Who Am I?, photos allowed)
-- and the request of 2026-11-26 (Cartoons & Childhood beyond Pixar). IDs 1206-01 to 1206-10.
--   Who Am I? 300 = Elon Musk (picture, img/questions/person-elon-musk.jpg).
--   Who Am I? 400 = Al-Khwarizmi (text, the word "algebra" comes from his book).
--   Cartoons & Childhood 400 = Alfred (Bruce Wayne's butler in the Batman cartoons).
--   Cartoons & Childhood 500 = Sherlock Holmes ("Detective Conan" takes his name from Conan Doyle).
--   Flags 400 = Panama (picture, img/questions/flag-panama.svg).
--   AI 500 = A black box (AI whose decisions cannot be explained).
--   Food & Drink 500 = Wagyu.
--   Landmarks 500 = Jewel Changi Airport (picture, img/questions/landmark-jewel-changi.jpg).
--   Science 600 = Gravitational waves (first detected by LIGO in 2015).
--   Technology 600 = Y2K (the Year 2000 computer problem).
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-06-review.md.
--
-- Count per point value: 300 = 1, 400 = 3, 500 = 4, 600 = 2 (10).
-- Per category: Who Am I? 2, Cartoons & Childhood 2, Flags 1, AI 1, Food & Drink 1,
-- Landmarks 1, Science 1, Technology 1.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-06-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/person-elon-musk.jpg, img/questions/flag-panama.svg and
-- img/questions/landmark-jewel-changi.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_06_seed;

CREATE TEMPORARY TABLE auto_2026_12_06_seed (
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

INSERT INTO auto_2026_12_06_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Who Am I?', 300, 'Who is this pioneer of private space flight?',
   'Elon Musk (accept Musk)',
   'من هو رائد رحلات الفضاء الخاصة هذا؟',
   'إيلون ماسك (يُقبل: ماسك)', 'img/questions/person-elon-musk.jpg', 'Photo: Debbie Rowe / Royal Society, CC BY-SA 4.0, resized',
   'Jeff Bezos', 'Richard Branson', 'جيف بيزوس', 'ريتشارد برانسون'),  -- 1206-01
  ('Who Am I?', 400, 'I was a pioneer of mathematics at the House of Wisdom in 9th-century Baghdad. The word "algebra" comes from "al-jabr" in the title of my famous book on solving equations. Who am I?',
   'Al-Khwarizmi (accept Muhammad ibn Musa al-Khwarizmi, Khwarizmi)',
   'كنت رائدًا في الرياضيات في بيت الحكمة ببغداد في القرن التاسع الميلادي. كلمة "algebra" في اللغات الأوروبية مأخوذة من كلمة "الجبر" في عنوان كتابي الشهير في حل المعادلات. من أنا؟',
   'الخوارزمي (يُقبل: محمد بن موسى الخوارزمي)', '', '',
   'Omar Khayyam', 'Ibn al-Haytham', 'عمر الخيام', 'ابن الهيثم'),  -- 1206-02
  ('Cartoons & Childhood', 400, 'In Batman cartoons such as "Batman: The Animated Series" (1992) and "The Batman" (2004), what is the first name of Bruce Wayne''s loyal butler, who raised him and helps him in the Batcave?',
   'Alfred (accept Alfred Pennyworth)',
   'في رسوم باتمان المتحركة مثل "باتمان: المسلسل المتحرك" (1992) و"ذا باتمان" (2004)، ما الاسم الأول لكبير خدم بروس واين المخلص الذي ربّاه ويساعده في كهف الوطواط؟',
   'ألفريد (يُقبل: ألفريد بينيوورث)', '', '',
   'Lucius', 'Jarvis', 'لوشيوس', 'جارفيس'),  -- 1206-03
  ('Cartoons & Childhood', 500, 'In the anime "Detective Conan", the shrunken boy detective takes his new first name from the author of his favourite detective stories. Which famous fictional detective did that author create?',
   'Sherlock Holmes (accept Holmes)',
   'في أنمي "المحقق كونان"، يأخذ المحقق الصغير الذي تقلّص جسمه اسمه الأول الجديد من مؤلف قصصه البوليسية المفضلة. ما المحقق الخيالي الشهير الذي ابتكره ذلك المؤلف؟',
   'شيرلوك هولمز (يُقبل: هولمز)', '', '',
   'Hercule Poirot', 'Miss Marple', 'هيركيول بوارو', 'الآنسة ماربل'),  -- 1206-04
  ('Flags', 400, 'Which country does this flag belong to?',
   'Panama',
   'إلى أي دولة ينتمي هذا العلم؟',
   'بنما', 'img/questions/flag-panama.svg', '',
   'Dominican Republic', 'Costa Rica', 'جمهورية الدومينيكان', 'كوستاريكا'),  -- 1206-05
  ('AI', 500, 'When even the people who built an AI system cannot see or explain how it reached a decision, because you only see what goes in and what comes out, what two-word term is used to describe that AI?',
   'A black box (accept black box AI, the black box problem)',
   'عندما لا يستطيع حتى من صنعوا نظام ذكاء اصطناعي رؤية أو شرح كيف وصل إلى قراره، لأنك لا ترى إلا ما يدخل إليه وما يخرج منه، ما المصطلح المكوَّن من كلمتين الذي يوصف به هذا الذكاء الاصطناعي؟',
   'الصندوق الأسود (يُقبل: مشكلة الصندوق الأسود)', '', '',
   'A blind spot', 'A grey area', 'النقطة العمياء', 'المنطقة الرمادية'),  -- 1206-06
  ('Food & Drink', 500, 'Which Japanese word, used for beef famous for its heavy white fat marbling and very high steak prices, literally means "Japanese cow"?',
   'Wagyu (accept Wagyu beef)',
   'ما الكلمة اليابانية التي تُطلق على لحم بقري شهير بعروق الدهن البيضاء الكثيفة وأسعار شرائحه المرتفعة جدًا، ومعناها الحرفي "البقرة اليابانية"؟',
   'واغيو (Wagyu)', '', '',
   'Sukiyaki', 'Teppanyaki', 'سوكيياكي', 'تيبانياكي'),  -- 1206-07
  ('Landmarks', 500, 'Which landmark is this?',
   'Jewel Changi Airport (accept Jewel, the Rain Vortex, Changi Airport)',
   'ما هذا المعلم؟',
   'جويل مطار شانغي (يُقبل: جويل، دوامة المطر، مطار شانغي)', 'img/questions/landmark-jewel-changi.jpg', 'Photo: Bennv3771, CC BY-SA 4.0, resized',
   'Gardens by the Bay', 'Marina Bay Sands', 'حدائق الخليج', 'مارينا باي ساندز'),  -- 1206-08
  ('Science', 600, 'In 2015, the LIGO detectors made the first direct detection of tiny ripples in space and time, set off by two black holes merging. What are these ripples called?',
   'Gravitational waves',
   'في عام 2015، رصدت كواشف ليغو لأول مرة بشكل مباشر تموجات دقيقة في نسيج الزمان والمكان نتجت عن اندماج ثقبين أسودين. ماذا تُسمى هذه التموجات؟',
   'موجات الجاذبية (يُقبل: الأمواج الثقالية)', '', '',
   'Radio waves', 'Shock waves', 'موجات الراديو', 'موجات الصدمة'),  -- 1206-09
  ('Technology', 600, 'What nickname was given to the computer problem feared at the end of 1999, because old software stored years with only two digits and might read 2000 as 1900?',
   'Y2K (accept the millennium bug, the Year 2000 problem, the Y2K bug)',
   'ما الاسم المختصر الذي أُطلق على مشكلة الحواسيب التي أثارت القلق في نهاية عام 1999، لأن البرامج القديمة كانت تخزّن السنة برقمين فقط وقد تقرأ عام 2000 على أنه 1900؟',
   'واي تو كي (Y2K، يُقبل: مشكلة عام 2000، علة الألفية)', '', '',
   'Melissa', 'ILOVEYOU', 'ميليسا', 'آي لوف يو');  -- 1206-10

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_06_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_06_seed;
