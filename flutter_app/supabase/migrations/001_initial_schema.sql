-- ============================================================================
-- DORSU SmartConnect - Phase 2 Initial PostgreSQL Schema (Security Hardened)
-- Run in Supabase SQL Editor or via `supabase db push`
-- ============================================================================

create extension if not exists "pgcrypto";

-- 1. Domain Enums
do $$ begin
  create type public.user_role as enum ('student', 'instructor', 'admin');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.account_status as enum ('active', 'suspended', 'pending');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.attendance_status as enum ('present', 'late', 'absent');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.verification_method as enum ('wifi', 'qr', 'router_event', 'manual_override');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.announcement_category as enum (
    'general',
    'academic',
    'emergency',
    'class',
    'event',
    'reminder'
  );
exception when duplicate_object then null; end $$;

-- Shared updated_at trigger function
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 2. profiles (1:1 with auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (length(trim(full_name)) >= 2),
  email text not null unique,
  institutional_id text unique,
  role public.user_role not null default 'student',
  avatar_path text,
  avatar_updated_at timestamptz,
  account_status public.account_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_role on public.profiles(role);
create index if not exists idx_profiles_institutional_id on public.profiles(institutional_id);

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- 3. students
create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade,
  student_number text not null unique,
  course text not null,
  year_level text not null,
  section text not null default 'A',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_students_course_year on public.students(course, year_level);

drop trigger if exists trg_students_updated_at on public.students;
create trigger trg_students_updated_at
  before update on public.students
  for each row execute function public.set_updated_at();

-- 4. instructors
create table if not exists public.instructors (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade,
  employee_number text not null unique,
  department text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_instructors_updated_at on public.instructors;
create trigger trg_instructors_updated_at
  before update on public.instructors
  for each row execute function public.set_updated_at();

-- 5. classrooms
create table if not exists public.classrooms (
  id uuid primary key default gen_random_uuid(),
  room_name text not null,
  building text not null,
  capacity integer check (capacity is null or capacity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (building, room_name)
);

drop trigger if exists trg_classrooms_updated_at on public.classrooms;
create trigger trg_classrooms_updated_at
  before update on public.classrooms
  for each row execute function public.set_updated_at();

-- 6. wifi_networks
create table if not exists public.wifi_networks (
  id uuid primary key default gen_random_uuid(),
  classroom_id uuid not null references public.classrooms(id) on delete cascade,
  ssid text not null,
  bssid text not null unique,
  status text not null default 'active' check (status in ('active', 'maintenance', 'inactive')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_wifi_networks_classroom on public.wifi_networks(classroom_id);
create index if not exists idx_wifi_networks_ssid on public.wifi_networks(ssid);

drop trigger if exists trg_wifi_networks_updated_at on public.wifi_networks;
create trigger trg_wifi_networks_updated_at
  before update on public.wifi_networks
  for each row execute function public.set_updated_at();

-- 7. subjects
create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  subject_code text not null unique,
  subject_name text not null,
  instructor_id uuid references public.instructors(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_subjects_instructor on public.subjects(instructor_id);

drop trigger if exists trg_subjects_updated_at on public.subjects;
create trigger trg_subjects_updated_at
  before update on public.subjects
  for each row execute function public.set_updated_at();

-- 8. schedules
create table if not exists public.schedules (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  classroom_id uuid not null references public.classrooms(id) on delete restrict,
  instructor_id uuid not null references public.instructors(id) on delete restrict,
  start_time time not null,
  end_time time not null,
  days_of_week text[] not null check (cardinality(days_of_week) > 0),
  attendance_window_mins integer not null default 15 check (attendance_window_mins > 0),
  late_grace_mins integer not null default 30 check (late_grace_mins >= attendance_window_mins),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_time > start_time),
  -- Composite keys enable strict engine-level consistency on enrollments & attendance
  unique (id, subject_id),
  unique (id, subject_id, classroom_id)
);

create index if not exists idx_schedules_subject on public.schedules(subject_id);
create index if not exists idx_schedules_classroom on public.schedules(classroom_id);
create index if not exists idx_schedules_instructor on public.schedules(instructor_id);

drop trigger if exists trg_schedules_updated_at on public.schedules;
create trigger trg_schedules_updated_at
  before update on public.schedules
  for each row execute function public.set_updated_at();

-- 9. enrollments
create table if not exists public.enrollments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  schedule_id uuid not null references public.schedules(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (student_id, schedule_id),
  -- Guarantees enrollment.subject_id always matches schedules.subject_id
  foreign key (schedule_id, subject_id)
    references public.schedules(id, subject_id)
    on delete cascade
);

create index if not exists idx_enrollments_student on public.enrollments(student_id);
create index if not exists idx_enrollments_schedule on public.enrollments(schedule_id);

drop trigger if exists trg_enrollments_updated_at on public.enrollments;
create trigger trg_enrollments_updated_at
  before update on public.enrollments
  for each row execute function public.set_updated_at();

-- 10. attendance
create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  schedule_id uuid not null references public.schedules(id) on delete cascade,
  classroom_id uuid not null references public.classrooms(id) on delete restrict,
  session_date date not null default (now() at time zone 'Asia/Manila')::date,
  time_in timestamptz not null default now(),
  status public.attendance_status not null,
  verification_method public.verification_method not null,
  marked_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (student_id, schedule_id, session_date),
  -- Guarantees student is enrolled in the target schedule
  foreign key (student_id, schedule_id)
    references public.enrollments(student_id, schedule_id)
    on delete cascade,
  -- Guarantees subject_id & classroom_id match the schedule definition
  foreign key (schedule_id, subject_id, classroom_id)
    references public.schedules(id, subject_id, classroom_id)
    on delete restrict
);

create index if not exists idx_attendance_student_date on public.attendance(student_id, session_date desc);
create index if not exists idx_attendance_schedule_date on public.attendance(schedule_id, session_date desc);

drop trigger if exists trg_attendance_updated_at on public.attendance;
create trigger trg_attendance_updated_at
  before update on public.attendance
  for each row execute function public.set_updated_at();

-- 11. announcements
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  message text not null,
  category public.announcement_category not null default 'general',
  posted_by uuid not null references public.profiles(id) on delete restrict,
  schedule_id uuid references public.schedules(id) on delete cascade,
  is_priority boolean not null default false,
  target_audience text not null default 'all' check (target_audience in ('all', 'students', 'instructors', 'class')),
  date_posted timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (
    (target_audience = 'class' and schedule_id is not null)
    or (target_audience <> 'class')
  )
);

create index if not exists idx_announcements_date on public.announcements(date_posted desc);
create index if not exists idx_announcements_schedule on public.announcements(schedule_id);

drop trigger if exists trg_announcements_updated_at on public.announcements;
create trigger trg_announcements_updated_at
  before update on public.announcements
  for each row execute function public.set_updated_at();

-- 12. notifications
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  announcement_id uuid references public.announcements(id) on delete set null,
  title text not null,
  message text not null,
  is_read boolean not null default false,
  read_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_notifications_profile_read on public.notifications(profile_id, is_read, created_at desc);

drop trigger if exists trg_notifications_updated_at on public.notifications;
create trigger trg_notifications_updated_at
  before update on public.notifications
  for each row execute function public.set_updated_at();

-- 13. devices
create table if not exists public.devices (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  device_uuid text not null,
  platform text not null check (platform in ('android', 'ios')),
  fcm_token text,
  is_active boolean not null default true,
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (profile_id, device_uuid)
);

create index if not exists idx_devices_profile on public.devices(profile_id);

drop trigger if exists trg_devices_updated_at on public.devices;
create trigger trg_devices_updated_at
  before update on public.devices
  for each row execute function public.set_updated_at();

-- 14. network_events (Trusted AP / router telemetry log)
create table if not exists public.network_events (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid references public.profiles(id) on delete set null,
  device_id uuid references public.devices(id) on delete set null,
  wifi_network_id uuid references public.wifi_networks(id) on delete set null,
  ssid text,
  bssid text,
  event_type text not null check (event_type in ('assoc', 'disassoc', 'verify_request', 'verify_success', 'verify_rejected')),
  source text not null check (source in ('android_client', 'ios_client', 'router_controller', 'edge_function')),
  verified boolean not null default false,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_network_events_profile_time on public.network_events(profile_id, created_at desc);
create index if not exists idx_network_events_bssid on public.network_events(bssid);

drop trigger if exists trg_network_events_updated_at on public.network_events;
create trigger trg_network_events_updated_at
  before update on public.network_events
  for each row execute function public.set_updated_at();

-- ============================================================================
-- Security Triggers: Signup Role Lock, Profile Immutability & Attendance Guard
-- ============================================================================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_full_name text;
  v_student_number text;
  v_course text;
  v_year_level text;
  v_section text;
begin
  v_full_name := coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(new.email, '@', 1));
  v_student_number := nullif(trim(new.raw_user_meta_data ->> 'student_number'), '');
  v_course := coalesce(nullif(trim(new.raw_user_meta_data ->> 'course'), ''), 'BS Information Technology');
  v_year_level := coalesce(nullif(trim(new.raw_user_meta_data ->> 'year_level'), ''), '1st Year');
  v_section := coalesce(nullif(trim(new.raw_user_meta_data ->> 'section'), ''), 'A');

  -- SECURITY: Force 'student' role on self-registration regardless of client metadata.
  insert into public.profiles (id, full_name, email, institutional_id, role, account_status)
  values (new.id, v_full_name, lower(trim(new.email)), v_student_number, 'student', 'active');

  if v_student_number is not null then
    insert into public.students (profile_id, student_number, course, year_level, section)
    values (new.id, v_student_number, v_course, v_year_level, v_section);
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Prevent non-admin callers from mutating id, email, role, account_status, institutional_id, or created_at
create or replace function public.prevent_privilege_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Allow service_role / postgres migrations / Edge Functions
  if current_user in ('postgres', 'service_role') or auth.role() = 'service_role' then
    return new;
  end if;

  -- Check if caller is an active administrator
  if not exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin' and p.account_status = 'active'
  ) then
    if new.id is distinct from old.id then
      raise exception 'Profile ID cannot be modified';
    end if;
    if new.email is distinct from old.email then
      raise exception 'Email can only be changed through Supabase Auth or an administrator';
    end if;
    if new.role is distinct from old.role then
      raise exception 'Insufficient permissions to change user role';
    end if;
    if new.account_status is distinct from old.account_status then
      raise exception 'Insufficient permissions to change account status';
    end if;
    if new.institutional_id is distinct from old.institutional_id then
      raise exception 'Institutional ID can only be updated by an administrator';
    end if;
    if new.created_at is distinct from old.created_at then
      raise exception 'Creation timestamp cannot be modified';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_profiles_lock_privileges on public.profiles;
create trigger trg_profiles_lock_privileges
  before update on public.profiles
  for each row execute function public.prevent_privilege_escalation();

-- Prevent non-admin callers from altering notification content (only is_read / read_at allowed)
create or replace function public.protect_notification_columns()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if current_user in ('postgres', 'service_role') or auth.role() = 'service_role' then
    return new;
  end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin' and p.account_status = 'active'
  ) then
    if new.id is distinct from old.id
      or new.profile_id is distinct from old.profile_id
      or new.announcement_id is distinct from old.announcement_id
      or new.title is distinct from old.title
      or new.message is distinct from old.message
      or new.created_at is distinct from old.created_at then
      raise exception 'Users may only update notification read status';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_notifications_protect_columns on public.notifications;
create trigger trg_notifications_protect_columns
  before update on public.notifications
  for each row execute function public.protect_notification_columns();

-- Validate attendance schedule time windows, days, and authorized verification paths
create or replace function public.validate_attendance_record()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sched record;
  v_local_ts timestamp;
  v_local_time time;
  v_local_day text;
  v_is_service boolean;
  v_is_admin boolean;
  v_is_assigned_instructor boolean;
begin
  v_is_service := (current_user in ('postgres', 'service_role') or auth.role() = 'service_role');

  select
    sc.id,
    sc.instructor_id,
    sc.start_time,
    sc.end_time,
    sc.days_of_week,
    sc.attendance_window_mins,
    sc.late_grace_mins
  into v_sched
  from public.schedules sc
  where sc.id = new.schedule_id;

  if not found then
    raise exception 'Schedule % does not exist', new.schedule_id;
  end if;

  -- Check authorization for automated vs manual_override attendance
  if new.verification_method in ('wifi', 'qr', 'router_event') then
    if not v_is_service then
      raise exception 'Automated attendance (%) must be verified by a trusted backend function', new.verification_method;
    end if;

    -- Evaluate campus local time (DORSU Mati, Philippines: Asia/Manila)
    v_local_ts := new.time_in at time zone 'Asia/Manila';
    v_local_time := v_local_ts::time;
    v_local_day := lower(to_char(v_local_ts, 'Dy'));
    new.session_date := v_local_ts::date;

    if not exists (
      select 1
      from unnest(v_sched.days_of_week) as d
      where left(lower(trim(d)), 3) = v_local_day
    ) then
      raise exception 'Class is not scheduled on %', to_char(v_local_ts, 'Day');
    end if;

    if v_local_time < (v_sched.start_time - interval '10 minutes')
       or v_local_time > v_sched.end_time then
      raise exception 'Attendance verification time (%) is outside class schedule (% - %)',
        v_local_time, v_sched.start_time, v_sched.end_time;
    end if;

    -- Determine/enforce Present vs Late status from configured window & grace period
    if v_local_time <= (v_sched.start_time + make_interval(mins => v_sched.attendance_window_mins)) then
      new.status := 'present';
    elsif v_local_time <= (v_sched.start_time + make_interval(mins => v_sched.late_grace_mins)) then
      new.status := 'late';
    else
      raise exception 'Attendance grace window (% mins after %) has closed',
        v_sched.late_grace_mins, v_sched.start_time;
    end if;

  elsif new.verification_method = 'manual_override' then
    if not v_is_service then
      v_is_admin := exists (
        select 1 from public.profiles p
        where p.id = auth.uid() and p.role = 'admin' and p.account_status = 'active'
      );
      v_is_assigned_instructor := exists (
        select 1 from public.instructors ins
        join public.profiles p on p.id = ins.profile_id
        where ins.profile_id = auth.uid()
          and p.role = 'instructor'
          and p.account_status = 'active'
          and ins.id = v_sched.instructor_id
      );

      if not (v_is_admin or v_is_assigned_instructor) then
        raise exception 'Only an active administrator or assigned instructor can perform manual attendance overrides';
      end if;

      new.marked_by := auth.uid();
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_attendance_validate on public.attendance;
create trigger trg_attendance_validate
  before insert or update on public.attendance
  for each row execute function public.validate_attendance_record();
