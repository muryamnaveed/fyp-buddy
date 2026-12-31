create table if not exists blocks(blocker uuid references auth.users on delete cascade, target uuid references auth.users on delete cascade, primary key(blocker,target));
create table if not exists reports(id bigint generated always as identity primary key, reporter uuid default auth.uid() references auth.users on delete set null, target uuid not null, reason text not null check(length(reason) between 3 and 300), created_at timestamptz default now());
alter table blocks enable row level security;
alter table reports enable row level security;
revoke all on blocks, reports from anon, authenticated;
grant insert(target,reason) on reports to authenticated;
create policy rep on reports for insert to authenticated with check(reporter=auth.uid());

create or replace function blocked(other uuid) returns boolean language sql security definer set search_path=public stable as
$$ select exists(select 1 from blocks where (blocker=auth.uid() and target=other) or (target=auth.uid() and blocker=other)) $$;
drop policy a on profiles;
create policy a on profiles for select to authenticated using(id=auth.uid() or team_id=my_team() or not blocked(id));
drop policy g on requests;
create policy g on requests for insert to authenticated with check(sender=auth.uid() and not blocked(receiver));

create or replace function block_user(other uuid) returns void language plpgsql security definer set search_path=public as $$
begin
 insert into blocks values(auth.uid(),other) on conflict do nothing;
 delete from requests where (sender=auth.uid() and receiver=other) or (receiver=auth.uid() and sender=other);
end $$;

create or replace function accept_request(req bigint) returns void language plpgsql security definer set search_path=public as $$
declare s profiles; r profiles; sn int; rn int;
begin
 perform pg_advisory_xact_lock(1);
 select p.* into s from requests q join profiles p on p.id=q.sender where q.id=req and q.receiver=auth.uid();
 if s.id is null then raise exception 'Request not found'; end if;
 select * into r from profiles where id=auth.uid();
 select count(*) into sn from profiles where team_id=s.team_id;
 select count(*) into rn from profiles where team_id=r.team_id;
 if s.closed or r.closed or s.team_id=r.team_id or sn+rn>3 then raise exception 'Team is full or closed'; end if;
 if exists(select 1 from blocks b join profiles x on x.id=b.blocker join profiles y on y.id=b.target
   where x.team_id in(s.team_id,r.team_id) and y.team_id in(s.team_id,r.team_id)) then raise exception 'These teams cannot join'; end if;
 update profiles set team_id=r.team_id, closed=(sn+rn=3) where team_id in(s.team_id,r.team_id);
 delete from requests where id=req;
end $$;

create or replace function delete_me() returns void language plpgsql security definer set search_path=public as $$
begin
 update profiles set closed=false where team_id=my_team();
 delete from auth.users where id=auth.uid();
end $$;
revoke execute on function block_user, delete_me from public, anon;
grant execute on function block_user, delete_me, blocked to authenticated;
