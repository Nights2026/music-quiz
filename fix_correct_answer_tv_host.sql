-- Hər sual üçün doğru cavabın TV və Aparıcı panellərinə ötürülməsi
-- Supabase SQL Editor-də bir dəfə Run edin.

create or replace function public.get_quiz_state(p_pin text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.game_rooms%rowtype;
  s public.quiz_live_state%rowtype;
  q jsonb;
begin
  select * into r
  from public.game_rooms
  where pin = p_pin
  order by id desc
  limit 1;

  if not found then
    raise exception 'Otaq tapılmadı';
  end if;

  select * into s
  from public.quiz_live_state
  where room_id = r.id;

  if not found or not s.started then
    return jsonb_build_object('state', 'waiting', 'room_id', r.id);
  end if;

  if s.finished then
    return jsonb_build_object('state', 'finished', 'room_id', r.id);
  end if;

  select jsonb_build_object(
    'question_no', question_no,
    'question', question_text,
    'options', jsonb_build_object(
      'A', option_a,
      'B', option_b,
      'C', option_c,
      'D', option_d
    ),
    'correct_option', correct_option
  )
  into q
  from public.quiz_live_questions
  where quiz_id = r.quiz_id
    and question_no = s.question_no;

  return jsonb_build_object(
    'state', 'active',
    'room_id', r.id,
    'current', q
  );
end;
$$;

grant execute on function public.get_quiz_state(text) to anon, authenticated;
