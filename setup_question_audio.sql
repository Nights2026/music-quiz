-- Azərbaycan Musiqi Quiz: sual MP3-ləri üçün Supabase Storage
-- Supabase SQL Editor-də bütöv şəkildə bir dəfə Run edin.
-- MP3 fayllarını Storage > quiz-audio bucket-ə yükləyin.
-- audio_path sahəsinə bucket daxilində fayl yolu yazın (məs: sual-01.mp3).

alter table public.quiz_live_questions
  add column if not exists audio_path text,
  add column if not exists audio_start_seconds integer not null default 0;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('quiz-audio', 'quiz-audio', true, 20971520, array['audio/mpeg','audio/mp3','audio/mp4','audio/aac','audio/wav','audio/ogg'])
on conflict (id) do update set
  public = true,
  file_size_limit = 20971520,
  allowed_mime_types = excluded.allowed_mime_types;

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
  select jsonb_build_object(
    'question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,
    'audio_url',case when nullif(audio_path,'') is null then null else 'https://ymhzcqbaikrwygpcpzib.supabase.co/storage/v1/object/public/quiz-audio/' || audio_path end,
    'audio_start_seconds',audio_start_seconds
  ) into first_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=1;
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
  select jsonb_build_object(
    'question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,
    'audio_url',case when nullif(audio_path,'') is null then null else 'https://ymhzcqbaikrwygpcpzib.supabase.co/storage/v1/object/public/quiz-audio/' || audio_path end,
    'audio_start_seconds',audio_start_seconds
  ) into q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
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
  select jsonb_build_object(
    'question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,
    'audio_url',case when nullif(audio_path,'') is null then null else 'https://ymhzcqbaikrwygpcpzib.supabase.co/storage/v1/object/public/quiz-audio/' || audio_path end,
    'audio_start_seconds',audio_start_seconds
  ) into next_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',next_q);
end $$;

grant execute on function public.start_quiz_room(text) to anon, authenticated;
grant execute on function public.get_quiz_state(text) to anon, authenticated;
grant execute on function public.advance_quiz_question(text) to anon, authenticated;

-- Nümunə: MP3 yükləndikdən sonra sualın audio_path sahəsini belə təyin edin:
-- update public.quiz_live_questions set audio_path='sual-01.mp3', audio_start_seconds=0
-- where quiz_id=(select id from public.quizzes where is_active=true order by id limit 1)
--   and question_no=1;
