-- BrainRush: secret words for the party game "Who's the Faker?" (US-73, owner request 2026-12-23)
--
-- Adds 64 words to party_prompts (game = 'imposter'), English and Arabic: 8 themes x 8 words
-- (Food, Places, Animals, Jobs, Things at home, Sports, Cartoons, Occasions).
-- Review IDs: docs/question-sets/party-faker-words-review.md. One statement per row, so a word
-- is removed by deleting its line.
--
-- Requires sql/migrate-add-party.sql (with the party_prompts table). No USE line:
--   local:   mysql -u root brainrush < sql/add-party-faker-words.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Safe to run again: INSERT IGNORE + UNIQUE (game, text) adds no duplicate and leaves existing rows
-- (including disabled ones) as they are. A row deleted from the table comes back unless its line is
-- also deleted here.

SET NAMES utf8mb4;

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Koshari', 'كشري', 'Food', 'أكل'); -- 1223-25
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Molokhia', 'ملوخية', 'Food', 'أكل'); -- 1223-26
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Fattah', 'فتة', 'Food', 'أكل'); -- 1223-27
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Falafel', 'طعمية', 'Food', 'أكل'); -- 1223-28
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Mahshi', 'محشي', 'Food', 'أكل'); -- 1223-29
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Hawawshi', 'حواوشي', 'Food', 'أكل'); -- 1223-30
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Macarona Bechamel', 'مكرونة بشاميل', 'Food', 'أكل'); -- 1223-31
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Shawarma', 'شاورما', 'Food', 'أكل'); -- 1223-32

-- Places
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Beach', 'بلاج', 'Places', 'أماكن'); -- 1223-33
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Cinema', 'سينما', 'Places', 'أماكن'); -- 1223-34
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Mall', 'مول', 'Places', 'أماكن'); -- 1223-35
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Cafe', 'كافيه', 'Places', 'أماكن'); -- 1223-36
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Airport', 'مطار', 'Places', 'أماكن'); -- 1223-37
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Gym', 'جيم', 'Places', 'أماكن'); -- 1223-38
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Amusement park', 'ملاهي', 'Places', 'أماكن'); -- 1223-39
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'School', 'مدرسة', 'Places', 'أماكن'); -- 1223-40

-- Animals
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Lion', 'أسد', 'Animals', 'حيوانات'); -- 1223-41
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Elephant', 'فيل', 'Animals', 'حيوانات'); -- 1223-42
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Giraffe', 'زرافة', 'Animals', 'حيوانات'); -- 1223-43
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Monkey', 'قرد', 'Animals', 'حيوانات'); -- 1223-44
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Camel', 'جمل', 'Animals', 'حيوانات'); -- 1223-45
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Horse', 'حصان', 'Animals', 'حيوانات'); -- 1223-46
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Donkey', 'حمار', 'Animals', 'حيوانات'); -- 1223-47
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Cat', 'قطة', 'Animals', 'حيوانات'); -- 1223-48

-- Jobs
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Doctor', 'دكتور', 'Jobs', 'شغلانات'); -- 1223-49
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Engineer', 'مهندس', 'Jobs', 'شغلانات'); -- 1223-50
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Teacher', 'مدرس', 'Jobs', 'شغلانات'); -- 1223-51
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Pilot', 'طيار', 'Jobs', 'شغلانات'); -- 1223-52
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Chef', 'شيف', 'Jobs', 'شغلانات'); -- 1223-53
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Barber', 'حلاق', 'Jobs', 'شغلانات'); -- 1223-54
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Plumber', 'سباك', 'Jobs', 'شغلانات'); -- 1223-55
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Taxi driver', 'سواق تاكسي', 'Jobs', 'شغلانات'); -- 1223-56

-- Things at home
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Fridge', 'تلاجة', 'Things at home', 'حاجات في البيت'); -- 1223-57
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Washing machine', 'غسالة', 'Things at home', 'حاجات في البيت'); -- 1223-58
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Television', 'تليفزيون', 'Things at home', 'حاجات في البيت'); -- 1223-59
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Air conditioner', 'تكييف', 'Things at home', 'حاجات في البيت'); -- 1223-60
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Fan', 'مروحة', 'Things at home', 'حاجات في البيت'); -- 1223-61
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Stove', 'بوتاجاز', 'Things at home', 'حاجات في البيت'); -- 1223-62
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Vacuum cleaner', 'مكنسة كهربا', 'Things at home', 'حاجات في البيت'); -- 1223-63
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Water heater', 'سخان', 'Things at home', 'حاجات في البيت'); -- 1223-64

-- Sports
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Football', 'كورة', 'Sports', 'رياضة'); -- 1223-65
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Basketball', 'باسكت', 'Sports', 'رياضة'); -- 1223-66
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Volleyball', 'فولي', 'Sports', 'رياضة'); -- 1223-67
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Handball', 'هاند بول', 'Sports', 'رياضة'); -- 1223-68
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Tennis', 'تنس', 'Sports', 'رياضة'); -- 1223-69
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Squash', 'اسكواش', 'Sports', 'رياضة'); -- 1223-70
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Karate', 'كاراتيه', 'Sports', 'رياضة'); -- 1223-71
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Swimming', 'سباحة', 'Sports', 'رياضة'); -- 1223-72

-- Cartoons
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Tom and Jerry', 'توم وجيري', 'Cartoons', 'كرتون'); -- 1223-73
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'SpongeBob', 'سبونج بوب', 'Cartoons', 'كرتون'); -- 1223-74
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Mickey Mouse', 'ميكي ماوس', 'Cartoons', 'كرتون'); -- 1223-75
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Detective Conan', 'المحقق كونان', 'Cartoons', 'كرتون'); -- 1223-76
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Ben 10', 'بن تن', 'Cartoons', 'كرتون'); -- 1223-77
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Scooby-Doo', 'سكوبي دو', 'Cartoons', 'كرتون'); -- 1223-78
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Captain Tsubasa', 'كابتن ماجد', 'Cartoons', 'كرتون'); -- 1223-79
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Pokemon', 'بوكيمون', 'Cartoons', 'كرتون'); -- 1223-80

-- Occasions
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Wedding', 'فرح', 'Occasions', 'مناسبات'); -- 1223-81
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Engagement', 'خطوبة', 'Occasions', 'مناسبات'); -- 1223-82
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Birthday', 'عيد ميلاد', 'Occasions', 'مناسبات'); -- 1223-83
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Graduation', 'حفلة تخرج', 'Occasions', 'مناسبات'); -- 1223-84
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Henna night', 'ليلة الحنة', 'Occasions', 'مناسبات'); -- 1223-85
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Mother''s Day', 'عيد الأم', 'Occasions', 'مناسبات'); -- 1223-86
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Sham El-Nessim', 'شم النسيم', 'Occasions', 'مناسبات'); -- 1223-87
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'New Year''s Eve', 'ليلة راس السنة', 'Occasions', 'مناسبات'); -- 1223-88
