-- BrainRush: automatic top-up batch 2026-12-22
-- (question-bank-manager brief, AUTO BATCH 2026-12-22, dated 2026-12-22)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target this run was 15 per category and point value (the owner's
-- decision of 2026-12-16). Written to the owner's standing preference of 2026-11-11
-- (easier, mostly from 2000 onwards). IDs 1222-02 to 1222-11
-- (1222-01 was removed by the owner on 2026-12-22 and replaced by 1222-11).
--   AI 400 = Plagiarism, 1222-02.
--   Gen Z 400 = Doomscrolling, 1222-03.
--   Movies 500 = Slumdog Millionaire, 1222-04.
--   Flags 400 = Zimbabwe (picture, img/questions/flag-zimbabwe.svg), 1222-05.
--   Cartoons & Childhood 400 = Miraculous, 1222-06.
--   History 400 = New Orleans, 1222-07.
--   Landmarks 400 = The Flatiron Building (picture, img/questions/landmark-flatiron-building.jpg), 1222-08.
--   Food & Drink 400 = Toblerone, 1222-09.
--   Technology 400 = Airbnb, 1222-10.
--   Who Am I? 300 = Levi Strauss, 1222-11.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-22-review.md.
--
-- Count per point value: 300 = 1, 400 = 8, 500 = 1.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Movies, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-22-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-zimbabwe.svg and img/questions/landmark-flatiron-building.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_22_seed;

CREATE TEMPORARY TABLE auto_2026_12_22_seed (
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

INSERT INTO auto_2026_12_22_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('AI', 400, 'Teachers use the software Turnitin to spot essays written by AI. But it first became famous for catching which kind of cheating, where students copy someone else''s work and pass it off as their own?',
   'Plagiarism (accept plagiarising, plagiarizing)',
   'يستخدم المعلمون برنامج "تيرنتن" (Turnitin) لكشف المقالات التي كتبها الذكاء الاصطناعي. لكنه اشتهر أولًا بكشف أي نوع من الغش، حين ينقل الطالب عمل غيره وينسبه إلى نفسه؟',
   'السرقة الأدبية (يُقبل: الانتحال، السرقة العلمية)', '', '',
   'Forgery', 'Ghostwriting', 'التزوير', 'الكتابة بالنيابة'),  -- 1222-02
  ('Gen Z', 400, 'Which word, made popular during the 2020 lockdowns, describes spending ages swiping through one bad news post after another on your phone, even though it makes you feel worse?',
   'Doomscrolling (accept doomscroll, doomsurfing)',
   'ما الكلمة الإنجليزية التي انتشرت خلال فترة الإغلاق عام 2020، وتصف قضاء وقت طويل في تصفح الأخبار السيئة على هاتفك واحدًا تلو الآخر، رغم أنها تزيدك ضيقًا؟',
   'دوم سكرولينغ (Doomscrolling) (يُقبل: دوم سيرفينغ)', '', '',
   'Binge-watching', 'Rage-baiting', 'بينج ووتشينغ', 'ريج بيتينغ'),  -- 1222-03
  ('Movies', 500, 'Which 2008 film, winner of the Oscar for Best Picture, follows a young man from a poor district of Mumbai who is accused of cheating because he knows so many answers on a TV quiz show?',
   'Slumdog Millionaire (accept Slumdog)',
   'ما الفيلم الذي صدر عام 2008 وفاز بأوسكار أفضل فيلم، ويحكي عن شاب من حي فقير في مومباي يُتهم بالغش لأنه يعرف إجابات كثيرة في برنامج مسابقات تلفزيوني؟',
   'المليونير المتشرد (يُقبل: مليونير متشرد، سلامدوغ مليونير، Slumdog Millionaire)', '', '',
   'Life of Pi', 'Lion', 'حياة باي', 'ليون'),  -- 1222-04
  ('Flags', 400, 'Which country does this flag belong to?',
   'Zimbabwe',
   'إلى أي دولة ينتمي هذا العلم؟',
   'زيمبابوي', 'img/questions/flag-zimbabwe.svg', 'Flag: Wikimedia Commons, public domain',
   'Mozambique', 'South Sudan', 'موزمبيق', 'جنوب السودان'),  -- 1222-05
  ('Cartoons & Childhood', 400, 'In which cartoon, first shown in 2015 and set in Paris, does a schoolgirl called Marinette turn into a superhero in a red suit with black spots, and fight villains with a partner dressed as a black cat?',
   'Miraculous (accept Miraculous Ladybug, Ladybug, Ladybug and Cat Noir)',
   'في أي كرتون، عُرض لأول مرة عام 2015 وتدور أحداثه في باريس، تتحول تلميذة اسمها مارينيت إلى بطلة خارقة ببدلة حمراء منقطة بالأسود، وتواجه الأشرار مع شريك يرتدي زي قط أسود؟',
   'ميراكولوس (يُقبل: الدعسوقة، الدعسوقة والقط الأسود، ليدي باغ)', '', '',
   'Totally Spies!', 'Winx Club', 'توتالي سبايز', 'نادي وينكس'),  -- 1222-06
  ('History', 400, 'In August 2005, Hurricane Katrina broke the flood walls of which US city, famous for jazz and the Mardi Gras carnival, and left about 80 percent of it under water?',
   'New Orleans',
   'في أغسطس 2005، حطّم إعصار كاترينا حواجز الحماية من الفيضانات في أي مدينة أمريكية مشهورة بموسيقى الجاز وكرنفال ماردي غرا، وغمرت المياه نحو 80 في المئة منها؟',
   'نيو أورلينز (يُقبل: نيو أورليانز)', '', '',
   'Houston', 'Miami', 'هيوستن', 'ميامي'),  -- 1222-07
  ('Landmarks', 400, 'Which landmark is this?',
   'The Flatiron Building (accept Flatiron, the Fuller Building)',
   'ما هذا المعلم؟',
   'مبنى فلاتيرون (يُقبل: مبنى المكواة، مبنى فولر)', 'img/questions/landmark-flatiron-building.jpg', 'Photo: Rob Young, CC BY 2.0, cropped and partly blurred',
   'The Chrysler Building', 'The Woolworth Building', 'مبنى كرايسلر', 'مبنى وولوورث'),  -- 1222-08
  ('Food & Drink', 400, 'In 2023, the maker of which chocolate bar, famous for its row of triangular pieces, announced it would drop the Matterhorn mountain from its packaging because some production was moving out of Switzerland?',
   'Toblerone',
   'في عام 2023، أعلنت الشركة المنتجة لأي لوح شوكولاتة، مشهور بقطعه المثلثة المتراصّة، أنها ستزيل صورة جبل ماترهورن من غلافه بسبب نقل جزء من الإنتاج إلى خارج سويسرا؟',
   'توبليرون', '', '',
   'Lindt', 'Milka', 'ليندت', 'ميلكا'),  -- 1222-09
  ('Technology', 400, 'Which online company, now used to rent homes and rooms all over the world, grew out of an idea in 2007, when two roommates in San Francisco rented out air mattresses in their living room to help pay the rent?',
   'Airbnb (accept AirBed & Breakfast)',
   'أي شركة إلكترونية تُستخدم اليوم لاستئجار البيوت والغرف حول العالم بدأت بفكرة في عام 2007، عندما أجّر شابان يتشاركان شقة في سان فرانسيسكو مراتب هوائية في غرفة معيشتهما للمساعدة في دفع الإيجار؟',
   'إير بي إن بي (Airbnb)', '', '',
   'Booking.com', 'Tripadvisor', 'بوكينج دوت كوم', 'تريب أدفايزر'),  -- 1222-10
  ('Who Am I?', 300, 'I was a businessman in America and a pioneer of blue jeans. In 1873 a tailor and I patented work trousers made stronger with metal rivets, and the jeans that carry my name are still worn all over the world. Who am I?',
   'Levi Strauss (accept Levi, Strauss)',
   'كنت رجل أعمال في أمريكا ومن رواد صناعة الجينز. في عام 1873 حصلت مع خياط على براءة اختراع لسراويل عمل مقوّاة بمسامير معدنية، وما زال الناس في كل أنحاء العالم يرتدون الجينز الذي يحمل اسمي. من أنا؟',
   'ليفي شتراوس (يُقبل: ليفي، ليفايز، ليفي ستراوس)', '', '',
   'Henry Lee', 'Hugo Boss', 'هنري لي', 'هوغو بوس');  -- 1222-11

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_22_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_22_seed;
