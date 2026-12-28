-- Musiqi fraqmentli 2 sınaq sualı
-- Supabase SQL Editor-də bütöv şəkildə Run edin.

alter table public.quiz_live_questions
  add column if not exists youtube_video_id text,
  add column if not exists youtube_start_seconds integer not null default 0;

delete from public.quiz_live_questions
where quiz_id in (select id from public.quizzes where is_active = true)
  and question_no > 2;

insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d, correct_option, youtube_video_id, youtube_start_seconds)
select q.id, v.question_no, v.question_text, v.option_a, v.option_b, v.option_c, v.option_d, v.correct_option, v.youtube_video_id, v.youtube_start_seconds
from public.quizzes q
cross join (values
(1,'Bu mahnını kim ifa edir?','Safura','AySel & Arash','Samra','Dihaj','B','HmA82DlI-Pc',45),
(2,'Bu mahnını kim ifa edir?','Röya','Aysel','Safura','Tünzalə','C','YubbH2wa3DE',45)
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option,youtube_video_id,youtube_start_seconds)
where q.is_active = true
on conflict (quiz_id, question_no) do update set
 question_text=excluded.question_text,
 option_a=excluded.option_a,
 option_b=excluded.option_b,
 option_c=excluded.option_c,
 option_d=excluded.option_d,
 correct_option=excluded.correct_option,
 youtube_video_id=excluded.youtube_video_id,
 youtube_start_seconds=excluded.youtube_start_seconds;

create or replace function public.start_quiz_room(p_pin text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r public.game_rooms%rowtype; first_q jsonb;
begin
  select * into r from public.game_rooms where pin=p_pin and status='waiting' order by id desc limit 1;
  if not found then select * into r from public.game_rooms where pin=p_pin and status='active' order by id desc limit 1; end if;
  if not found then raise exception 'Otaq tapılmadı və ya artıq bağlanıb'; end if;
  if not exists(select 1 from public.quiz_live_questions where quiz_id=r.quiz_id) then raise exception 'Bu viktorina üçün suallar tapılmadı'; end if;
  insert into public.quiz_live_state(room_id,question_no,started,finished) values(r.id,1,true,false)
  on conflict(room_id) do update set question_no=1,started=true,finished=false,updated_at=now();
  update public.game_rooms set status='active' where id=r.id;
  select jsonb_build_object('question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
  into first_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=1;
  return jsonb_build_object('room_id',r.id,'state','started','current',first_q);
end $$;

create or replace function public.get_quiz_state(p_pin text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r public.game_rooms%rowtype; s public.quiz_live_state%rowtype; q jsonb;
begin
  select * into r from public.game_rooms where pin=p_pin order by id desc limit 1;
  if not found then raise exception 'Otaq tapılmadı'; end if;
  select * into s from public.quiz_live_state where room_id=r.id;
  if not found or not s.started then return jsonb_build_object('state','waiting'); end if;
  if s.finished then return jsonb_build_object('state','finished'); end if;
  select jsonb_build_object('question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
  into q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',q,'room_id',r.id);
end $$;

create or replace function public.advance_quiz_question(p_pin text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r public.game_rooms%rowtype; s public.quiz_live_state%rowtype; max_q integer; next_q jsonb;
begin
  select * into r from public.game_rooms where pin=p_pin and status='active' order by id desc limit 1;
  if not found then raise exception 'Aktiv otaq tapılmadı'; end if;
  select * into s from public.quiz_live_state where room_id=r.id;
  select max(question_no) into max_q from public.quiz_live_questions where quiz_id=r.quiz_id;
  if s.question_no >= max_q then
    update public.quiz_live_state set finished=true,updated_at=now() where room_id=r.id;
    update public.game_rooms set status='finished' where id=r.id;
    return jsonb_build_object('state','finished');
  end if;
  update public.quiz_live_state set question_no=question_no+1,updated_at=now() where room_id=r.id returning * into s;
  select jsonb_build_object('question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
  into next_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',next_q);
end $$;

grant execute on function public.start_quiz_room(text) to anon, authenticated;
grant execute on function public.get_quiz_state(text) to anon, authenticated;
grant execute on function public.advance_quiz_question(text) to anon, authenticated;
