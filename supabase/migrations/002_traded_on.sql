-- 거래일 입력 (사놓고 공시를 늦게 하는 경우). 이미 운영 중인 DB에 한 번 실행.
-- schema.sql에도 같은 내용이 들어 있어 새로 설치할 때는 따로 실행할 필요 없음.

alter table posts add column if not exists traded_on date;

-- 비어 있으면 한국 날짜로 오늘. 미래 날짜, 1년보다 오래된 날짜는 거부.
create or replace function fill_author() returns trigger
language plpgsql security definer set search_path = public as $$
declare rid uuid; today date := (now() at time zone 'Asia/Seoul')::date;
begin
  new.user_id := auth.uid();
  if tg_table_name = 'posts' then
    rid := new.room_id;
    new.traded_on := coalesce(new.traded_on, today);
    if new.traded_on > today or new.traded_on < today - 366 then
      raise exception 'invalid trade date';
    end if;
  else
    select room_id into rid from posts where id = new.post_id;
  end if;
  select nickname into new.nickname from members where room_id = rid and user_id = auth.uid();
  if new.nickname is null then raise exception 'not a member'; end if;
  return new;
end $$;
