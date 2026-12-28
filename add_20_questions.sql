-- Azərbaycan Musiqi Quiz: yalnız 1 sual saxlanılır
-- Supabase SQL Editor-də bu faylı bütöv Run edin.
-- Aktiv viktorinada 1-ci sual saxlanılır, 2-ci və sonrakı suallar silinir.

delete from public.quiz_live_questions
where quiz_id in (select id from public.quizzes where is_active = true)
  and question_no > 1;

insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d, correct_option)
select q.id, 1,
       'Azərbaycan “Eurovision” mahnı müsabiqəsində ilk dəfə hansı ildə iştirak edib?',
       '2005', '2007', '2008', '2010', 'C'
from public.quizzes q
where q.is_active = true
on conflict (quiz_id, question_no) do update set
question_text = excluded.question_text,
option_a = excluded.option_a,
option_b = excluded.option_b,
option_c = excluded.option_c,
option_d = excluded.option_d,
correct_option = excluded.correct_option;
