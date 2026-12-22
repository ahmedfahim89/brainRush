-- BrainRush: automatic top-up batch 2026-12-22-2
-- (question-bank-manager brief, AUTO BATCH 2026-12-22-2, dated 2026-12-22)
--
-- Adds 10 questions to existing categories (no new category): 8 text and 2 picture
-- questions. The target is 15 per category and point value (the owner's decision of
-- 2026-12-16). Written to the owner's standing preference of 2026-11-11 (easier,
-- mostly from 2000 onwards). IDs 1222-14 to 1222-16
-- and 1222-20 to 1222-26 (the owner replaced 1222-12, 13, 17, 18 and 19 on 2026-12-22).
--   Food & Drink 500 = Sourdough, 1222-14.
--   Science 500 = A placebo, 1222-15.
--   Flags 500 = Angola (picture, img/questions/flag-angola.svg), 1222-16.
--   Gen Z 500 = Catfish, 1222-20.
--   Technology 500 = GoPro, 1222-21.
--   Who Am I? 400 = Louis Vuitton, 1222-22.
--   AI 500 = Please and thank you, 1222-23.
--   Cartoons & Childhood 500 = Robin, 1222-24.
--   History 500 = Muammar Gaddafi, 1222-25.
--   Landmarks 500 = Cinderella Castle (picture, img/questions/landmark-cinderella-castle.jpg), 1222-26.
-- Every row has its Arabic question and answer and 2 wrong options in English and
-- Arabic for the "3 choices" helper. Review doc, fact-check sources and image sources:
-- docs/question-sets/auto-2026-12-22-2-review.md.
--
-- Count per point value: 400 = 1, 500 = 9.
-- Per category: 1 each in AI, Cartoons & Childhood, Flags, Food & Drink, Gen Z,
-- History, Landmarks, Science, Technology and Who Am I?.
--
-- Requires sql/migrate-add-arabic.sql, sql/migrate-add-image.sql,
-- sql/migrate-add-image-credit.sql and sql/migrate-add-wrong-options.sql (or a schema
-- that already has question_ar / answer_ar, the image and image_credit columns with the
-- uq_category_question_image key, and wrong_1 / wrong_2 / wrong_1_ar / wrong_2_ar).
-- Run it on whichever database is selected (there is no USE line):
--   local:   mysql -u root brainrush < sql/add-auto-2026-12-22-2-questions.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Deploy img/questions/flag-angola.svg and img/questions/landmark-cinderella-castle.jpg with it.
-- It is safe to run again. Nothing is created, updated or deleted except new
-- question rows. A row is skipped when its category or point value does not exist,
-- or when the category already has that question with that image (INSERT IGNORE +
-- the uq_category_question_image unique key, image = '' for text questions).

SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_22_2_seed;

CREATE TEMPORARY TABLE auto_2026_12_22_2_seed (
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

INSERT INTO auto_2026_12_22_2_seed (category_name, points, question, answer, question_ar, answer_ar, image, image_credit,
                                  wrong_1, wrong_2, wrong_1_ar, wrong_2_ar) VALUES
  ('Food & Drink', 500, 'Which tangy bread, a big home-baking craze during the 2020 lockdowns, needs no yeast from a packet, because it rises with a bubbly "starter" of flour and water that bakers keep alive by feeding it?',
   'Sourdough (accept sourdough bread)',
   'ما الخبز ذو الطعم اللاذع الخفيف الذي انتشر خَبزه في البيوت خلال فترة الإغلاق عام 2020، ولا يحتاج إلى خميرة جاهزة، لأنه ينتفخ بفضل "بادئ" من الدقيق والماء يجب إطعامه باستمرار ليبقى حيًا؟',
   'خبز الساوردو (يُقبل: ساوردو، خبز العجين المخمر، خبز الخميرة الطبيعية، Sourdough)', '', '',
   'Brioche', 'Pita', 'خبز البريوش', 'خبز البيتا'),  -- 1222-14
  ('Science', 500, 'What do we call a fake medicine, such as a sugar pill, that has no active ingredient but is given to some volunteers when a new drug is tested, and can make people feel better just because they believe in it?',
   'A placebo (accept placebo effect, dummy pill)',
   'ماذا نسمي حبة تشبه الدواء لكنها بلا أي مادة فعالة، مثل حبة من السكر، تُعطى لبعض المتطوعين عند تجربة دواء جديد، وقد يشعر من يتناولها بتحسن لمجرد أنه يصدق أنها تعالجه؟',
   'الدواء الوهمي (يُقبل: البلاسيبو، العلاج الوهمي، تأثير الدواء الوهمي، الغفل)', '', '',
   'A generic drug', 'A booster', 'الدواء الجنيس', 'الجرعة المعززة'),  -- 1222-15
  ('Flags', 500, 'Which country does this flag belong to?',
   'Angola',
   'إلى أي دولة ينتمي هذا العلم؟',
   'أنغولا (يُقبل: أنجولا)', 'img/questions/flag-angola.svg', 'Flag: Wikimedia Commons, public domain',
   'Mozambique', 'Papua New Guinea', 'موزمبيق', 'بابوا غينيا الجديدة'),  -- 1222-16
  ('Gen Z', 500, 'Which slang word, made popular by a 2010 documentary and an MTV show of the same name, describes a person who uses fake photos and a made-up identity online to trick someone, often into a romance?',
   'Catfish (accept catfisher, catfishing)',
   'ما الكلمة العامية الإنجليزية التي اشتهرت بفضل فيلم وثائقي عام 2010 وبرنامج على قناة MTV بالاسم نفسه، وتصف شخصًا يستخدم صورًا مزيفة وهوية وهمية على الإنترنت ليخدع غيره، وغالبًا باسم الحب؟',
   'كاتفيش (Catfish) (يُقبل: كات فيشينغ، سمكة القرموط، سمك السلور)', '', '',
   'Troll', 'Lurker', 'ترول', 'لوركر'),  -- 1222-20
  ('Technology', 500, 'Which camera brand was founded in 2002 by a surfer who wanted action shots of himself and his friends on the waves, and is now famous for small, tough cameras used to film extreme sports?',
   'GoPro (accept GoPro Hero)',
   'ما ماركة الكاميرات التي أسسها عام 2002 راكب أمواج أراد التقاط صور له ولأصدقائه وهم يركبون الموج، وتشتهر اليوم بكاميرات صغيرة ومتينة تُستخدم في تصوير الرياضات الخطرة؟',
   'جو برو (GoPro) (يُقبل: غو برو، جو برو هيرو)', '', '',
   'DJI', 'Insta360', 'دي جي آي', 'إنستا 360'),  -- 1222-21
  ('Who Am I?', 400, 'I was a French pioneer of modern luggage. I started out making travel trunks for rich customers. Today the luxury brand that carries my name is famous for expensive brown handbags covered in my two initials. Who am I?',
   'Louis Vuitton (accept Vuitton, LV)',
   'كنت فرنسيًا ومن رواد صناعة حقائب السفر الحديثة. بدأت بصنع صناديق السفر للأثرياء، واليوم تشتهر الماركة الفاخرة التي تحمل اسمي بحقائب يد بنية غالية الثمن يغطيها الحرفان الأولان من اسمي ولقبي. من أنا؟',
   'لويس فيتون (يُقبل: فيتون، لوي فيتون، LV)', '', '',
   'Christian Dior', 'Thierry Hermes', 'كريستيان ديور', 'تيري هيرميس'),  -- 1222-22
  ('AI', 500, 'In 2025, the boss of the company behind ChatGPT joked that good manners cost it "tens of millions of dollars" in electricity. Which polite words, that your parents taught you to say, do many people type to the chatbot?',
   'Please and thank you (accept please, thank you, thanks)',
   'في عام 2025، قال مازحًا رئيس الشركة المطوّرة لشات جي بي تي إن أدب المستخدمين يكلفها "عشرات الملايين من الدولارات" من الكهرباء. ما الكلمات المهذبة التي علمك إياها والداك ويكتبها كثيرون لروبوت المحادثة؟',
   'من فضلك وشكرًا (يُقبل: من فضلك، شكرًا، لو سمحت)', '', '',
   'Hello and goodbye', 'Sorry and excuse me', 'مرحبًا ومع السلامة', 'آسف وعن إذنك'),  -- 1222-23
  ('Cartoons & Childhood', 500, 'In Batman cartoons, what is the name of the young hero in a red, green and yellow costume who fights crime at Batman''s side, and who also leads the "Teen Titans"?',
   'Robin (accept Dick Grayson)',
   'في كرتون باتمان، ما اسم البطل الشاب الذي يرتدي زيًا بالأحمر والأخضر والأصفر ويحارب الجريمة إلى جانب باتمان، ويقود أيضًا فريق "تين تايتنز" (Teen Titans)؟',
   'روبن (يُقبل: روبين، ديك غرايسون)', '', '',
   'Superboy', 'Kid Flash', 'سوبر بوي', 'كيد فلاش'),  -- 1222-24
  ('History', 500, 'Which leader, famous for his colourful robes and for taking a Bedouin tent on trips abroad, ruled Libya for 42 years until he was overthrown in 2011?',
   'Muammar Gaddafi (accept Gaddafi, Qaddafi, Gadhafi)',
   'من الزعيم الذي اشتهر بملابسه الملونة وباصطحاب خيمة بدوية في رحلاته إلى الخارج، وحكم ليبيا 42 عامًا حتى أُطيح به في عام 2011؟',
   'معمر القذافي (يُقبل: القذافي)', '', '',
   'King Idris', 'Khalifa Haftar', 'الملك إدريس', 'خليفة حفتر'),  -- 1222-25
  ('Landmarks', 500, 'Which landmark is this?',
   'Cinderella Castle (accept the Disney Castle, Disney World, Disneyland, Magic Kingdom, Sleeping Beauty Castle)',
   'ما هذا المعلم؟',
   'قلعة سندريلا (يُقبل: قلعة ديزني، ديزني لاند، عالم ديزني، ماجيك كينغدوم، قلعة الأميرة النائمة)', 'img/questions/landmark-cinderella-castle.jpg', 'Photo: Jedi94, CC BY-SA 4.0, cropped and resized',
   'Neuschwanstein Castle', 'Hogwarts Castle', 'قلعة نويشفانشتاين', 'قلعة هوغوورتس');  -- 1222-26

INSERT IGNORE INTO questions (category_id, points, question, answer, question_ar, answer_ar, image, image_credit,
                              wrong_1, wrong_2, wrong_1_ar, wrong_2_ar)
SELECT c.id, pv.points, s.question, s.answer, s.question_ar, s.answer_ar, s.image, s.image_credit,
       s.wrong_1, s.wrong_2, s.wrong_1_ar, s.wrong_2_ar
  FROM auto_2026_12_22_2_seed s
  JOIN categories c ON c.name = s.category_name
  JOIN point_values pv ON pv.points = s.points
 ORDER BY s.id;

DROP TEMPORARY TABLE IF EXISTS auto_2026_12_22_2_seed;
