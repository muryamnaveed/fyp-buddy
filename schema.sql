create table profiles(id uuid primary key references auth.users on delete cascade,
 name text not null check(length(name) between 1 and 40), university text not null check(length(university)<80),
 skill text not null, interest text not null, free_time text not null,
 team_id uuid not null default gen_random_uuid(), closed boolean not null default false);
create table contacts(id uuid primary key references auth.users on delete cascade, contact text not null check(length(contact)<100));
create table requests(id bigint generated always as identity primary key,
 sender uuid not null references profiles on delete cascade, receiver uuid not null references profiles on delete cascade,
 check(sender<>receiver), unique(sender,receiver));
create function my_team() returns uuid language sql security definer set search_path=public stable as
$$ select team_id from profiles where id=auth.uid() $$;
alter table profiles enable row level security;
alter table contacts enable row level security;
alter table requests enable row level security;
revoke insert,update on profiles,requests from anon,authenticated;
grant insert(id,name,university,skill,interest,free_time), update(id,name,university,skill,interest,free_time) on profiles to authenticated;
grant insert(sender,receiver) on requests to authenticated;
create policy a on profiles for select to authenticated using(true);
create policy b on profiles for insert to authenticated with check(id=auth.uid());
create policy c on profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy d on contacts for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy e on contacts for select to authenticated using(id in(select id from profiles where team_id=my_team()));
create policy f on requests for select to authenticated using(auth.uid() in(sender,receiver));
create policy g on requests for insert to authenticated with check(sender=auth.uid());
create policy h on requests for delete to authenticated using(auth.uid() in(sender,receiver));

create function accept_request(req bigint) returns void language plpgsql security definer set search_path=public as $$
declare s profiles; r profiles; sn int; rn int;
begin
 perform pg_advisory_xact_lock(1);
 select p.* into s from requests q join profiles p on p.id=q.sender where q.id=req and q.receiver=auth.uid();
 if s.id is null then raise exception 'Request not found'; end if;
 select * into r from profiles where id=auth.uid();
 select count(*) into sn from profiles where team_id=s.team_id;
 select count(*) into rn from profiles where team_id=r.team_id;
 if s.closed or r.closed or s.team_id=r.team_id or sn+rn>3 then raise exception 'Team is full or closed'; end if;
 update profiles set team_id=r.team_id, closed=(sn+rn=3) where team_id in(s.team_id,r.team_id);
 delete from requests where id=req;
end $$;
create function set_closed(v boolean) returns void language sql security definer set search_path=public as
$$ update profiles set closed=v where team_id=my_team() $$;
create function leave_team() returns void language plpgsql security definer set search_path=public as $$
begin
 perform pg_advisory_xact_lock(1);
 update profiles set closed=false where team_id=my_team();
 update profiles set team_id=gen_random_uuid() where id=auth.uid();
end $$;
revoke execute on function accept_request,set_closed,leave_team from public,anon;
grant execute on function accept_request,set_closed,leave_team to authenticated;
grant usage on schema public to authenticated;
grant select on profiles, contacts, requests to authenticated;
grant insert, update on contacts to authenticated;
grant delete on requests to authenticated;
