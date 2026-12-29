-- BrainRush: prompts for the party game "Meen Fina?" (US-75, approved by the owner 2026-12-29)
--
-- Adds 60 prompts to party_prompts (game = 'fina'), English and Arabic: 10 themes x 6 prompts.
-- Review IDs: docs/question-sets/party-meen-fina-prompts-review.md. One statement per row, so a prompt
-- is removed by deleting its line.
--
-- Requires sql/migrate-add-party.sql (with the party_prompts table). No USE line:
--   local:   mysql -u root --default-character-set=utf8mb4 brainrush < sql/add-party-fina-prompts.sql
--   hosted:  phpMyAdmin -> select the database -> Import this file
-- Safe to run again: INSERT IGNORE + UNIQUE (game, text) adds no duplicate and leaves existing rows
-- (including disabled ones) as they are. A row deleted from the table comes back unless its line is
-- also deleted here.

SET NAMES utf8mb4;

-- Everyday life
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would get lost in their own street?', 'مين فينا ممكن يتوه في شارع بيته؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-01
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who says "I''m five minutes away" while still at home?', 'مين فينا بيقول "خمس دقايق وأكون عندك" وهو لسه في البيت؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-02
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would sleep through five alarms?', 'مين فينا ممكن يظبط خمس منبهات وميصحاش؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-03
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who looks for their phone while holding it?', 'مين فينا بيدوّر على موبايله وهو في إيده؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-04
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who remembers everyone''s birthday?', 'مين فينا فاكر أعياد ميلاد الكل؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-05
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who can fix anything in the house?', 'مين فينا بيعرف يصلّح أي حاجة في البيت؟', 'Everyday life', 'حياتنا اليومية'); -- 1229-06

-- Food
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would steal the fries from your plate?', 'مين فينا ممكن يسرق البطاطس من طبقك؟', 'Food', 'أكل'); -- 1229-07
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who studies the whole menu, then orders the usual?', 'مين فينا بيقرا المنيو كله وفي الآخر يطلب نفس الطلب؟', 'Food', 'أكل'); -- 1229-08
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would make the best koshary?', 'مين فينا يعمل أحلى كشري؟', 'Food', 'أكل'); -- 1229-09
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who says "I''m not hungry" and then asks for a bite?', 'مين فينا بيقول "مش جعان" وبعدين يطلب حتة؟', 'Food', 'أكل'); -- 1229-10
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who could burn a boiled egg?', 'مين فينا ممكن يحرق بيضة مسلوقة؟', 'Food', 'أكل'); -- 1229-11
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who makes sure that everyone has eaten?', 'مين فينا لازم يطمن إن الكل أكل؟', 'Food', 'أكل'); -- 1229-12

-- Phone and internet
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who reads your message and answers three days later?', 'مين فينا بيقرا الرسالة ويرد بعد تلات أيام؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-13
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who sends the longest voice notes?', 'مين فينا بيبعت أطول رسايل صوتية؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-14
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who takes 50 photos to post one?', 'مين فينا بياخد خمسين صورة عشان ينزّل واحدة؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-15
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who sends the funniest memes?', 'مين فينا بيبعت أحلى ميمز؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-16
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would go viral by accident?', 'مين فينا ممكن يبقى تريند بالصدفة؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-17
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Whose phone is always on 1%?', 'مين فينا موبايله دايمًا على واحد في المية؟', 'Phone and internet', 'موبايل وإنترنت'); -- 1229-18

-- Trips and outings
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who packs three suitcases for a two-day trip?', 'مين فينا بياخد تلات شنط في سفرية يومين؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-19
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who says "I''m in" and cancels at the last minute?', 'مين فينا بيقول "أنا معاكم" ويعتذر في آخر لحظة؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-20
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who plans the best outings?', 'مين فينا بيرتب أحلى خروجات؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-21
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would make friends with the whole plane?', 'مين فينا ممكن يصاحب الطيارة كلها؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-22
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who falls asleep before the car leaves the street?', 'مين فينا بينام قبل ما العربية تطلع من الشارع؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-23
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would you want with you if the car broke down?', 'مين فينا تحب يكون معاك لو العربية عطلت؟', 'Trips and outings', 'سفر وخروجات'); -- 1229-24

-- Games and sport
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who takes losing at cards the hardest?', 'مين فينا أكتر واحد بيزعل لما يخسر في الكوتشينة؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-25
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who shouts at the referee through the TV?', 'مين فينا بيزعق للحكم من قدام التليفزيون؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-26
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would win a game without knowing the rules?', 'مين فينا ممكن يكسب لعبة وهو مش فاهم قواعدها؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-27
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would stop for an ice cream in the middle of a marathon?', 'مين فينا ممكن يقف ياكل آيس كريم في نص الماراثون؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-28
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would you pick first for your team?', 'مين فينا تختاره أول واحد في فريقك؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-29
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who invents new rules when they''re losing?', 'مين فينا بيألّف قواعد جديدة لما يبدأ يخسر؟', 'Games and sport', 'ألعاب ورياضة'); -- 1229-30

-- Fame and films
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who will be famous first?', 'مين فينا هيتشهر الأول؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-31
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would play the hero in an action film?', 'مين فينا ينفع بطل فيلم أكشن؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-32
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would cry at a cartoon?', 'مين فينا ممكن يعيّط في فيلم كرتون؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-33
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who tells you the ending before you''ve seen the film?', 'مين فينا بيحرق نهاية الفيلم قبل ما تتفرج عليه؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-34
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who sings loudest and knows the fewest words?', 'مين فينا أعلى صوت في الأغنية وأقل واحد حافظ كلامها؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-35
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would host the best talk show?', 'مين فينا يقدّم أحلى برنامج تليفزيوني؟', 'Fame and films', 'شهرة وأفلام'); -- 1229-36

-- Adventures and disasters
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would last longest on a desert island?', 'مين فينا يستحمل أطول مدة على جزيرة مهجورة؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-37
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would scream first in a haunted house?', 'مين فينا هيصرّخ الأول في بيت الرعب؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-38
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would invite an alien in for tea?', 'مين فينا ممكن يعزم كائن فضائي على شاي؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-39
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would lead us to safety in a zombie attack?', 'مين فينا هينقذنا لو الزومبي هجموا؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-40
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would press the button that says "Do not press"?', 'مين فينا هيدوس على زرار مكتوب عليه "ممنوع اللمس"؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-41
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would find the treasure and forget where it was?', 'مين فينا ممكن يلاقي الكنز وينسى مكانه؟', 'Adventures and disasters', 'مغامرات وكوارث'); -- 1229-42

-- Friends and family
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who gives the best advice?', 'مين فينا بيدّي أحسن نصايح؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-43
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would give away a surprise birthday party?', 'مين فينا ممكن يبوّظ مفاجأة عيد الميلاد؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-44
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who laughs at their own joke before finishing it?', 'مين فينا بيضحك على نكتته قبل ما يخلّصها؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-45
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who can make you laugh on a bad day?', 'مين فينا يعرف يضحّكك في يوم وحش؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-46
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would help you move house without being asked?', 'مين فينا هييجي يساعدك في نقل العفش من غير ما تطلب؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-47
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who is first on the dance floor at a wedding?', 'مين فينا أول واحد بيرقص في الفرح؟', 'Friends and family', 'صحاب وعيلة'); -- 1229-48

-- School and work
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who leaves everything to the last night?', 'مين فينا بيسيب كل حاجة لآخر ليلة؟', 'School and work', 'مدرسة وشغل'); -- 1229-49
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would be the best teacher?', 'مين فينا ينفع أحسن مدرس؟', 'School and work', 'مدرسة وشغل'); -- 1229-50
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who asks a long question just when it''s time to leave?', 'مين فينا بيسأل سؤال طويل ساعة المرواح؟', 'School and work', 'مدرسة وشغل'); -- 1229-51
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would be the kindest boss?', 'مين فينا يبقى أطيب مدير؟', 'School and work', 'مدرسة وشغل'); -- 1229-52
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who starts laughing at the most serious moment?', 'مين فينا بيضحك في أكتر لحظة جد؟', 'School and work', 'مدرسة وشغل'); -- 1229-53
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who borrows a pen and never gives it back?', 'مين فينا بيستلف القلم وميرجّعوش؟', 'School and work', 'مدرسة وشغل'); -- 1229-54

-- What if...
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would invent something that changes the world?', 'مين فينا ممكن يخترع حاجة تغيّر العالم؟', 'What if...', 'يا ترى'); -- 1229-55
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would bring home every cat in the street?', 'مين فينا ممكن ياخد كل قطط الشارع معاه البيت؟', 'What if...', 'يا ترى'); -- 1229-56
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would give their car a name and talk to it?', 'مين فينا ممكن يسمّي عربيته ويتكلم معاها؟', 'What if...', 'يا ترى'); -- 1229-57
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would waste a genie''s only wish on a shawarma?', 'مين فينا ممكن يضيّع أمنية الجني الوحيدة على ساندوتش شاورما؟', 'What if...', 'يا ترى'); -- 1229-58
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who would be a superhero and forget the mask at home?', 'مين فينا يبقى بطل خارق وينسى القناع في البيت؟', 'What if...', 'يا ترى'); -- 1229-59
INSERT IGNORE INTO party_prompts (game, text, text_ar, theme, theme_ar) VALUES ('fina', 'Who will still be playing this game at 100?', 'مين فينا هيفضل يلعب اللعبة دي وهو عنده 100 سنة؟', 'What if...', 'يا ترى'); -- 1229-60
