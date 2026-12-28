-- Azərbaycan Musiqi Quiz: 20 sual
-- Supabase SQL Editor-də bu faylı bütöv Run edin.
-- Aktiv viktorinalara 1–20-ci sualları əlavə edir / yeniləyir.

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
(10,'“Arşın mal alan” hansı janrda yazılıb?','Opera','Balet','Operetta','Simfoniya','C'),
(11,'Məşhur Azərbaycan dirijoru Niyazinin tam adı hansıdır?','Niyazi Zülfüqar oğlu Tağızadə-Hacıbəyov','Niyazi Məmmədov','Niyazi Əmirov','Niyazi Qarayev','A'),
(12,'“Bülbül” təxəllüsü ilə tanınan sənətkar hansı sahədə məşhurlaşıb?','Opera və vokal ifaçılığı','Rəssamlıq','Tar ifaçılığı','Bəstəkarlıq','A'),
(13,'“Qaynana” filmində mahnıları ilə yadda qalan məşhur müğənni kimdir?','Rəşid Behbudov','Şövkət Ələkbərova','Müslüm Maqomayev','Alim Qasımov','B'),
(14,'“Azərbaycan” mahnısının məşhur ifaçılarından biri kimdir?','Rəşid Behbudov','Bəhram Nəsibov','Aşıq Ələsgər','Hacıbaba Hüseynov','A'),
(15,'Muğam ifaçılığı ilə beynəlxalq səviyyədə tanınan xanəndə kimdir?','Alim Qasımov','Polad Bülbüloğlu','Emin Sabitoğlu','Oqtay Rəcəbov','A'),
(16,'Azərbaycan “Eurovision” mahnı müsabiqəsini hansı ildə qazanıb?','2009','2010','2011','2012','C'),
(17,'2011-ci ildə Azərbaycana “Eurovision” qələbəsi qazandıran duet hansıdır?','TuralTuranX','Ell & Nikki','Dihaj','Aysel & Arash','B'),
(18,'Azərbaycan Dövlət Himninin musiqisinin müəllifi kimdir?','Qara Qarayev','Üzeyir Hacıbəyli','Fikrət Əmirov','Tofiq Quliyev','B'),
(19,'Aşağıdakılardan hansı Azərbaycan muğamının adıdır?','Cahargah','Vals','Tango','Polka','A'),
(20,'“Mən səni araram” mahnısının bəstəkarı kimdir?','Emin Sabitoğlu','Tofiq Quliyev','Rauf Hacıyev','Cahangir Cahangirov','A')
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option)
where q.is_active = true
on conflict (quiz_id, question_no) do update set
question_text=excluded.question_text,
option_a=excluded.option_a,
option_b=excluded.option_b,
option_c=excluded.option_c,
option_d=excluded.option_d,
correct_option=excluded.correct_option;
