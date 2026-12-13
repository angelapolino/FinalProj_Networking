-- ============================================================================
-- DORSU SmartConnect - Phase 2 Row Level Security (RLS) Policies
-- ============================================================================

-- Helper functions (SECURITY DEFINER avoids infinite recursion in RLS policies)
create or replace function public.current_user_role()
returns public.user_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid() limit 1;
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and account_status = 'active'
  );
$$;

create or replace function public.current_student_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id from public.students where profile_id = auth.uid() limit 1;
$$;

create or replace function public.current_instructor_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id from public.instructors where profile_id = auth.uid() limit 1;
$$;

-- Enable RLS across all 13 tables
alter table public.profiles enable row level security;
alter table public.students enable row level security;
alter table public.instructors enable row level security;
alter table public.classrooms enable row level security;
alter table public.wifi_networks enable row level security;
alter table public.subjects enable row level security;
alter table public.schedules enable row level security;
alter table public.enrollments enable row level security;
alter table public.attendance enable row level security;
alter table public.announcements enable row level security;
alter table public.notifications enable row level security;
alter table public.devices enable row level security;
alter table public.network_events enable row level security;

-- 1. profiles
create policy "profiles_select_self_or_authorized"
  on public.profiles for select
  to authenticated
  using (
    id = auth.uid()
    or public.is_admin()
    or exists (
      select 1
      from public.students st
      join public.enrollments en on en.student_id = st.id
      join public.schedules sc on sc.id = en.schedule_id
      where st.profile_id = profiles.id
        and sc.instructor_id = public.current_instructor_id()
    )
    or exists (
      select 1
      from public.instructors ins
      join public.schedules sc on sc.instructor_id = ins.id
      join public.enrollments en on en.schedule_id = sc.id
      where ins.profile_id = profiles.id
        and en.student_id = public.current_student_id()
    )
  );

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- 2. students
create policy "students_select_scoped"
  on public.students for select
  to authenticated
  using (
    profile_id = auth.uid()
    or public.is_admin()
    or exists (
      select 1
      from public.enrollments en
      join public.schedules sc on sc.id = en.schedule_id
      where en.student_id = students.id
        and sc.instructor_id = public.current_instructor_id()
    )
  );

create policy "students_admin_manage"
  on public.students for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 3. instructors
create policy "instructors_select_authenticated"
  on public.instructors for select
  to authenticated
  using (true);

create policy "instructors_admin_manage"
  on public.instructors for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 4. classrooms & 5. wifi_networks
create policy "classrooms_select_authenticated"
  on public.classrooms for select
  to authenticated
  using (true);

create policy "classrooms_admin_manage"
  on public.classrooms for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "wifi_networks_select_authenticated"
  on public.wifi_networks for select
  to authenticated
  using (true);

create policy "wifi_networks_admin_manage"
  on public.wifi_networks for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 6. subjects & 7. schedules
create policy "subjects_select_authenticated"
  on public.subjects for select
  to authenticated
  using (true);

create policy "subjects_admin_manage"
  on public.subjects for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "schedules_select_authenticated"
  on public.schedules for select
  to authenticated
  using (true);

create policy "schedules_admin_manage"
  on public.schedules for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 8. enrollments
create policy "enrollments_select_scoped"
  on public.enrollments for select
  to authenticated
  using (
    student_id = public.current_student_id()
    or public.is_admin()
    or exists (
      select 1 from public.schedules sc
      where sc.id = enrollments.schedule_id
        and sc.instructor_id = public.current_instructor_id()
    )
  );

create policy "enrollments_admin_manage"
  on public.enrollments for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 9. attendance (Students CANNOT insert/update/delete attendance directly)
create policy "attendance_select_scoped"
  on public.attendance for select
  to authenticated
  using (
    student_id = public.current_student_id()
    or public.is_admin()
    or exists (
      select 1 from public.schedules sc
      where sc.id = attendance.schedule_id
        and sc.instructor_id = public.current_instructor_id()
    )
  );

create policy "attendance_admin_manage"
  on public.attendance for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 10. announcements
create policy "announcements_select_audience"
  on public.announcements for select
  to authenticated
  using (
    public.is_admin()
    or target_audience = 'all'
    or (target_audience = 'students' and public.current_user_role() = 'student')
    or (target_audience = 'instructors' and public.current_user_role() = 'instructor')
    or (
      target_audience = 'class'
      and (
        exists (
          select 1 from public.enrollments en
          where en.schedule_id = announcements.schedule_id
            and en.student_id = public.current_student_id()
        )
        or exists (
          select 1 from public.schedules sc
          where sc.id = announcements.schedule_id
            and sc.instructor_id = public.current_instructor_id()
        )
      )
    )
  );

create policy "announcements_instructor_class_insert"
  on public.announcements for insert
  to authenticated
  with check (
    public.is_admin()
    or (
      public.current_user_role() = 'instructor'
      and posted_by = auth.uid()
      and target_audience = 'class'
      and exists (
        select 1 from public.schedules sc
        where sc.id = announcements.schedule_id
          and sc.instructor_id = public.current_instructor_id()
      )
    )
  );

create policy "announcements_admin_update_delete"
  on public.announcements for update
  to authenticated
  using (public.is_admin() or posted_by = auth.uid())
  with check (public.is_admin() or posted_by = auth.uid());

create policy "announcements_admin_delete"
  on public.announcements for delete
  to authenticated
  using (public.is_admin() or posted_by = auth.uid());

-- 11. notifications
create policy "notifications_select_own"
  on public.notifications for select
  to authenticated
  using (profile_id = auth.uid() or public.is_admin());

create policy "notifications_update_own_read"
  on public.notifications for update
  to authenticated
  using (profile_id = auth.uid())
  with check (profile_id = auth.uid());

create policy "notifications_admin_insert"
  on public.notifications for insert
  to authenticated
  with check (public.is_admin());

-- 12. devices
create policy "devices_manage_own"
  on public.devices for all
  to authenticated
  using (profile_id = auth.uid() or public.is_admin())
  with check (profile_id = auth.uid() or public.is_admin());

-- 13. network_events (Trusted writes via Edge Functions / service_role only)
create policy "network_events_select_own_or_admin"
  on public.network_events for select
  to authenticated
  using (profile_id = auth.uid() or public.is_admin());
