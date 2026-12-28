-- TV yekun nəticələrinin təhlükəsiz yüklənməsi
create or replace function public.get_quiz_results(p_pin text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room_id bigint;
  v_players jsonb;
begin
  select id into v_room_id
  from public.game_rooms
  where pin = p_pin
  order by id desc
  limit 1;

  if v_room_id is null then
    raise exception 'Otaq tapılmadı';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'nickname', nickname,
        'score', coalesce(score, 0)
      )
      order by coalesce(score, 0) desc, nickname asc
    ),
    '[]'::jsonb
  )
  into v_players
  from public.players
  where room_id = v_room_id;

  return jsonb_build_object('players', v_players);
end;
$$;

grant execute on function public.get_quiz_results(text) to anon, authenticated;
