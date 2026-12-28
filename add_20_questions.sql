-- Azərbaycan Musiqi Quiz: tamamilə yeni 10 sual
-- Supabase SQL Editor-də bu faylı bütöv Run edin.
-- Aktiv viktorinanın 1–10-cu suallarını yeniləyir.

delete from public.quiz_live_questions
where quiz_id in (select id from public.quizzes where is_active = true)
  and question_no > 10;

insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d, correct_option)
select q.id, v.question_no, v.question_text, v.option_a, v.option_b, v.option_c, v.option_d, v.correct_option
from public.quizzes q
cross join (values
(1,'Azərbaycan “Eurovision” mahnı müsabiqəsində ilk dəfə hansı ildə iştirak edib?','2005','2007','2008','2010','C'),
(2,'2011-ci ildə “Eurovision”da Azərbaycana qələbə qazandıran mahnının adı nə idi?','Always','Running Scared','Drip Drop','Hold Me','B'),
(3,'“Imagine” mahnısını kim ifa edib?','Elton John','Freddie Mercury','John Lennon','Paul McCartney','C'),
(4,'“Thriller” albomunun ifaçısı kimdir?','Prince','Michael Jackson','Stevie Wonder','Lionel Richie','B'),
(5,'“The Beatles” musiqi qrupu hansı şəhərdə yaranıb?','London','Manchester','Liverpool','Birmingham','C'),
(6,'“Bohemian Rhapsody” mahnısı hansı qrupun repertuarındadır?','ABBA','Queen','The Beatles','Pink Floyd','B'),
(7,'Caz musiqisində geniş istifadə olunan nəfəs aləti hansıdır?','Saksafon','Arfa','Qoboy','Fleyta','A'),
(8,'“Sarı gəlin” mahnısını ifa edən məşhur Azərbaycan müğənnisi kimdir?','Rəşid Behbudov','Müslüm Maqomayev','Bülbül','Polad Bülbüloğlu','A'),
(9,'“ABBA” qrupunun üzvləri hansı ölkədəndir?','İsveç','Norveç','İtaliya','İspaniya','A'),
(10,'“Nessun dorma” ariyası hansı opera bəstəkarının əsərində yer alır?','Cüzeppe Verdi','Volfqanq Amadey Motsart','Cakomo Puççini','Cakomo Rossini','C')
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option)
where q.is_active = true
on conflict (quiz_id, question_no) do update set
question_text=excluded.question_text,
option_a=excluded.option_a,
option_b=excluded.option_b,
option_c=excluded.option_c,
option_d=excluded.option_d,
correct_option=excluded.correct_option;
