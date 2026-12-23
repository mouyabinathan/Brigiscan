-- =============================================================================
-- Brigi+ Scan — Migration initiale Supabase (PostgreSQL + RLS + RPC)
-- Conforme au cahier des charges v2.0 (§4.5, §4.6, §6.1–6.4, EB-03, EB-04, EB-07)
-- =============================================================================

-- Extension requise pour gen_random_uuid() (déjà active sur Supabase)
create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. TABLES (§4.5)
-- -----------------------------------------------------------------------------

-- Profils utilisateurs liés à auth.users
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  role text not null default 'student'
    check (role in ('student', 'teacher', 'admin')),
  avatar_url text,
  created_at timestamptz not null default now()
);

-- Catalogue des drones (§4.1)
create table if not exists public.drones (
  id text primary key,
  name text not null,
  label text not null,
  description text not null,
  endurance_min integer not null check (endurance_min > 0),
  speed_kmh integer not null check (speed_kmh > 0),
  camera_mp integer not null check (camera_mp > 0),
  rotors integer not null check (rotors in (4, 6, 8)),
  active boolean not null default true
);

-- Configuration des fermes en JSON (§4.4)
create table if not exists public.farms (
  id text primary key,
  name text not null,
  config jsonb not null default '{}'::jsonb
);

-- Historique des vols (id UUID généré côté client pour éviter les doublons hors ligne — EF-125)
create table if not exists public.flights (
  id uuid primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  drone_id text not null references public.drones (id),
  farm_id text not null references public.farms (id),
  started_at timestamptz not null,
  ended_at timestamptz,
  duration_s integer not null default 0 check (duration_s >= 0),
  distance_m double precision not null default 0 check (distance_m >= 0),
  battery_start integer not null check (battery_start between 0 and 100),
  battery_end integer check (battery_end between 0 and 100),
  status text not null
    check (status in ('completed', 'abandoned', 'landed_low_battery'))
);

-- Détections d'anomalies liées à un vol (§3.8 & §4.5)
create table if not exists public.detections (
  id uuid primary key default gen_random_uuid(),
  flight_id uuid not null references public.flights (id) on delete cascade,
  type text not null check (type in ('pest', 'unhealthy', 'other')),
  field_name text not null,
  position jsonb not null default '{}'::jsonb,
  detected_at timestamptz not null default now()
);

-- Annonce d'anniversaire annuelle pilotée par le serveur (§4.6, EF-101)
create table if not exists public.announcements (
  id text primary key,
  title text not null,
  name text not null,
  message text not null,
  month integer not null check (month between 1 and 12),
  day integer not null check (day between 1 and 31),
  enabled boolean not null default true
);

-- Index utiles pour les listes et jointures
create index if not exists idx_flights_user_started_at
  on public.flights (user_id, started_at desc);
create index if not exists idx_detections_flight_id
  on public.detections (flight_id);

-- -----------------------------------------------------------------------------
-- 2. FONCTIONS HELPER (SECURITY DEFINER pour éviter la récursion RLS)
-- -----------------------------------------------------------------------------

create or replace function public.is_teacher_or_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role in ('teacher', 'admin')
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'admin'
  );
$$;

grant execute on function public.is_teacher_or_admin() to authenticated;
grant execute on function public.is_admin() to authenticated;

-- -----------------------------------------------------------------------------
-- 3. TRIGGERS (création auto du profil + protection du champ role)
-- -----------------------------------------------------------------------------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, role)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), split_part(new.email, '@', 1)),
    'student'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Empêche un étudiant ou enseignant de modifier lui-même son rôle via l'API
create or replace function public.prevent_role_self_escalation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.role is distinct from old.role
     and auth.uid() is not null
     and not public.is_admin() then
    raise exception 'Permission refusée : seul un administrateur peut modifier le rôle.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_role_self_escalation on public.profiles;
create trigger trg_prevent_role_self_escalation
  before update on public.profiles
  for each row execute function public.prevent_role_self_escalation();

-- -----------------------------------------------------------------------------
-- 4. ROW LEVEL SECURITY (RLS) SUR TOUTES LES TABLES (EB-04)
-- -----------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.drones enable row level security;
alter table public.farms enable row level security;
alter table public.flights enable row level security;
alter table public.detections enable row level security;
alter table public.announcements enable row level security;

-- profiles : chacun lit et modifie son profil ; enseignant/admin lit tout
drop policy if exists "profiles_select_own_or_teacher" on public.profiles;
create policy "profiles_select_own_or_teacher"
  on public.profiles for select
  to authenticated
  using (id = auth.uid() or public.is_teacher_or_admin());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- drones : lecture pour tous ; écriture admin uniquement
drop policy if exists "drones_select_all" on public.drones;
create policy "drones_select_all"
  on public.drones for select
  to anon, authenticated
  using (true);

drop policy if exists "drones_write_admin" on public.drones;
create policy "drones_write_admin"
  on public.drones for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- farms : lecture pour tous ; écriture admin uniquement
drop policy if exists "farms_select_all" on public.farms;
create policy "farms_select_all"
  on public.farms for select
  to anon, authenticated
  using (true);

drop policy if exists "farms_write_admin" on public.farms;
create policy "farms_write_admin"
  on public.farms for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- announcements : lecture publique (y compris avant connexion — EF-101) ; écriture admin
drop policy if exists "announcements_select_public" on public.announcements;
create policy "announcements_select_public"
  on public.announcements for select
  to anon, authenticated
  using (true);

drop policy if exists "announcements_write_admin" on public.announcements;
create policy "announcements_write_admin"
  on public.announcements for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- flights : propriétaire lit/crée/supprime ses vols ; enseignant/admin lit tout (lecture seule)
drop policy if exists "flights_select_own_or_teacher" on public.flights;
create policy "flights_select_own_or_teacher"
  on public.flights for select
  to authenticated
  using (user_id = auth.uid() or public.is_teacher_or_admin());

drop policy if exists "flights_insert_own" on public.flights;
create policy "flights_insert_own"
  on public.flights for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "flights_delete_own" on public.flights;
create policy "flights_delete_own"
  on public.flights for delete
  to authenticated
  using (user_id = auth.uid());

-- detections : accès via le propriétaire du vol ; lecture pour enseignant/admin
drop policy if exists "detections_select_own_or_teacher" on public.detections;
create policy "detections_select_own_or_teacher"
  on public.detections for select
  to authenticated
  using (
    exists (
      select 1
      from public.flights f
      where f.id = flight_id
        and (f.user_id = auth.uid() or public.is_teacher_or_admin())
    )
  );

drop policy if exists "detections_insert_own" on public.detections;
create policy "detections_insert_own"
  on public.detections for insert
  to authenticated
  with check (
    exists (
      select 1
      from public.flights f
      where f.id = flight_id
        and f.user_id = auth.uid()
    )
  );

drop policy if exists "detections_delete_own" on public.detections;
create policy "detections_delete_own"
  on public.detections for delete
  to authenticated
  using (
    exists (
      select 1
      from public.flights f
      where f.id = flight_id
        and f.user_id = auth.uid()
    )
  );

-- -----------------------------------------------------------------------------
-- 5. FONCTION RPC DE STATISTIQUES (EB-07)
-- -----------------------------------------------------------------------------

create or replace function public.get_my_flight_stats()
returns table (
  total_flights bigint,
  total_duration_s bigint,
  total_distance_m double precision,
  pest_count bigint,
  unhealthy_count bigint,
  other_count bigint
)
language sql
stable
security invoker
set search_path = ''
as $$
  with my_flights as (
    select id, duration_s, distance_m
    from public.flights
    where user_id = auth.uid()
  ),
  my_detections as (
    select d.type
    from public.detections d
    inner join my_flights f on f.id = d.flight_id
  )
  select
    (select count(*) from my_flights)::bigint as total_flights,
    coalesce((select sum(duration_s) from my_flights), 0)::bigint as total_duration_s,
    coalesce((select sum(distance_m) from my_flights), 0)::double precision as total_distance_m,
    (select count(*) from my_detections where type = 'pest')::bigint as pest_count,
    (select count(*) from my_detections where type = 'unhealthy')::bigint as unhealthy_count,
    (select count(*) from my_detections where type = 'other')::bigint as other_count;
$$;

grant execute on function public.get_my_flight_stats() to authenticated;
