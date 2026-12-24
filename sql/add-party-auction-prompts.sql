-- BrainRush: prompts for the party game "The Big Bid" (US-74, approved by the owner 2026-12-24)
--
-- Adds 60 prompts to party_prompts (game = 'auction'), English and Arabic: 10 themes x 6 prompts
-- (Films and series, Music, Food, Sports, Places, Brands and technology, At home, Cartoons and childhood,
-- Everyday life, Quick lists).
-- Review IDs: docs/question-sets/party-auction-prompts-review.md. One statement per row, so a prompt
-- is removed by deleting its line.
--
-- Requires sql/migrate-add-party.sql (with the party_prompts table). No USE line:
--   local:   mysql -u root --default-character-set=utf8mb4 brainrush < sql/add-party-auction-prompts.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Safe to run again: INSERT IGNORE + UNIQUE (game, text) adds no duplicate and leaves existing rows
-- (including disabled ones) as they are. A row deleted from the table comes back unless its line is
-- also deleted here.

SET NAMES utf8mb4;

-- Films and series
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Adel Imam films', 'أفلام عادل إمام', 'Films and series', 'أفلام ومسلسلات'); -- 1224-01
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Ahmed Helmy films', 'أفلام أحمد حلمي', 'Films and series', 'أفلام ومسلسلات'); -- 1224-02
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian comedy films since 2000', 'أفلام كوميدي مصرية من سنة 2000', 'Films and series', 'أفلام ومسلسلات'); -- 1224-03
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Ramadan series', 'مسلسلات رمضان', 'Films and series', 'أفلام ومسلسلات'); -- 1224-04
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian actresses', 'ممثلات مصريات', 'Films and series', 'أفلام ومسلسلات'); -- 1224-05
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Marvel and DC superheroes', 'أبطال خارقين من مارفل ودي سي', 'Films and series', 'أفلام ومسلسلات'); -- 1224-06

-- Music
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Amr Diab songs', 'أغاني عمرو دياب', 'Music', 'أغاني ومزيكا'); -- 1224-07
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Tamer Hosny songs', 'أغاني تامر حسني', 'Music', 'أغاني ومزيكا'); -- 1224-08
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian singers', 'مطربين ومطربات مصريين', 'Music', 'أغاني ومزيكا'); -- 1224-09
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Mahraganat and rap artists', 'مغنيين مهرجانات وراب', 'Music', 'أغاني ومزيكا'); -- 1224-10
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Songs with the word ''habibi'' in them', 'أغاني فيها كلمة حبيبي', 'Music', 'أغاني ومزيكا'); -- 1224-11
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Musical instruments', 'آلات موسيقية', 'Music', 'أغاني ومزيكا'); -- 1224-12

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian dishes', 'أكلات مصرية', 'Food', 'أكل'); -- 1224-13
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Desserts and sweets', 'حلويات', 'Food', 'أكل'); -- 1224-14
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Fruits', 'فواكه', 'Food', 'أكل'); -- 1224-15
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Vegetables', 'خضار', 'Food', 'أكل'); -- 1224-16
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things people put in a sandwich', 'حاجات بتتحط في الساندوتش', 'Food', 'أكل'); -- 1224-17
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Chocolate and crisps brands', 'ماركات شوكولاتة وشيبسي', 'Food', 'أكل'); -- 1224-18

-- Sports
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Al Ahly players, past or present', 'لاعيبة الأهلي، زمان أو دلوقتي', 'Sports', 'رياضة'); -- 1224-19
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Zamalek players, past or present', 'لاعيبة الزمالك، زمان أو دلوقتي', 'Sports', 'رياضة'); -- 1224-20
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Players who played with Mohamed Salah at Liverpool', 'لاعيبة لعبوا مع محمد صلاح في ليفربول', 'Sports', 'رياضة'); -- 1224-21
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'European football clubs', 'أندية كورة أوروبية', 'Sports', 'رياضة'); -- 1224-22
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Countries that have played at a World Cup', 'منتخبات لعبت في كأس العالم', 'Sports', 'رياضة'); -- 1224-23
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Sports played with a ball', 'رياضات بتتلعب بكورة', 'Sports', 'رياضة'); -- 1224-24

-- Places
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Arab countries', 'دول عربية', 'Places', 'أماكن'); -- 1224-25
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'African countries', 'دول أفريقية', 'Places', 'أماكن'); -- 1224-26
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian governorates', 'محافظات مصر', 'Places', 'أماكن'); -- 1224-27
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Cairo and Giza neighbourhoods', 'مناطق في القاهرة والجيزة', 'Places', 'أماكن'); -- 1224-28
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Cairo metro stations', 'محطات مترو القاهرة', 'Places', 'أماكن'); -- 1224-29
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Countries with red in their flag', 'دول علمها فيه أحمر', 'Places', 'أماكن'); -- 1224-30

-- Brands and technology
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Car brands', 'ماركات عربيات', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-31
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Phone apps', 'تطبيقات موبايل', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-32
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Video games', 'ألعاب فيديو', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-33
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Clothes and shoes brands', 'ماركات هدوم وجزم', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-34
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things that need charging', 'حاجات بتتشحن', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-35
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Shops and restaurants found in a mall', 'محلات ومطاعم بنلاقيها في المول', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 1224-36

-- At home
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a kitchen', 'حاجات في المطبخ', 'At home', 'في البيت'); -- 1224-37
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a bathroom', 'حاجات في الحمام', 'At home', 'في البيت'); -- 1224-38
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a woman''s handbag', 'حاجات في شنطة الست', 'At home', 'في البيت'); -- 1224-39
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a school bag', 'حاجات في شنطة المدرسة', 'At home', 'في البيت'); -- 1224-40
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things that run on electricity', 'حاجات بتشتغل بالكهربا', 'At home', 'في البيت'); -- 1224-41
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things you take to the North Coast', 'حاجات بتاخدها معاك الساحل', 'At home', 'في البيت'); -- 1224-42

-- Cartoons and childhood
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Cartoon series', 'مسلسلات كرتون', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-43
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Disney and Pixar characters', 'شخصيات ديزني وبيكسار', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-44
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Cartoon characters that are animals', 'شخصيات كرتون حيوانات', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-45
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Games we played in the street or at school', 'ألعاب كنا بنلعبها في الشارع أو المدرسة', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-46
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'School subjects', 'مواد دراسية', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-47
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things a teacher says in class', 'جمل بيقولها المدرس في الفصل', 'Cartoons and childhood', 'كرتون وطفولة'); -- 1224-48

-- Everyday life
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Excuses for being late', 'حجج للتأخير', 'Everyday life', 'حياتنا اليومية'); -- 1224-49
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things Egyptian mothers say', 'جمل بتقولها الأمهات المصريات', 'Everyday life', 'حياتنا اليومية'); -- 1224-50
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things that happen at every wedding', 'حاجات بتحصل في كل فرح', 'Everyday life', 'حياتنا اليومية'); -- 1224-51
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things people do when the internet is down', 'حاجات بنعملها لما النت يقطع', 'Everyday life', 'حياتنا اليومية'); -- 1224-52
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Ways to say no without saying no', 'طرق تقول بيها لأ من غير ما تقول لأ', 'Everyday life', 'حياتنا اليومية'); -- 1224-53
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Reasons to skip the gym', 'أسباب عشان متروحش الجيم', 'Everyday life', 'حياتنا اليومية'); -- 1224-54

-- Quick lists
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Animals with four legs', 'حيوانات بأربع رجلين', 'Quick lists', 'قوايم سريعة'); -- 1224-55
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Birds', 'طيور', 'Quick lists', 'قوايم سريعة'); -- 1224-56
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Sea creatures', 'كائنات بحرية', 'Quick lists', 'قوايم سريعة'); -- 1224-57
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Jobs', 'شغلانات', 'Quick lists', 'قوايم سريعة'); -- 1224-58
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Parts of the body', 'أجزاء جسم الإنسان', 'Quick lists', 'قوايم سريعة'); -- 1224-59
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'First names that start with M', 'أسامي بتبدأ بحرف الميم', 'Quick lists', 'قوايم سريعة'); -- 1224-60
