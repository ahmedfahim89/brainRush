-- BrainRush: more party game content (owner request 2027-01-01): Who's the Faker? words, The Big Bid and Meen Fina? prompts
--
-- Adds to party_prompts, English and Arabic: 25 Faker words (0101-01..25), 25 Big Bid (0101-26..50) and 25 Meen Fina? prompts (0101-51..75).
-- Requires sql/migrate-add-party.sql (which has UNIQUE (game, text)). No USE line:
--   local:   mysql -u root --default-character-set=utf8mb4 brainrush < sql/add-party-faker-words-2.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Safe to run again (INSERT IGNORE).

SET NAMES utf8mb4;

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Pizza', 'بيتزا', 'Food', 'أكل'); -- 0101-01
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Kofta', 'كفتة', 'Food', 'أكل'); -- 0101-02
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Feteer', 'فطير', 'Food', 'أكل'); -- 0101-03

-- Places
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Hospital', 'مستشفى', 'Places', 'أماكن'); -- 0101-04
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Supermarket', 'سوبر ماركت', 'Places', 'أماكن'); -- 0101-05
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Zoo', 'جنينة الحيوانات', 'Places', 'أماكن'); -- 0101-06
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Train station', 'محطة القطر', 'Places', 'أماكن'); -- 0101-07

-- Animals
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Tiger', 'نمر', 'Animals', 'حيوانات'); -- 0101-08
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Rabbit', 'أرنب', 'Animals', 'حيوانات'); -- 0101-09
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Dolphin', 'دولفين', 'Animals', 'حيوانات'); -- 0101-10

-- Jobs
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Police officer', 'ظابط', 'Jobs', 'شغلانات'); -- 0101-11
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Dentist', 'دكتور سنان', 'Jobs', 'شغلانات'); -- 0101-12
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Carpenter', 'نجار', 'Jobs', 'شغلانات'); -- 0101-13

-- Things at home
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Microwave', 'ميكروويف', 'Things at home', 'حاجات في البيت'); -- 0101-14
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Iron', 'مكواة', 'Things at home', 'حاجات في البيت'); -- 0101-15
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Blender', 'خلاط', 'Things at home', 'حاجات في البيت'); -- 0101-16

-- Sports
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Boxing', 'ملاكمة', 'Sports', 'رياضة'); -- 0101-17
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Ping pong', 'بينج بونج', 'Sports', 'رياضة'); -- 0101-18
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Judo', 'جودو', 'Sports', 'رياضة'); -- 0101-19

-- Cartoons
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'The Lion King', 'الأسد الملك', 'Cartoons', 'كرتون'); -- 0101-20
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Toy Story', 'حكاية لعبة', 'Cartoons', 'كرتون'); -- 0101-21
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Batman', 'باتمان', 'Cartoons', 'كرتون'); -- 0101-22

-- Occasions
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Eid al-Fitr', 'العيد الصغير', 'Occasions', 'مناسبات'); -- 0101-23
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Eid al-Adha', 'العيد الكبير', 'Occasions', 'مناسبات'); -- 0101-24
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('imposter', 'Ramadan iftar', 'فطار رمضان', 'Occasions', 'مناسبات'); -- 0101-25

-- ---------------------------------------------------------------------------
-- The Big Bid: 25 more prompts (game = 'auction'), owner request 2027-01-01. IDs 0101-26..50.
-- ---------------------------------------------------------------------------

-- Films and series
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Mohamed Henedy films', 'أفلام محمد هنيدي', 'Films and series', 'أفلام ومسلسلات'); -- 0101-26
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian actors', 'ممثلين مصريين', 'Films and series', 'أفلام ومسلسلات'); -- 0101-27
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Animated films', 'أفلام كرتون', 'Films and series', 'أفلام ومسلسلات'); -- 0101-28

-- Music
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Sherine songs', 'أغاني شيرين', 'Music', 'أغاني ومزيكا'); -- 0101-29
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Arab singers from outside Egypt', 'مطربين عرب من برة مصر', 'Music', 'أغاني ومزيكا'); -- 0101-30

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things you can buy from a foul cart', 'حاجات بتتباع على عربية الفول', 'Food', 'أكل'); -- 0101-31
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Drinks, hot or cold', 'مشروبات سخنة أو ساقعة', 'Food', 'أكل'); -- 0101-32
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Ice cream flavours', 'طعم آيس كريم', 'Food', 'أكل'); -- 0101-33

-- Sports
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Egyptian footballers who played abroad', 'لاعيبة مصريين لعبوا برة', 'Sports', 'رياضة'); -- 0101-34
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Olympic sports', 'رياضات أولمبية', 'Sports', 'رياضة'); -- 0101-35
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Football coaches', 'مدربين كورة', 'Sports', 'رياضة'); -- 0101-36

-- Places
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'European capitals', 'عواصم أوروبية', 'Places', 'أماكن'); -- 0101-37
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Places in Egypt for a holiday', 'أماكن في مصر للمصيف والفسحة', 'Places', 'أماكن'); -- 0101-38
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Countries in Asia', 'دول آسيوية', 'Places', 'أماكن'); -- 0101-39

-- Brands and technology
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Phone brands', 'ماركات موبايلات', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 0101-40
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Soft drink and juice brands', 'ماركات حاجة ساقعة وعصاير', 'Brands and technology', 'ماركات وتكنولوجيا'); -- 0101-41

-- At home
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a living room', 'حاجات في الصالة', 'At home', 'في البيت'); -- 0101-42
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things in a fridge', 'حاجات في التلاجة', 'At home', 'في البيت'); -- 0101-43

-- Cartoons and childhood
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Sweets and snacks we bought as kids', 'حلويات وتسالي كنا بنشتريها واحنا صغيرين', 'Cartoons and childhood', 'كرتون وطفولة'); -- 0101-44
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Characters from Tom and Jerry, SpongeBob or Conan', 'شخصيات من توم وجيري أو سبونج بوب أو كونان', 'Cartoons and childhood', 'كرتون وطفولة'); -- 0101-45

-- Everyday life
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things people complain about in traffic', 'حاجات الناس بتشتكي منها في الزحمة', 'Everyday life', 'حياتنا اليومية'); -- 0101-46
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things you do on a day off', 'حاجات بتعملها يوم الأجازة', 'Everyday life', 'حياتنا اليومية'); -- 0101-47

-- Quick lists
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Colours', 'ألوان', 'Quick lists', 'قوايم سريعة'); -- 0101-48
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Countries that start with S', 'دول بتبدأ بحرف السين', 'Quick lists', 'قوايم سريعة'); -- 0101-49
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('auction', 'Things that are round', 'حاجات مدورة', 'Quick lists', 'قوايم سريعة'); -- 0101-50

-- ---------------------------------------------------------------------------
-- Meen Fina?: 25 more prompts (game = 'fina'), owner request 2027-01-01. IDs 0101-51..75.
-- ---------------------------------------------------------------------------

-- Everyday life
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would lose their keys twice in one day?', 'مين فينا ممكن يضيّع مفاتيحه مرتين في يوم واحد؟', 'Everyday life', 'حياتنا اليومية'); -- 0101-51
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who never leaves home without a charger?', 'مين فينا عمره ما يخرج من البيت من غير الشاحن؟', 'Everyday life', 'حياتنا اليومية'); -- 0101-52
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who talks to the TV?', 'مين فينا بيرد على التليفزيون؟', 'Everyday life', 'حياتنا اليومية'); -- 0101-53

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who opens the fridge again and again hoping for something new?', 'مين فينا بيفتح التلاجة كل شوية مستني يلاقي حاجة جديدة؟', 'Food', 'أكل'); -- 0101-54
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who can eat dessert after a huge meal?', 'مين فينا يقدر ياكل حلو بعد أكلة تقيلة؟', 'Food', 'أكل'); -- 0101-55
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would invent a strange new sandwich?', 'مين فينا ممكن يخترع ساندوتش غريب؟', 'Food', 'أكل'); -- 0101-56

-- Phone and internet
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who replies with just a thumbs up?', 'مين فينا بيرد بلايك بس؟', 'Phone and internet', 'موبايل وإنترنت'); -- 0101-57
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who sends messages in the wrong group?', 'مين فينا بيبعت الرسايل في الجروب الغلط؟', 'Phone and internet', 'موبايل وإنترنت'); -- 0101-58
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who believes every piece of news they read online?', 'مين فينا بيصدّق أي خبر يقراه على النت؟', 'Phone and internet', 'موبايل وإنترنت'); -- 0101-59

-- Trips and outings
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who gets hungry five minutes into the trip?', 'مين فينا بيجوع بعد خمس دقايق من بداية السفر؟', 'Trips and outings', 'سفر وخروجات'); -- 0101-60
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who insists they know the way and gets everyone lost?', 'مين فينا بيقول "أنا عارف الطريق" ويتوّه الكل؟', 'Trips and outings', 'سفر وخروجات'); -- 0101-61
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who takes the most photos on holiday?', 'مين فينا بيصوّر أكتر في المصيف؟', 'Trips and outings', 'سفر وخروجات'); -- 0101-62

-- Games and sport
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who celebrates a goal the loudest?', 'مين فينا بيصرّخ أكتر لما يجي جون؟', 'Games and sport', 'ألعاب ورياضة'); -- 0101-63
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who joins the gym and goes only once?', 'مين فينا بيشترك في الجيم ويروح مرة واحدة؟', 'Games and sport', 'ألعاب ورياضة'); -- 0101-64

-- Fame and films
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would win a singing competition?', 'مين فينا ممكن يكسب مسابقة غُنا؟', 'Fame and films', 'شهرة وأفلام'); -- 0101-65
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who falls asleep halfway through the film?', 'مين فينا بينام في نص الفيلم؟', 'Fame and films', 'شهرة وأفلام'); -- 0101-66

-- Adventures and disasters
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would take a selfie with a lion?', 'مين فينا ممكن ياخد سيلفي مع أسد؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 0101-67
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would jump on a chair because of a cockroach?', 'مين فينا هينط على الكرسي لو شاف صرصار؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 0101-68

-- Friends and family
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who keeps secrets the best?', 'مين فينا أكتر واحد بيحفظ السر؟', 'Friends and family', 'صحاب وعيلة'); -- 0101-69
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who calls just to check on you?', 'مين فينا بيتصل بس عشان يطمن عليك؟', 'Friends and family', 'صحاب وعيلة'); -- 0101-70

-- School and work
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who says they didn''t study, then gets full marks?', 'مين فينا بيقول "مذاكرتش" وفي الآخر يقفّل الامتحان؟', 'School and work', 'مدرسة وشغل'); -- 0101-71
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who has the messiest desk?', 'مين فينا مكتبه أكتر واحد مكركب؟', 'School and work', 'مدرسة وشغل'); -- 0101-72

-- What if...
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would become mayor of the city by mistake?', 'مين فينا ممكن يبقى محافظ بالغلط؟', 'What if...', 'يا ترى'); -- 0101-73
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would spend a million pounds in one day?', 'مين فينا ممكن يصرف مليون جنيه في يوم واحد؟', 'What if...', 'يا ترى'); -- 0101-74
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would live on the Moon if they could?', 'مين فينا هيعيش على القمر لو يقدر؟', 'What if...', 'يا ترى'); -- 0101-75
