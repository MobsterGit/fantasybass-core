begin;
-- Supabase Auth owns credentials. No passwords in application tables.
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null check (char_length(trim(display_name)) between 2 and 40),
 created_at timestamptz not null default now()
);
create table public.circuits (id bigint generated always as identity primary key, name text not null unique);
create table public.seasons (id bigint generated always as identity primary key, circuit_id bigint not null references public.circuits, year integer not null, unique(circuit_id,year));
create table public.anglers (id bigint generated always as identity primary key, name text not null);
create table public.rule_versions (id bigint generated always as identity primary key, name text not null unique, parameters jsonb not null check(jsonb_typeof(parameters)='object'));
create table public.tournaments (id bigint generated always as identity primary key, season_id bigint not null references public.seasons, rule_version_id bigint references public.rule_versions, name text not null, opens_at timestamptz not null, locks_at timestamptz not null, status text not null default 'draft' check(status in ('draft','open','locked','final')), check(opens_at<locks_at));
create table public.eligible_anglers (tournament_id bigint references public.tournaments, angler_id bigint references public.anglers, primary key(tournament_id,angler_id));
create table public.entries (id bigint generated always as identity primary key, user_id uuid not null references public.profiles on delete cascade, tournament_id bigint not null references public.tournaments, big_bass_oz integer not null check(big_bass_oz>=0), submitted_at timestamptz not null default now(), unique(user_id,tournament_id), unique(id,tournament_id));
create table public.predictions (entry_id bigint not null, tournament_id bigint not null, angler_id bigint not null, position smallint not null check(position between 1 and 10), primary key(entry_id,position), unique(entry_id,angler_id), foreign key(entry_id,tournament_id) references public.entries(id,tournament_id) on delete cascade, foreign key(tournament_id,angler_id) references public.eligible_anglers);
create table public.results (tournament_id bigint not null, angler_id bigint not null, finish integer not null check(finish>0), weight_oz integer check(weight_oz>=0), fish_count integer check(fish_count>=0), primary key(tournament_id,angler_id), foreign key(tournament_id,angler_id) references public.eligible_anglers);
create table public.scoring_runs (id bigint generated always as identity primary key, tournament_id bigint not null references public.tournaments, rule_version_id bigint not null references public.rule_versions, created_at timestamptz not null default now(), published boolean not null default false, unique(id,tournament_id));
create table public.scores (run_id bigint not null, entry_id bigint not null, tournament_id bigint not null, points numeric not null, breakdown jsonb not null, primary key(run_id,entry_id), foreign key(run_id,tournament_id) references public.scoring_runs(id,tournament_id), foreign key(entry_id,tournament_id) references public.entries(id,tournament_id) on delete cascade);
create index entries_event_idx on public.entries(tournament_id);
create index predictions_event_idx on public.predictions(tournament_id,angler_id);
create index scores_ranking_idx on public.scores(run_id,points desc);
-- Deny client writes by default. Only own profile is client-writable.
do $$ declare t text; begin
 foreach t in array array['profiles','circuits','seasons','anglers','rule_versions','tournaments','eligible_anglers','entries','predictions','results','scoring_runs','scores'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon, authenticated',t);
 end loop;
end $$;
grant select,insert,update on public.profiles to authenticated;
create policy profile_read on public.profiles for select to authenticated using(id=(select auth.uid()));
create policy profile_insert on public.profiles for insert to authenticated with check(id=(select auth.uid()));
create policy profile_update on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
grant select on public.circuits,public.seasons,public.anglers,public.tournaments,public.eligible_anglers to authenticated;
create policy circuits_read on public.circuits for select to authenticated using(true);
create policy seasons_read on public.seasons for select to authenticated using(true);
create policy anglers_read on public.anglers for select to authenticated using(true);
create policy tournaments_read on public.tournaments for select to authenticated using(status<>'draft');
create policy eligibility_read on public.eligible_anglers for select to authenticated using(exists(select 1 from public.tournaments t where t.id=tournament_id and t.status<>'draft'));
grant select on public.entries,public.predictions to authenticated;
create policy entries_read on public.entries for select to authenticated using(user_id=(select auth.uid()));
create policy picks_read on public.predictions for select to authenticated using(exists(select 1 from public.entries e where e.id=entry_id and e.user_id=(select auth.uid())));
-- Submissions, official results, scoring and publication require a future trusted API.
commit;
