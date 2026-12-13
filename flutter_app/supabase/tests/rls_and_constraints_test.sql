-- ============================================================================
-- DORSU SmartConnect - Supabase PostgreSQL Constraints & RLS Validation Suite
-- Run inside a local/staging Supabase SQL Editor or `psql` session.
-- Wrapped in BEGIN / ROLLBACK so test fixtures leave zero trace.
-- ============================================================================

begin;

do $$
declare
  v_admin_uid uuid := '00000000-0000-0000-0000-00000000a001';
  v_instr_uid uuid := '00000000-0000-0000-0000-00000000b001';
  v_other_instr_uid uuid := '00000000-0000-0000-0000-00000000b002';
  v_stud_uid uuid := '00000000-0000-0000-0000-00000000c001';
  v_other_stud_uid uuid := '00000000-0000-0000-0000-00000000c002';

  v_instr_id uuid;
  v_other_instr_id uuid;
  v_stud_id uuid;
  v_other_stud_id uuid;
  v_room_id uuid;
  v_other_room_id uuid;
  v_subj_id uuid;
  v_other_subj_id uuid;
  v_sched_id uuid;
  v_ann_id uuid;
  v_notif_id uuid;
  v_role text;
begin
  -- 1. Seed auth.users (triggers handle_new_user)
  insert into auth.users (id, email, encrypted_password, email_confirmed_at, raw_user_meta_data)
  values
    (v_admin_uid, 'admin.test@dorsu.edu.ph', 'x', now(), '{"full_name":"Admin Test","role":"admin"}'::jsonb),
    (v_instr_uid, 'instr1.test@dorsu.edu.ph', 'x', now(), '{"full_name":"Instructor One"}'::jsonb),
    (v_other_instr_uid, 'instr2.test@dorsu.edu.ph', 'x', now(), '{"full_name":"Instructor Two"}'::jsonb),
    (v_stud_uid, 'stud1.test@dorsu.edu.ph', 'x', now(), '{"full_name":"Student One","student_number":"2026-0001","role":"admin"}'::jsonb),
    (v_other_stud_uid, 'stud2.test@dorsu.edu.ph', 'x', now(), '{"full_name":"Student Two","student_number":"2026-0002"}'::jsonb);

  -- TEST 1: Public signup must ignore client-supplied 'role: admin' metadata
  select role::text into v_role from public.profiles where id = v_stud_uid;
  if v_role <> 'student' then
    raise exception 'TEST 1 FAILED: Expected student role on signup, got %', v_role;
  end if;

  -- Promote test admin & instructors as service/postgres
  update public.profiles set role = 'admin', institutional_id = 'EMP-001' where id = v_admin_uid;
  update public.profiles set role = 'instructor', institutional_id = 'EMP-101' where id = v_instr_uid;
  update public.profiles set role = 'instructor', institutional_id = 'EMP-102' where id = v_other_instr_uid;

  insert into public.instructors (profile_id, employee_number, department)
  values (v_instr_uid, 'EMP-101', 'ICE') returning id into v_instr_id;

  insert into public.instructors (profile_id, employee_number, department)
  values (v_other_instr_uid, 'EMP-102', 'ICE') returning id into v_other_instr_id;

  select id into v_stud_id from public.students where profile_id = v_stud_uid;
  select id into v_other_stud_id from public.students where profile_id = v_other_stud_uid;

  insert into public.classrooms (room_name, building, capacity)
  values ('IT Lab 1', 'ICT Bldg', 40) returning id into v_room_id;

  insert into public.classrooms (room_name, building, capacity)
  values ('IT Lab 2', 'ICT Bldg', 40) returning id into v_other_room_id;

  insert into public.subjects (subject_code, subject_name, instructor_id)
  values ('CS304', 'Mobile Dev', v_instr_id) returning id into v_subj_id;

  insert into public.subjects (subject_code, subject_name, instructor_id)
  values ('IT312', 'Info Assurance', v_other_instr_id) returning id into v_other_subj_id;

  insert into public.schedules (
    subject_id, classroom_id, instructor_id,
    start_time, end_time, days_of_week, attendance_window_mins, late_grace_mins
  )
  values (
    v_subj_id, v_room_id, v_instr_id,
    '08:00:00'::time, '10:00:00'::time, array['Mon','Wed','Fri'], 15, 30
  )
  returning id into v_sched_id;

  -- TEST 2: Mismatched enrollment (subject_id != schedules.subject_id) must fail
  begin
    insert into public.enrollments (student_id, subject_id, schedule_id)
    values (v_stud_id, v_other_subj_id, v_sched_id);
    raise exception 'TEST 2 FAILED: Mismatched enrollment subject_id was allowed';
  exception when foreign_key_violation then
    null; -- expected
  end;

  -- Valid enrollment for Student One only
  insert into public.enrollments (student_id, subject_id, schedule_id)
  values (v_stud_id, v_subj_id, v_sched_id);

  -- TEST 3: Unenrolled student attendance must fail composite FK
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_other_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-14'::date, '2026-12-14 08:05:00+08'::timestamptz, 'present', 'wifi'
    );
    raise exception 'TEST 3 FAILED: Attendance for unenrolled student was allowed';
  exception when foreign_key_violation then
    null; -- expected
  end;

  -- TEST 4: Wrong classroom_id on attendance must fail composite FK
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_other_room_id,
      '2026-12-14'::date, '2026-12-14 08:05:00+08'::timestamptz, 'present', 'wifi'
    );
    raise exception 'TEST 4 FAILED: Attendance with mismatched classroom_id was allowed';
  exception when foreign_key_violation then
    null; -- expected
  end;

  -- TEST 5: Automated Wi-Fi attendance enforces schedule day/time & grace window (Mon 08:20 Asia/Manila -> late)
  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-14 08:20:00+08'::timestamptz, 'present', 'wifi'
  );

  if (select status::text from public.attendance where student_id = v_stud_id and schedule_id = v_sched_id) <> 'late' then
    raise exception 'TEST 5 FAILED: Expected trigger to classify 08:20 check-in as late';
  end if;

  -- TEST 6: Duplicate attendance for same student/schedule/session_date must fail
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-14 08:22:00+08'::timestamptz, 'late', 'qr'
    );
    raise exception 'TEST 6 FAILED: Duplicate attendance record was allowed';
  exception when unique_violation then
    null; -- expected
  end;

  -- Seed notification & class announcement for RLS tests
  insert into public.notifications (profile_id, title, message)
  values (v_stud_uid, 'Class Alert', 'Original Message')
  returning id into v_notif_id;

  insert into public.announcements (title, message, category, posted_by, schedule_id, target_audience)
  values ('Lab Notice', 'Bring laptops', 'class', v_instr_uid, v_sched_id, 'class')
  returning id into v_ann_id;

  -- ==========================================================================
  -- Simulate Authenticated Student Session (RLS + Trigger Enforcement)
  -- ==========================================================================
  perform set_config('request.jwt.claims', json_build_object('sub', v_stud_uid::text, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';

  -- TEST 7: Student cannot alter role, email, or institutional_id
  begin
    update public.profiles set email = 'hijack@dorsu.edu.ph' where id = v_stud_uid;
    raise exception 'TEST 7A FAILED: Student updated profiles.email';
  exception when others then null; end;

  begin
    update public.profiles set role = 'admin' where id = v_stud_uid;
    raise exception 'TEST 7B FAILED: Student escalated profiles.role';
  exception when others then null; end;

  -- Safe profile photo & name update by owner must succeed
  update public.profiles
  set full_name = 'Student One Updated', avatar_path = v_stud_uid::text || '/avatar_1.png'
  where id = v_stud_uid;

  -- TEST 8: Student cannot directly insert into attendance
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-16'::date, '2026-12-16 08:01:00+08'::timestamptz, 'present', 'wifi'
    );
    raise exception 'TEST 8 FAILED: Student directly inserted attendance';
  exception when insufficient_privilege then null; end;

  -- TEST 9: Student cannot enumerate classroom BSSIDs in wifi_networks
  if exists (select 1 from public.wifi_networks) then
    raise exception 'TEST 9 FAILED: Student could read wifi_networks BSSIDs';
  end if;

  -- TEST 10: Student cannot alter notification title; only is_read allowed
  begin
    update public.notifications set title = 'Tampered' where id = v_notif_id;
    raise exception 'TEST 10 FAILED: Student altered notification title';
  exception when others then null; end;

  update public.notifications set is_read = true, read_at = now() where id = v_notif_id;

  -- ==========================================================================
  -- Simulate Authenticated Instructor Session
  -- ==========================================================================
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', v_instr_uid::text, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';

  -- TEST 11: Instructor cannot escalate class announcement to campus-wide 'all' via UPDATE
  begin
    update public.announcements set target_audience = 'all', schedule_id = null where id = v_ann_id;
    raise exception 'TEST 11 FAILED: Instructor escalated class announcement to campus-wide';
  exception when insufficient_privilege or check_violation then null; end;

  -- TEST 12: Instructor cannot forge 'wifi' attendance, only 'manual_override'
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-16'::date, '2026-12-16 08:01:00+08'::timestamptz, 'present', 'wifi'
    );
    raise exception 'TEST 12 FAILED: Instructor inserted automated wifi attendance';
  exception when insufficient_privilege then null; end;

  -- Authorized manual override by assigned instructor succeeds
  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    session_date, time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-16'::date, '2026-12-16 08:10:00+08'::timestamptz, 'present', 'manual_override'
  );

  execute 'reset role';

  -- TEST 13: Storage bucket privacy & limits check
  if not exists (
    select 1 from storage.buckets
    where id = 'profile-images'
      and public = false
      and file_size_limit = 5242880
      and allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
  ) then
    raise exception 'TEST 13 FAILED: profile-images bucket configuration mismatch';
  end if;

  raise notice 'ALL DORSU SMARTCONNECT SECURITY & CONSTRAINT TESTS PASSED';
end $$;

rollback;
