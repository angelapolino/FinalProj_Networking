-- ============================================================================
-- DORSU SmartConnect - Forward-Only Security Hardening Migration (004)
-- Fixes SECURITY DEFINER + current_user bypass in trigger functions without
-- altering previously applied migrations (001, 002, 003).
-- ============================================================================

-- 1. Trusted service-context helper (SECURITY INVOKER)
-- Inside a SECURITY DEFINER function owned by postgres, current_user always
-- evaluates to 'postgres', allowing authenticated users to hit service bypasses.
-- Declaring this helper SECURITY INVOKER ensures current_user reflects the
-- caller's true PostgreSQL execution role ('authenticated', 'anon',
-- 'service_role', 'postgres', or 'supabase_admin'), while also verifying
-- auth.role() whenever JWT claims are present.
create or replace function public.is_trusted_service_context()
returns boolean
language sql
stable
security invoker
set search_path = public
as $$
  select (
    current_user::text in ('postgres', 'supabase_admin', 'service_role')
    and coalesce(nullif(auth.role(), ''), current_user::text)
      in ('postgres', 'supabase_admin', 'service_role')
  );
$$;

revoke all on function public.is_trusted_service_context() from public;
grant execute on function public.is_trusted_service_context() to anon, authenticated, service_role;

-- 2. Harden public.prevent_privilege_escalation()
-- Switch from SECURITY DEFINER to SECURITY INVOKER and use public.is_admin()
-- (SECURITY DEFINER, auth.uid()-scoped) for the admin check to avoid RLS
-- recursion on public.profiles while preserving accurate current_user checks.
create or replace function public.prevent_privilege_escalation()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  if public.is_trusted_service_context() then
    return new;
  end if;

  if not public.is_admin() then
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

-- 3. Harden public.protect_notification_columns()
-- Switch from SECURITY DEFINER to SECURITY INVOKER and use public.is_admin().
create or replace function public.protect_notification_columns()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  if public.is_trusted_service_context() then
    return new;
  end if;

  if not public.is_admin() then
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

-- 4. Harden public.validate_attendance_record()
-- Switch from SECURITY DEFINER to SECURITY INVOKER, validate caller and
-- schedule-instructor assignment BEFORE the full schedule lookup, and use
-- public.is_admin() / public.current_instructor_id() so manual overrides
-- always reject unassigned instructors with the intended authorization error
-- and stamp marked_by := auth.uid().
create or replace function public.validate_attendance_record()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_sched record;
  v_local_ts timestamp;
  v_local_time time;
  v_local_day text;
  v_is_service boolean;
  v_is_admin boolean;
  v_caller_instructor_id uuid;
begin
  v_is_service := public.is_trusted_service_context();

  -- Reject non-service automated attendance before reading schedules
  if new.verification_method in ('wifi', 'qr', 'router_event') and not v_is_service then
    raise exception 'Automated attendance (%) must be verified by a trusted backend function', new.verification_method;
  end if;

  if new.verification_method = 'manual_override' and not v_is_service then
    v_is_admin := public.is_admin();
    v_caller_instructor_id := public.current_instructor_id();
    if not (
      v_is_admin
      or (
        v_caller_instructor_id is not null
        and exists (
          select 1
          from public.schedules sc
          where sc.id = new.schedule_id
            and sc.instructor_id = v_caller_instructor_id
        )
      )
    ) then
      raise exception 'Only an active administrator or assigned instructor can perform manual attendance overrides';
    end if;
  end if;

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

  if new.verification_method in ('wifi', 'qr', 'router_event') then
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
      if not (v_is_admin or v_sched.instructor_id = v_caller_instructor_id) then
        raise exception 'Only an active administrator or assigned instructor can perform manual attendance overrides';
      end if;

      new.marked_by := auth.uid();
    end if;
  end if;

  return new;
end;
$$;
