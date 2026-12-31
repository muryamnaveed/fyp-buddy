create or replace function only_uol() returns trigger language plpgsql as $$
begin
 if new.email is null or lower(new.email) !~ '^[^@[:space:]]+@student[.]uol[.]edu[.]pk$' then
  raise exception 'Only UOL student emails are allowed';
 end if;
 return new;
end $$;
drop trigger if exists only_uol_email on auth.users;
create trigger only_uol_email before insert or update of email on auth.users
for each row execute function only_uol();
