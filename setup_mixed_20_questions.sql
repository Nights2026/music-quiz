-- Azərbaycan Musiqi Quiz: 20 qarışıq sual (10 səsli + 10 səssiz)
-- Supabase SQL Editor-də bu faylı bütöv şəkildə bir dəfə Run edin.
-- Səsli fraqmentlər rəsmi YouTube embed pleyeri ilə TV panelində səslənir.

alter table public.quiz_live_questions
  add column if not exists question_type text not null default 'silent',
  add column if not exists youtube_video_id text,
  add column if not exists youtube_start_seconds integer not null default 0;

-- Mövcud sualları 20 suallıq yeni paketlə əvəz et.
delete from public.quiz_live_questions
where quiz_id in (select id from public.quizzes where is_active = true);

insert into public.quiz_live_questions
(quiz_id, question_no, question_text, option_a, option_b, option_c, option_d,
 correct_option, question_type, youtube_video_id, youtube_start_seconds)
select q.id, v.question_no, v.question_text, v.option_a, v.option_b, v.option_c, v.option_d,
       v.correct_option, v.question_type, v.youtube_video_id, v.youtube_start_seconds
from public.quizzes q
cross join (values
(1,'Bu mahnını kim ifa edir?','Röya və Miri Yusif','Miri Yusif solo','Röya solo','Zamiq və Röya','A','audio','4neyvl2sX6o',42),
(2,'Azərbaycan Avroviziyada ilk dəfə hansı ildə iştirak edib?','2007','2008','2009','2010','B','silent',null,0),
(3,'Bu mahnının ifaçısı kimdir?','Röya','Sevda Yahyayeva','Aygün Kazımova','Tünzalə Ağayeva','C','audio','drlRlN35dCk',38),
(4,'“Koroğlu” operasının bəstəkarı kimdir?','Qara Qarayev','Fikrət Əmirov','Üzeyir Hacıbəyli','Arif Məlikov','C','silent',null,0),
(5,'“Şımarık” mahnısını kim ifa edir?','Mustafa Sandal','Kenan Doğulu','Tarkan','Serdar Ortaç','C','audio','cpp69ghR1IM',48),
(6,'Queen qrupunun məşhur solisti kim olub?','Freddie Mercury','Elton John','Sting','Phil Collins','A','silent',null,0),
(7,'Bu mahnını kim ifa edir?','Röya','Aygün Kazımova','Nigar Camal','Sevda Ələkbərzadə','A','audio','jKCRjR2YKKY',52),
(8,'“Sarı gəlin” hansı musiqi nümunəsidir?','Xalq mahnısı','Marş','Opera ariyası','Rəqs musiqisi','A','silent',null,0),
(9,'Bu rok mahnısının ifaçısı hansı qrupdur?','The Beatles','Queen','ABBA','Bon Jovi','B','audio','-tJYN-eG1zk',32),
(10,'The Beatles qrupu hansı şəhərdə yaranıb?','London','Liverpool','Manchester','Birmingham','B','silent',null,0),
(11,'Bu mahnını kim ifa edir?','Adele','Rihanna','Beyoncé','Taylor Swift','A','audio','rYEDA3JcQqw',54),
(12,'Muğam ifasında əsas musiqi alətlərindən biri hansıdır?','Saksafon','Tar','Piano','Gitara','B','silent',null,0),
(13,'“Shape of You” mahnısının ifaçısı kimdir?','Justin Bieber','Bruno Mars','Shawn Mendes','Ed Sheeran','D','audio','JGwWNGJdvx8',45),
(14,'Azərbaycan Avroviziyada ilk dəfə hansı şəhərdə çıxış edib?','Oslo','Belqrad','Moskva','Düsseldorf','B','silent',null,0),
(15,'“Despacito” mahnısını kim ifa edir?','Luis Fonsi və Daddy Yankee','Enrique Iglesias','Ricky Martin','Maluma','A','audio','kJQP7kiw5Fk',58),
(16,'“Pop musiqisinin kralı” kimi tanınan ifaçı kimdir?','Elvis Presley','Freddie Mercury','Michael Jackson','Prince','C','silent',null,0),
(17,'“Waka Waka” mahnısının əsas ifaçısı kimdir?','Rihanna','Jennifer Lopez','Shakira','Alicia Keys','C','audio','pRpeEdMmmQ0',50),
(18,'“Yeddi gözəl” baletinin bəstəkarı kimdir?','Qara Qarayev','Üzeyir Hacıbəyli','Fikrət Əmirov','Vasif Adıgözəlov','A','silent',null,0),
(19,'“Dancing Queen” mahnısını hansı qrup ifa edir?','The Beatles','ABBA','Queen','Boney M.','B','audio','xFrGuyw1V8s',42),
(20,'“Despacito” mahnısı əsasən hansı dildə ifa olunur?','İtalyan','Portuqal','İngilis','İspan','D','silent',null,0)
) as v(question_no,question_text,option_a,option_b,option_c,option_d,correct_option,question_type,youtube_video_id,youtube_start_seconds)
where q.is_active = true
on conflict (quiz_id, question_no) do update set
 question_text=excluded.question_text,
 option_a=excluded.option_a,
 option_b=excluded.option_b,
 option_c=excluded.option_c,
 option_d=excluded.option_d,
 correct_option=excluded.correct_option,
 question_type=excluded.question_type,
 youtube_video_id=excluded.youtube_video_id,
 youtube_start_seconds=excluded.youtube_start_seconds;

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
  select jsonb_build_object(
    'question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,'question_type',question_type,
    'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
  into first_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=1;
  return jsonb_build_object('room_id',r.id,'state','started','current',first_q);
end $$;

-- İştirakçı üçün düzgün cavab bu RPC-də gizli saxlanılır.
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
    'question_type',question_type)
  into q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',q,'room_id',r.id);
end $$;

-- Yalnız TV ekranının çağırdığı RPC: düzgün cavab və musiqi məlumatı daxildir.
create or replace function public.get_tv_quiz_state(p_pin text)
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
    'correct_option',correct_option,'question_type',question_type,
    'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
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
  update public.quiz_live_state set question_no=question_no+1,updated_at=now()
    where room_id=r.id returning * into s;
  select jsonb_build_object(
    'question_no',question_no,'question',question_text,
    'options',jsonb_build_object('A',option_a,'B',option_b,'C',option_c,'D',option_d),
    'correct_option',correct_option,'question_type',question_type,
    'youtube_video_id',youtube_video_id,'youtube_start_seconds',youtube_start_seconds)
  into next_q from public.quiz_live_questions where quiz_id=r.quiz_id and question_no=s.question_no;
  return jsonb_build_object('state','active','current',next_q);
end $$;

grant execute on function public.start_quiz_room(text) to anon, authenticated;
grant execute on function public.get_quiz_state(text) to anon, authenticated;
grant execute on function public.get_tv_quiz_state(text) to anon, authenticated;
grant execute on function public.advance_quiz_question(text) to anon, authenticated;
