alter table profiles add column if not exists bio text check(length(bio)<=160), add column if not exists portfolio text check(length(portfolio)<=200);
grant insert(bio,portfolio), update(bio,portfolio) on profiles to authenticated;
