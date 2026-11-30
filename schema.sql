-- Ethan v Trevor predictions: database tables and rules
-- Paste this whole file into Supabase > SQL Editor > New query, then press Run.
-- BEFORE running: change the two email addresses in the "players" insert near the bottom.

-- ---------- tables ----------
create table if not exists fixtures (
  id          text primary key,              -- e.g. 2026-12-05-middlesbrough-derby-county
  match_date  date not null,                 -- UK date
  kick_off    text,                          -- UK time 'HH:MM', null if not confirmed
  league      text not null,                 -- Premier League, Championship, FA Cup, Carabao Cup ...
  home        text not null,
  away        text not null,
  home_score  int,
  away_score  int,
  ovr_ethan   int,                           -- manual points override (old sheet), normally null
  ovr_trevor  int,
  ext_id      bigint unique,                 -- football-data.org match id, filled by the updater
  updated_at  timestamptz not null default now()
);

create table if not exists preds (
  fixture_id  text not null references fixtures(id) on delete cascade,
  who         text not null check (who in ('ethan','trevor')),
  h           int  not null check (h between 0 and 20),
  a           int  not null check (a between 0 and 20),
  updated_at  timestamptz not null default now(),
  primary key (fixture_id, who)
);

create table if not exists locks (
  week        date not null,                 -- the Monday of the week
  who         text not null check (who in ('ethan','trevor')),
  locked_at   timestamptz not null default now(),
  primary key (week, who)
);

create table if not exists players (
  email     text primary key,
  who       text not null unique check (who in ('ethan','trevor')),
  is_admin  boolean not null default false
);

-- ---------- helpers ----------
create or replace function week_of(d date) returns date
language sql immutable as $$ select (d - (extract(isodow from d)::int - 1))::date $$;

create or replace function kickoff_at(d date, t text) returns timestamptz
language sql stable as $$ select ((d + coalesce(nullif(t,''),'12:00')::time) at time zone 'Europe/London') $$;

create or replace function my_who() returns text
language sql stable security definer set search_path = public as $$
  select who from players where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
$$;

create or replace function i_am_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from players where lower(email) = lower(coalesce(auth.jwt() ->> 'email',''))), false)
$$;

create or replace function has_locked(p_who text, p_week date) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from locks where who = p_who and week = p_week)
$$;

-- can a pick for this fixture still be changed by this player?
create or replace function pick_open(p_fixture text, p_who text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from fixtures f
    where f.id = p_fixture
      and f.home_score is null
      and now() < kickoff_at(f.match_date, f.kick_off)
      and not has_locked(p_who, week_of(f.match_date))
  )
$$;

-- may the current viewer see this pick?
create or replace function pick_visible(p_fixture text, p_who text) returns boolean
language sql stable security definer set search_path = public as $$
  select p_who = my_who()
      or exists (
        select 1 from fixtures f
        where f.id = p_fixture
          and ( f.home_score is not null
             or now() >= kickoff_at(f.match_date, f.kick_off)
             or ( my_who() is not null
                  and has_locked(my_who(), week_of(f.match_date))
                  and has_locked(p_who, week_of(f.match_date)) ) )
      )
$$;

-- who am I (for the website)
create or replace function me() returns table(who text, is_admin boolean)
language sql stable security definer set search_path = public as $$
  select who, is_admin from players where lower(email) = lower(coalesce(auth.jwt() ->> 'email',''))
$$;

-- ---------- row-level security ----------
alter table fixtures enable row level security;
alter table preds    enable row level security;
alter table locks    enable row level security;
alter table players  enable row level security;   -- no policies: emails are never readable from the site

drop policy if exists fx_read  on fixtures;
drop policy if exists fx_write on fixtures;
create policy fx_read  on fixtures for select using (true);
create policy fx_write on fixtures for all to authenticated using (i_am_admin()) with check (i_am_admin());

drop policy if exists pr_read   on preds;
drop policy if exists pr_insert on preds;
drop policy if exists pr_update on preds;
create policy pr_read   on preds for select using (pick_visible(fixture_id, who));
create policy pr_insert on preds for insert to authenticated
  with check (who = my_who() and pick_open(fixture_id, who));
create policy pr_update on preds for update to authenticated
  using (who = my_who() and pick_open(fixture_id, who))
  with check (who = my_who() and pick_open(fixture_id, who));
-- no delete policy: picks can't be deleted from the site

drop policy if exists lk_read   on locks;
drop policy if exists lk_insert on locks;
create policy lk_read   on locks for select using (true);
create policy lk_insert on locks for insert to authenticated with check (who = my_who());
-- no update/delete policy: once locked, a week stays locked

grant execute on function me() to anon, authenticated;

-- ---------- the two players ----------
-- CHANGE THESE to the email addresses you and Trevor will sign up with.
insert into players (email, who, is_admin) values
  ('ethanbrown9825@gmail.com', 'ethan',  true),
  ('tdb542@hotmail.com',       'trevor', false)
on conflict (who) do update set email = excluded.email, is_admin = excluded.is_admin;
