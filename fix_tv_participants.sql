-- TV panelində iştirakçı adlarının təhlükəsiz yüklənməsi
-- Supabase SQL Editor-də bu faylın hamısını seçib Run edin.

create or replace function public.get_tv_participants(p_pin text)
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
  where pin = trim(p_pin)
  order by id desc
  limit 1;

  if v_room_id is null then
    return jsonb_build_object('players', '[]'::jsonb);
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object('nickname', nickname)
      order by id
    ),
    '[]'::jsonb
  )
  into v_players
  from public.players
  where room_id = v_room_id;

  return jsonb_build_object('room_id', v_room_id, 'players', v_players);
end;
$$;

revoke all on function public.get_tv_participants(text) from public;
grant execute on function public.get_tv_participants(text) to anon, authenticated;
