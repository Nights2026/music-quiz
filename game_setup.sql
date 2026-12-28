-- Azərbaycan Musiqi Quiz: canlı oyun mərhələsi
-- Supabase SQL Editor-də bu faylın hamısını bir dəfə Run edin.

create table if not exists public.quiz_live_questions (
  id bigserial primary key,
  quiz_id bigint not null references public.quizzes(id) on delete cascade,
  question_no integer not null,
  question_text text not null,
  option_a text not null,
  option_b text not null,
  option_c text not null,
  option_d text not null,
  correct_option text not null check (correct_option in ('A','B','C','D')),
  unique (quiz_id, question_no)
);

create table if not exists public.quiz_live_state (
  room_id bigint primary key references public.game_rooms(id) on delete cascade,
  question_no integer not null default 0,
  started boolean not null default false,
  finished boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.quiz_live_answers (
  id bigserial primary key,
  room_id bigint not null references public.game_rooms(id) on delete cascade,
  player_id bigint not null references public.players(id) on delete cascade,
  question_no integer not null,
  answer text not null check (answer in ('A','B','C','D')),
  is_correct boolean not null,
  created_at timestamptz not null default now(),
  unique (room_id, player_id, question_no)
);

alter table public.quiz_live_questions enable row level security;
alter table public.quiz_live_state enable row level security;
alter table public.quiz_live_answers enable row level security;

-- Test üçün 2 sual saxlanılır; 3-cü və sonrakı suallar silinir.
delete from public.quiz_live_questions where question_no > 2;
insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d, correct_option)
select q.id, v.question_no, v.question_text, v.option_a, v.option_b, v.option_c, v.option_d, v.correct_option
from public.quizzes q
cross join (values
(1,'“Sarı gəlin” hansı musiqi nümunəsidir?','Xalq mahnısı','Muğam','Rəqs musiqisi','Marş','A'),
(2,'Üzeyir Hacıbəylinin ilk operası hansıdır?','Koroğlu','Leyli və Məcnun','Əsli və Kərəm','Arşın mal alan','B')
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option)
where q.is_active = true
on conflict (quiz_id, question_no) do nothing;

create or replace function public.start_quiz_room(p_pin text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r public.game_rooms%rowtype; first_q jsonb;
begin
  select * into r from public.game_rooms where pin=p_pin and status='waiting' order by id desc limit 1;
  if not found then
    select * into r from public.game_rooms where pin=p_pin and status='active' order by id desc limit 1;
  end if;
  if not found then raise exception 'Otaq tapılmadı və ya artıq bağlanıb'; end if;
  if not exists(select 1 from public.quiz_live_questions where quiz_id=r.quiz_id) then
    raise exception 'Bu viktorina üçün suallar tapılmadı';
  end if;
  insert into public.quiz_live_state(room_id,question_no,started,finished)
  values(r.id,1,true,false)
  on conflict(room_id) do update set question_no=1,started=true,finished=false,updated_at=now();
  update public.game_rooms set status='active' where id=r.id;
  select jsonb_build_object('question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),'correct_option',correct_option)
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
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d))
  into q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',q);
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
  update public.quiz_live_state set question_no=question_no+1,updated_at=now()
    where room_id=r.id returning * into s;
  select jsonb_build_object('question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),'correct_option',correct_option)
  into next_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',next_q);
end $$;

create or replace function public.submit_quiz_answer(p_pin text,p_nickname text,p_answer text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r public.game_rooms%rowtype; s public.quiz_live_state%rowtype; p public.players%rowtype; correct text; ok boolean; inserted_id bigint;
begin
  if upper(p_answer) not in ('A','B','C','D') then raise exception 'Cavab A, B, C və ya D olmalıdır'; end if;
  select * into r from public.game_rooms where pin=p_pin and status='active' order by id desc limit 1;
  if not found then raise exception 'Oyun aktiv deyil'; end if;
  select * into s from public.quiz_live_state where room_id=r.id and started=true and finished=false;
  if not found then raise exception 'Aktiv sual yoxdur'; end if;
  select * into p from public.players where room_id=r.id and lower(nickname)=lower(trim(p_nickname)) order by id desc limit 1;
  if not found then raise exception 'İştirakçı tapılmadı'; end if;
  select correct_option into correct from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  ok := upper(p_answer)=correct;
  insert into public.quiz_live_answers(room_id,player_id,question_no,answer,is_correct)
  values(r.id,p.id,s.question_no,upper(p_answer),ok)
  on conflict(room_id,player_id,question_no) do nothing returning id into inserted_id;
  if inserted_id is null then return jsonb_build_object('accepted',false,'message','Bu suala artıq cavab vermisiniz'); end if;
  if ok then update public.players set score=coalesce(score,0)+1 where id=p.id; end if;
  return jsonb_build_object('accepted',true,'correct',ok);
end $$;

grant execute on function public.start_quiz_room(text) to anon, authenticated;
grant execute on function public.get_quiz_state(text) to anon, authenticated;
grant execute on function public.advance_quiz_question(text) to anon, authenticated;
grant execute on function public.submit_quiz_answer(text,text,text) to anon, authenticated;
