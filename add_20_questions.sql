-- Azərbaycan Musiqi Quiz: 10 sual
-- Supabase SQL Editor-də bu faylı bütöv Run edin.
-- Aktiv viktorina üçün sual sayını dəqiq 10 edir: 1–10 yenilənir, 10-dan sonrakılar silinir.

delete from public.quiz_live_questions
where quiz_id in (select id from public.quizzes where is_active = true)
  and question_no > 10;

insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d, correct_option)
select q.id, v.question_no, v.question_text, v.option_a, v.option_b, v.option_c, v.option_d, v.correct_option
from public.quizzes q
cross join (values
(1,'“Sarı gəlin” hansı musiqi nümunəsidir?','Xalq mahnısı','Muğam','Rəqs musiqisi','Marş','A'),
(2,'Üzeyir Hacıbəylinin ilk operası hansıdır?','Koroğlu','Leyli və Məcnun','Əsli və Kərəm','Arşın mal alan','B'),
(3,'“Leyli və Məcnun” operasının ilk tamaşası hansı ildə olub?','1905','1908','1913','1920','B'),
(4,'“Koroğlu” operasının bəstəkarı kimdir?','Qara Qarayev','Fikrət Əmirov','Üzeyir Hacıbəyli','Tofiq Quliyev','C'),
(5,'Muğam ifasında əsas simli alətlərdən biri hansıdır?','Tar','Skripka','Gitara','Mandolina','A'),
(6,'Ənənəvi muğam üçlüyünə hansı alətlər daxildir?','Tar, kamança, qaval','Balaban, nağara, saz','Tar, piano, skripka','Ud, qanun, ney','A'),
(7,'Azərbaycan musiqisinin beşiyi kimi tanınan şəhər hansıdır?','Gəncə','Şuşa','Şəki','Lənkəran','B'),
(8,'“Şur” simfonik muğamının bəstəkarı kimdir?','Fikrət Əmirov','Qara Qarayev','Niyazi','Vasif Adıgözəlov','A'),
(9,'“Yeddi gözəl” baletinin bəstəkarı kimdir?','Üzeyir Hacıbəyli','Qara Qarayev','Arif Məlikov','Soltan Hacıbəyov','B'),
(10,'“Arşın mal alan” hansı janrda yazılıb?','Opera','Balet','Operetta','Simfoniya','C')
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option)
where q.is_active = true
on conflict (quiz_id, question_no) do update set
question_text=excluded.question_text,
option_a=excluded.option_a,
option_b=excluded.option_b,
option_c=excluded.option_c,
option_d=excluded.option_d,
correct_option=excluded.correct_option;
