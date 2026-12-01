create extension if not exists pgcrypto;

-- ============================================================
-- STANDARD PLANNER - MULTI-ORGANIZATION DATABASE (HARDENED)
-- Fresh-install / reset script with safe UUID casting & debug check.
-- WARNING: Drops Standard Planner tables before recreating them.
-- ============================================================

drop table if exists public.meeting_actions cascade;
drop table if exists public.milestones cascade;
drop table if exists public.activity_history cascade;
drop table if exists public.activity_clarifications cascade;
drop table if exists public.activities cascade;
drop table if exists public.projects cascade;
drop table if exists public.profiles cascade;
drop table if exists public.organizations cascade;

drop function if exists public.handle_new_user() cascade;
drop function if exists public.set_activity_defaults() cascade;
drop function if exists public.protect_activity_assignment_fields() cascade;
drop function if exists public.resolve_login_email(text, text) cascade;
drop function if exists public.my_org_id() cascade;
drop function if exists public.my_role() cascade;
drop function if exists public.is_master() cascade;
drop function if exists public.is_org_admin() cascade;
drop function if exists public.is_manager() cascade;
drop function if exists public.current_uid() cascade;

-- ============================================================
-- TABLES
-- ============================================================
create table public.organizations(
  id uuid primary key default gen_random_uuid(),
  name text not null,
  login_name text not null unique,
  default_user_organization_name text not null,
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.profiles(
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid references public.organizations(id) on delete set null,
  full_name text not null default '',
  email text,
  login_id text unique,
  role text not null default 'employee' check(role in('master','organization_admin','manager','employee')),
  department text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.projects(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  description text,
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(organization_id,name)
);

create table public.activities(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  activity_id text not null,
  title text not null,
  description text,
  activity_type text not null default 'Own' check(activity_type in('Own','Assign to Others')),
  project_id uuid references public.projects(id) on delete set null,
  department text,
  created_by uuid not null references auth.users(id),
  assigned_by uuid not null references auth.users(id),
  assigned_to uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  assignment_acknowledged_at timestamptz,
  planned_start timestamptz,
  target_completion timestamptz not null,
  priority text not null default 'Medium' check(priority in('Critical','High','Medium','Low')),
  planned_hours numeric(10,2) default 0,
  dependencies text,
  instructions text,
  status text not null default 'Not Started',
  progress integer not null default 0 check(progress between 0 and 100),
  action_taken text,
  remarks text,
  support_required text,
  actual_hours numeric(10,2) default 0,
  actual_start timestamptz,
  actual_completion timestamptz,
  evidence_url text,
  updated_at timestamptz not null default now(),
  unique(organization_id,activity_id)
);

create table public.activity_clarifications(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  activity_id uuid not null references public.activities(id) on delete cascade,
  raised_by uuid not null references auth.users(id),
  assignee_id uuid not null references auth.users(id),
  question text not null,
  response text,
  responded_by uuid references auth.users(id),
  responded_at timestamptz,
  status text not null default 'Open' check(status in('Open','Responded','Closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.activity_history(
  id bigint generated always as identity primary key,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  activity_id uuid not null references public.activities(id) on delete cascade,
  changed_by uuid not null references auth.users(id),
  action text not null,
  old_value text,
  new_value text,
  remarks text,
  changed_at timestamptz not null default now()
);

create table public.milestones(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid references public.projects(id) on delete set null,
  name text not null,
  target_date timestamptz,
  status text not null default 'Open',
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.meeting_actions(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  meeting_date timestamptz default now(),
  action text not null,
  owner_name text,
  target_date timestamptz,
  status text not null default 'Open',
  remarks text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

-- ============================================================
-- SECURITY HELPERS (Safe UUID normalization)
-- ============================================================
create or replace function public.current_uid()
returns uuid
language sql stable
as $$
  select nullif(auth.uid()::text, '')::uuid
$$;

create or replace function public.my_org_id()
returns uuid
language sql stable security definer set search_path=public
as $$
  select p.organization_id
  from public.profiles p
  where p.id = public.current_uid()
  limit 1
$$;

create or replace function public.my_role()
returns text
language sql stable security definer set search_path=public
as $$
  select p.role
  from public.profiles p
  where p.id = public.current_uid()
  limit 1
$$;

create or replace function public.is_master()
returns boolean
language sql stable security definer set search_path=public
as $$
  select exists(
    select 1 from public.profiles p
    where p.id = public.current_uid() and p.role = 'master' and p.active = true
  )
$$;

create or replace function public.is_org_admin()
returns boolean
language sql stable security definer set search_path=public
as $$
  select exists(
    select 1 from public.profiles p
    where p.id = public.current_uid()
      and p.role in ('master','organization_admin')
      and p.active = true
  )
$$;

create or replace function public.is_manager()
returns boolean
language sql stable security definer set search_path=public
as $$
  select exists(
    select 1 from public.profiles p
    where p.id = public.current_uid()
      and p.role in ('master','organization_admin','manager')
      and p.active = true
  )
$$;

-- ============================================================
-- TRIGGERS & RPC FUNCTIONS
-- ============================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path=public
as $$
begin
  insert into public.profiles(id, full_name, email)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name',''), new.email)
  on conflict(id) do update set email=excluded.email;
  return new;
end
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.set_activity_defaults()
returns trigger
language plpgsql
security definer set search_path=public
as $$
begin
  if new.activity_id is null or btrim(new.activity_id) = '' then
    new.activity_id := 'ACT-' || to_char(clock_timestamp(),'YYYYMMDDHH24MISSMS') || '-' || substr(replace(gen_random_uuid()::text,'-',''),1,4);
  end if;
  if new.organization_id is null then
    new.organization_id := public.my_org_id();
  end if;
  return new;
end
$$;

drop trigger if exists trg_activity_defaults on public.activities;
create trigger trg_activity_defaults
before insert on public.activities
for each row execute function public.set_activity_defaults();

create or replace function public.protect_activity_assignment_fields()
returns trigger
language plpgsql
security definer set search_path=public
as $$
begin
  if public.current_uid() is not null and not public.is_manager() then
    new.title := old.title;
    new.description := old.description;
    new.project_id := old.project_id;
    new.department := old.department;
    new.assigned_by := old.assigned_by;
    new.assigned_to := old.assigned_to;
    new.activity_type := old.activity_type;
    new.planned_start := old.planned_start;
    new.target_completion := old.target_completion;
    new.priority := old.priority;
    new.planned_hours := old.planned_hours;
    new.dependencies := old.dependencies;
    new.instructions := old.instructions;
  end if;
  new.organization_id := old.organization_id;
  return new;
end
$$;
