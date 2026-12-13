-- ============================================================================
-- DORSU SmartConnect - Supabase PostgreSQL Constraints & RLS Validation Suite
-- Run inside a Supabase SQL Editor or `psql` session AFTER applying migrations
-- 001 through 004. Wrapped in BEGIN / ROLLBACK so test fixtures leave zero trace.
-- ============================================================================

begin;

do $$
declare
  v_tag text := replace(gen_random_uuid()::text, '-', '');

  v_admin_uid uuid := gen_random_uuid();
  v_instr_uid uuid := gen_random_uuid();
  v_other_instr_uid uuid := gen_random_uuid();
  v_stud_uid uuid := gen_random_uuid();
  v_other_stud_uid uuid := gen_random_uuid();

  v_instr_id uuid;
  v_other_instr_id uuid;
  v_stud_id uuid;
  v_other_stud_id uuid;
  v_room_id uuid;
  v_other_room_id uuid;
  v_wifi_id uuid;
  v_subj_id uuid;
  v_other_subj_id uuid;
  v_sched_id uuid;
  v_ann_id uuid;
  v_notif_id uuid;

  v_role text;
  v_att_status text;
  v_marked_by uuid;
  v_ann_audience text;
  v_ann_sched uuid;
  v_obj_id uuid;
  v_obj_meta jsonb;
  v_obj_name text;
  v_ins_qual text;
  v_ins_check text;
  v_upd_qual text;
  v_upd_check text;
  v_sel_qual text;
  v_sel_check text;
  v_del_qual text;
  v_del_check text;
  v_gate_prefix text;
  v_gate_pos integer;
  v_depth integer;
  v_gate_depth integer;
  v_group_closed_at integer;
  v_or_count integer;
  v_sel_unquoted text;
  v_in_str boolean;
  v_stray record;
  v_stray_exprs text[];
  v_raw_expr text;
  v_expr_len integer;
  v_next_ch text;
  v_is_esc_str boolean;
  v_tok_lit text;
  v_tok_closed boolean;
  v_cmt_depth integer;
  v_tok_types text[];
  v_tok_vals text[];
  v_tok_subq boolean[];
  v_paren_subq boolean[];
  v_raw_cnt integer;
  v_clean_types text[];
  v_clean_vals text[];
  v_clean_subq boolean[];
  v_clean_depths integer[];
  v_clean_match integer[];
  v_clean_cnt integer;
  v_paren_stack integer[];
  v_stack_len integer;
  v_is_text_cast boolean;
  v_found_bkt_pred boolean;
  v_safe_bkt_pred boolean;
  v_fail_reason text;
  v_eq integer;
  v_lhs_start integer;
  v_lhs_end integer;
  v_lhs_kind text;
  v_rhs_start integer;
  v_rhs_end integer;
  v_inner_l integer;
  v_inner_r integer;
  v_open_idx integer;
  v_p_start integer;
  v_p_end integer;
  v_is_negated boolean;
  v_has_outer_or boolean;
  v_arr_ok boolean;
  v_k integer;
  v_j integer;
  v_guard_depth integer;
  v_idx integer;
  v_ch text;
  v_blocked boolean;
  v_err_msg text;
  v_row_count integer;
begin
  -- Ensure clean session role/JWT state before fixture setup (valid empty JSON for claims)
  perform set_config('request.jwt.claims', '{}', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);

  if auth.uid() is not null or auth.role() is not null then
    raise exception 'TEST SETUP FAILED: Inherited non-null JWT claims (uid=%, role=%)', auth.uid(), auth.role();
  end if;

  -- 1. Seed auth.users (triggers handle_new_user) with collision-free identifiers
  insert into auth.users (id, email, encrypted_password, email_confirmed_at, raw_user_meta_data)
  values
    (
      v_admin_uid,
      'admin.test.' || v_tag || '@dorsu.edu.ph',
      'x',
      now(),
      jsonb_build_object('full_name', 'Admin Test', 'role', 'admin')
    ),
    (
      v_instr_uid,
      'instr1.test.' || v_tag || '@dorsu.edu.ph',
      'x',
      now(),
      jsonb_build_object('full_name', 'Instructor One')
    ),
    (
      v_other_instr_uid,
      'instr2.test.' || v_tag || '@dorsu.edu.ph',
      'x',
      now(),
      jsonb_build_object('full_name', 'Instructor Two')
    ),
    (
      v_stud_uid,
      'stud1.test.' || v_tag || '@dorsu.edu.ph',
      'x',
      now(),
      jsonb_build_object(
        'full_name', 'Student One',
        'student_number', 'TEST-' || left(v_tag, 8) || '-1',
        'role', 'admin'
      )
    ),
    (
      v_other_stud_uid,
      'stud2.test.' || v_tag || '@dorsu.edu.ph',
      'x',
      now(),
      jsonb_build_object(
        'full_name', 'Student Two',
        'student_number', 'TEST-' || left(v_tag, 8) || '-2'
      )
    );

  -- TEST 1: Public signup must ignore client-supplied 'role: admin' metadata
  select role::text into v_role from public.profiles where id = v_stud_uid;
  if v_role is distinct from 'student' then
    raise exception 'TEST 1 FAILED: Expected student role on signup, got %', v_role;
  end if;

  -- Promote test admin & instructors as service/postgres
  update public.profiles
  set role = 'admin', institutional_id = 'EMP-' || left(v_tag, 8) || '-001'
  where id = v_admin_uid;

  update public.profiles
  set role = 'instructor', institutional_id = 'EMP-' || left(v_tag, 8) || '-101'
  where id = v_instr_uid;

  update public.profiles
  set role = 'instructor', institutional_id = 'EMP-' || left(v_tag, 8) || '-102'
  where id = v_other_instr_uid;

  insert into public.instructors (profile_id, employee_number, department)
  values (v_instr_uid, 'EMP-' || left(v_tag, 8) || '-101', 'ICE')
  returning id into v_instr_id;

  insert into public.instructors (profile_id, employee_number, department)
  values (v_other_instr_uid, 'EMP-' || left(v_tag, 8) || '-102', 'ICE')
  returning id into v_other_instr_id;

  select id into v_stud_id from public.students where profile_id = v_stud_uid;
  select id into v_other_stud_id from public.students where profile_id = v_other_stud_uid;
  if v_stud_id is null or v_other_stud_id is null then
    raise exception 'TEST SETUP FAILED: handle_new_user() did not create student records';
  end if;

  insert into public.classrooms (room_name, building, capacity)
  values ('IT Lab 1 ' || left(v_tag, 6), 'ICT Bldg', 40)
  returning id into v_room_id;

  insert into public.classrooms (room_name, building, capacity)
  values ('IT Lab 2 ' || left(v_tag, 6), 'ICT Bldg', 40)
  returning id into v_other_room_id;

  -- Seed active AP BSSID so wifi_networks RLS test verifies non-empty data
  insert into public.wifi_networks (classroom_id, ssid, bssid, status)
  values (
    v_room_id,
    'DORSU-SmartConnect',
    '02:' || substring(v_tag, 1, 2) || ':' || substring(v_tag, 3, 2) || ':' ||
      substring(v_tag, 5, 2) || ':' || substring(v_tag, 7, 2) || ':' || substring(v_tag, 9, 2),
    'active'
  )
  returning id into v_wifi_id;

  insert into public.subjects (subject_code, subject_name, instructor_id)
  values ('CS304-' || left(v_tag, 6), 'Mobile Dev', v_instr_id)
  returning id into v_subj_id;

  insert into public.subjects (subject_code, subject_name, instructor_id)
  values ('IT312-' || left(v_tag, 6), 'Info Assurance', v_other_instr_id)
  returning id into v_other_subj_id;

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
  v_blocked := false;
  begin
    insert into public.enrollments (student_id, subject_id, schedule_id)
    values (v_stud_id, v_other_subj_id, v_sched_id);
  exception
    when foreign_key_violation then
      v_blocked := true;
  end;
  if not v_blocked then
    raise exception 'TEST 2 FAILED: Mismatched enrollment subject_id was allowed';
  end if;

  -- Valid enrollment for Student One only
  insert into public.enrollments (student_id, subject_id, schedule_id)
  values (v_stud_id, v_subj_id, v_sched_id);

  -- TEST 3: Unenrolled student attendance must fail composite FK
  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_other_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-14'::date, '2026-12-14 08:05:00+08'::timestamptz, 'present', 'wifi'
    );
  exception
    when foreign_key_violation then
      v_blocked := true;
  end;
  if not v_blocked then
    raise exception 'TEST 3 FAILED: Attendance for unenrolled student was allowed';
  end if;

  -- TEST 4: Wrong classroom_id on attendance must fail composite FK
  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_other_room_id,
      '2026-12-14'::date, '2026-12-14 08:05:00+08'::timestamptz, 'present', 'wifi'
    );
  exception
    when foreign_key_violation then
      v_blocked := true;
  end;
  if not v_blocked then
    raise exception 'TEST 4 FAILED: Attendance with mismatched classroom_id was allowed';
  end if;

  -- TEST 5: Automated Wi-Fi attendance enforces schedule day/time & grace window (Mon 08:20 Asia/Manila -> late)
  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-14 08:20:00+08'::timestamptz, 'present', 'wifi'
  );

  select status::text into v_att_status
  from public.attendance
  where student_id = v_stud_id and schedule_id = v_sched_id and session_date = '2026-12-14'::date;

  if v_att_status is distinct from 'late' then
    raise exception 'TEST 5 FAILED: Expected trigger to classify 08:20 check-in as late, got %', v_att_status;
  end if;

  -- TEST 6: Duplicate attendance for same student/schedule/session_date must fail
  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-14 08:22:00+08'::timestamptz, 'late', 'qr'
    );
  exception
    when unique_violation then
      v_blocked := true;
  end;
  if not v_blocked then
    raise exception 'TEST 6 FAILED: Duplicate attendance record was allowed';
  end if;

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
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_stud_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_stud_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  if auth.uid() is distinct from v_stud_uid then
    raise exception 'TEST SETUP FAILED: Simulated student auth.uid() mismatch (% vs %)', auth.uid(), v_stud_uid;
  end if;

  -- Verify authenticated user is NEVER treated as trusted service context
  if public.is_trusted_service_context() then
    raise exception 'TEST 7 PRECHECK FAILED: Authenticated student treated as trusted service context';
  end if;

  -- TEST 7A: Student cannot alter email (must be blocked explicitly by trigger)
  v_blocked := false;
  begin
    update public.profiles
    set email = 'hijack.' || v_tag || '@dorsu.edu.ph'
    where id = v_stud_uid;
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Email can only be changed through Supabase Auth or an administrator' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 7A FAILED: Student updated profiles.email';
  end if;

  -- TEST 7B: Student cannot escalate role (must be blocked explicitly by trigger)
  v_blocked := false;
  begin
    update public.profiles set role = 'admin' where id = v_stud_uid;
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Insufficient permissions to change user role' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 7B FAILED: Student escalated profiles.role';
  end if;

  -- TEST 7C: Student cannot alter institutional_id (must be blocked explicitly by trigger)
  v_blocked := false;
  begin
    update public.profiles set institutional_id = 'EMP-HIJACK-' || left(v_tag, 6) where id = v_stud_uid;
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Institutional ID can only be updated by an administrator' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 7C FAILED: Student updated profiles.institutional_id';
  end if;

  -- TEST 7D: Student cannot alter account_status (must be blocked explicitly by trigger)
  v_blocked := false;
  begin
    update public.profiles set account_status = 'suspended' where id = v_stud_uid;
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Insufficient permissions to change account status' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 7D FAILED: Student updated profiles.account_status';
  end if;

  -- TEST 7E: Safe profile photo & name update by owner must succeed
  update public.profiles
  set full_name = 'Student One Updated', avatar_path = v_stud_uid::text || '/avatar_1.png'
  where id = v_stud_uid;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 7E FAILED: Expected student profile update to modify 1 row, modified %', v_row_count;
  end if;

  -- TEST 8: Student cannot directly insert into attendance.
  -- Checking the exact trigger exception (not insufficient_privilege) ensures
  -- validate_attendance_record() itself rejects non-service callers instead of
  -- masking a SECURITY DEFINER trigger bypass behind RLS WITH CHECK.
  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-16'::date, '2026-12-16 08:01:00+08'::timestamptz, 'present', 'wifi'
    );
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Automated attendance (wifi) must be verified by a trusted backend function' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 8A FAILED: Student automated wifi attendance was not blocked by validate_attendance_record()';
  end if;

  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-16'::date, '2026-12-16 08:01:00+08'::timestamptz, 'present', 'manual_override'
    );
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Only an active administrator or assigned instructor can perform manual attendance overrides' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 8B FAILED: Student manual_override attendance was not blocked by validate_attendance_record()';
  end if;

  -- TEST 9: Student cannot enumerate classroom BSSIDs in wifi_networks (v_wifi_id is seeded above)
  if v_wifi_id is null then
    raise exception 'TEST SETUP FAILED: wifi_networks fixture row was not created';
  end if;
  if exists (select 1 from public.wifi_networks) then
    raise exception 'TEST 9 FAILED: Student could read wifi_networks BSSIDs';
  end if;

  -- TEST 10: Student cannot alter notification title; only is_read / read_at allowed
  v_blocked := false;
  begin
    update public.notifications set title = 'Tampered' where id = v_notif_id;
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Users may only update notification read status' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 10A FAILED: Student altered notification title';
  end if;

  update public.notifications set is_read = true, read_at = now() where id = v_notif_id;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 10B FAILED: Expected student notification read update to modify 1 row, modified %', v_row_count;
  end if;

  -- ==========================================================================
  -- Simulate Authenticated Instructor Session
  -- ==========================================================================
  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_instr_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_instr_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  if auth.uid() is distinct from v_instr_uid then
    raise exception 'TEST SETUP FAILED: Simulated instructor auth.uid() mismatch (% vs %)', auth.uid(), v_instr_uid;
  end if;

  -- TEST 11: Instructor cannot escalate class announcement to campus-wide 'all' via UPDATE
  -- 11A: First prove instructor CAN update their own class-scoped announcement
  update public.announcements
  set message = 'Bring laptops and chargers'
  where id = v_ann_id;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 11A FAILED: Instructor could not update own class announcement (rows=%)', v_row_count;
  end if;

  -- 11B: Escalating target_audience to 'all' must fail specifically on announcements RLS WITH CHECK
  v_blocked := false;
  begin
    update public.announcements
    set target_audience = 'all', schedule_id = null
    where id = v_ann_id;
  exception
    when insufficient_privilege then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg like '%row-level security policy%announcements%' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 11B FAILED: Instructor escalated class announcement to campus-wide';
  end if;

  -- 11C: Confirm announcement stayed scoped to 'class' and v_sched_id
  select target_audience, schedule_id
  into v_ann_audience, v_ann_sched
  from public.announcements
  where id = v_ann_id;

  if v_ann_audience is distinct from 'class' or v_ann_sched is distinct from v_sched_id then
    raise exception 'TEST 11C FAILED: Announcement scope altered unexpectedly (% / %)', v_ann_audience, v_ann_sched;
  end if;

  -- TEST 12A: Instructor cannot forge 'wifi' attendance (must be blocked explicitly by trigger)
  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-16'::date, '2026-12-16 08:01:00+08'::timestamptz, 'present', 'wifi'
    );
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Automated attendance (wifi) must be verified by a trusted backend function' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 12A FAILED: Instructor wifi attendance was not blocked by validate_attendance_record()';
  end if;

  -- TEST 12B: Authorized manual override by assigned instructor succeeds and stamps marked_by
  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    session_date, time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-16'::date, '2026-12-16 08:10:00+08'::timestamptz, 'present', 'manual_override'
  )
  returning marked_by into v_marked_by;

  if v_marked_by is distinct from v_instr_uid then
    raise exception 'TEST 12B FAILED: Expected marked_by to equal instructor %, got %', v_instr_uid, v_marked_by;
  end if;

  -- TEST 12C: Unassigned instructor cannot perform manual_override on another instructor's schedule
  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_other_instr_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_other_instr_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  v_blocked := false;
  begin
    insert into public.attendance (
      student_id, subject_id, schedule_id, classroom_id,
      session_date, time_in, status, verification_method
    ) values (
      v_stud_id, v_subj_id, v_sched_id, v_room_id,
      '2026-12-18'::date, '2026-12-18 08:10:00+08'::timestamptz, 'present', 'manual_override'
    );
  exception
    when raise_exception then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg = 'Only an active administrator or assigned instructor can perform manual attendance overrides' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 12C FAILED: Unassigned instructor manual_override was not blocked by attendance authorization guard';
  end if;

  -- TEST 12D: Active authenticated admin can perform manual_override and update profiles under SECURITY INVOKER
  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_admin_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_admin_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  if public.is_trusted_service_context() then
    raise exception 'TEST 12D PRECHECK FAILED: Authenticated admin must not be treated as service_role';
  end if;

  update public.profiles
  set institutional_id = 'ADM-UPDATED-' || left(v_tag, 6)
  where id = v_other_stud_uid;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 12D FAILED: Active admin could not update profiles.institutional_id';
  end if;

  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    session_date, time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-11'::date, '2026-12-11 08:10:00+08'::timestamptz, 'present', 'manual_override'
  )
  returning marked_by into v_marked_by;

  if v_marked_by is distinct from v_admin_uid then
    raise exception 'TEST 12D FAILED: Expected admin manual_override marked_by=%, got %', v_admin_uid, v_marked_by;
  end if;

  execute 'reset role';
  perform set_config('request.jwt.claims', '{}', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);

  -- TEST 13: Storage bucket configuration, policy audit, and behavioral RLS tests
  -- 13A: Bucket privacy, size limit (5 MB), and image MIME allowlist
  if not exists (
    select 1 from storage.buckets
    where id = 'profile-images'
      and public = false
      and file_size_limit = 5242880
      and allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
  ) then
    raise exception 'TEST 13A FAILED: profile-images bucket configuration mismatch';
  end if;

  -- 13B: Inspect complete pg_policies expressions for all 4 storage.objects policies.
  -- Static limitation: inspects normalized pg_get_expr() definitions from pg_policies
  -- rather than executing the HTTP Storage API pipeline.
  -- NOTE on DELETE: Supabase enforces storage.protect_delete() on storage.objects,
  -- which unconditionally blocks direct SQL DELETE (SQLSTATE 42501) to prevent
  -- orphaned S3 blobs. Do not bypass storage.protect_delete(); 13B audits the
  -- complete DELETE policy expression in pg_policies, while behavioral DELETE
  -- must be verified via the Storage HTTP API / SDK.
  select qual, with_check
  into v_ins_qual, v_ins_check
  from pg_policies
  where schemaname = 'storage'
    and tablename = 'objects'
    and policyname = 'profile_images_insert_own'
    and cmd = 'INSERT'
    and permissive = 'PERMISSIVE'
    and 'authenticated' = any(roles);

  if not found or v_ins_qual is not null or v_ins_check is null then
    raise exception 'TEST 13B FAILED: profile_images_insert_own missing or has unexpected USING/WITH CHECK presence';
  end if;

  v_ins_check := trim(regexp_replace(
    replace(replace(replace(lower(v_ins_check), 'public.', ''), 'storage.', ''), '::text', ''),
    '\s+', ' ', 'g'
  ));
  if v_ins_check !~ '^\(*bucket_id\s*=\s*''profile-images''\)*\s+and\s+\(*is_active_user\(\)\)*\s+and\s+\(*array_length\(foldername\(name\),\s*1\)\s*=\s*1\)*\s+and\s+\(*foldername\(name\)\)?\[1\]\s*=\s*\(?auth\.uid\(\)\)?\)*\s+and\s+\(*lower\(extension\(name\)\)\s*(=\s*any\s*\(array\[''jpg'',\s*''jpeg'',\s*''png'',\s*''webp''\]\)|in\s*\(''jpg'',\s*''jpeg'',\s*''png'',\s*''webp''\))\)*$'
    or v_ins_check ~ '\bor\b'
  then
    raise exception 'TEST 13B FAILED: profile_images_insert_own WITH CHECK expression mismatch (%)', v_ins_check;
  end if;

  select qual, with_check
  into v_upd_qual, v_upd_check
  from pg_policies
  where schemaname = 'storage'
    and tablename = 'objects'
    and policyname = 'profile_images_update_own'
    and cmd = 'UPDATE'
    and permissive = 'PERMISSIVE'
    and 'authenticated' = any(roles);

  if not found or v_upd_qual is null or v_upd_check is null then
    raise exception 'TEST 13B FAILED: profile_images_update_own missing or lacks USING/WITH CHECK';
  end if;

  v_upd_qual := trim(regexp_replace(
    replace(replace(replace(lower(v_upd_qual), 'public.', ''), 'storage.', ''), '::text', ''),
    '\s+', ' ', 'g'
  ));
  if v_upd_qual !~ '^\(*bucket_id\s*=\s*''profile-images''\)*\s+and\s+\(*is_active_user\(\)\)*\s+and\s+\(*array_length\(foldername\(name\),\s*1\)\s*=\s*1\)*\s+and\s+\(*foldername\(name\)\)?\[1\]\s*=\s*\(?auth\.uid\(\)\)?\)*$'
    or v_upd_qual ~ '\bor\b'
  then
    raise exception 'TEST 13B FAILED: profile_images_update_own USING expression mismatch (%)', v_upd_qual;
  end if;

  v_upd_check := trim(regexp_replace(
    replace(replace(replace(lower(v_upd_check), 'public.', ''), 'storage.', ''), '::text', ''),
    '\s+', ' ', 'g'
  ));
  if v_upd_check !~ '^\(*bucket_id\s*=\s*''profile-images''\)*\s+and\s+\(*is_active_user\(\)\)*\s+and\s+\(*array_length\(foldername\(name\),\s*1\)\s*=\s*1\)*\s+and\s+\(*foldername\(name\)\)?\[1\]\s*=\s*\(?auth\.uid\(\)\)?\)*\s+and\s+\(*lower\(extension\(name\)\)\s*(=\s*any\s*\(array\[''jpg'',\s*''jpeg'',\s*''png'',\s*''webp''\]\)|in\s*\(''jpg'',\s*''jpeg'',\s*''png'',\s*''webp''\))\)*$'
    or v_upd_check ~ '\bor\b'
  then
    raise exception 'TEST 13B FAILED: profile_images_update_own WITH CHECK expression mismatch (%)', v_upd_check;
  end if;

  select qual, with_check
  into v_sel_qual, v_sel_check
  from pg_policies
  where schemaname = 'storage'
    and tablename = 'objects'
    and policyname = 'profile_images_select_authorized'
    and cmd = 'SELECT'
    and permissive = 'PERMISSIVE'
    and 'authenticated' = any(roles);

  if not found or v_sel_qual is null or v_sel_check is not null then
    raise exception 'TEST 13B FAILED: profile_images_select_authorized missing or has unexpected USING/WITH CHECK presence';
  end if;

  v_sel_qual := trim(regexp_replace(
    replace(replace(replace(lower(v_sel_qual), 'public.', ''), 'storage.', ''), '::text', ''),
    '\s+', ' ', 'g'
  ));
  v_sel_unquoted := regexp_replace(v_sel_qual, '''([^'']|'''')*''', '''''', 'g');
  v_or_count := coalesce(array_length(regexp_split_to_array(v_sel_unquoted, '\bor\b'), 1), 1) - 1;

  if v_or_count <> 4
    or v_sel_qual !~ '^\(*bucket_id\s*=\s*''profile-images''\)*\s+and\s+\(*is_active_user\(\)\)*\s+and\s+\(+\(?foldername\(name\)\)?\[1\]\s*=\s*\(?auth\.uid\(\)\)?\)*\s+or\s+\(*is_admin\(\)\)*\s+or\s+\(*exists\s*\(\s*select\s+1\s+from\s+\(*students\s+st\s+join\s+enrollments\s+en\s+on\s+\(*en\.student_id\s*=\s*st\.id\)*\s+join\s+schedules\s+sc\s+on\s+\(*sc\.id\s*=\s*en\.schedule_id\)*\s+where\s+\(*st\.profile_id\)*\s*=\s*\(?foldername\(name\)\)?\[1\]\)*\s+and\s+\(*sc\.instructor_id\s*=\s*current_instructor_id\(\)\)*\s+or\s+\(*exists\s*\(\s*select\s+1\s+from\s+\(*instructors\s+ins\s+join\s+schedules\s+sc\s+on\s+\(*sc\.instructor_id\s*=\s*ins\.id\)*\s+join\s+enrollments\s+en\s+on\s+\(*en\.schedule_id\s*=\s*sc\.id\)*\s+where\s+\(*ins\.profile_id\)*\s*=\s*\(?foldername\(name\)\)?\[1\]\)*\s+and\s+\(*en\.student_id\s*=\s*current_student_id\(\)\)*\s+or\s+\(*exists\s*\(\s*select\s+1\s+from\s+\(*students\s+st\s+join\s+enrollments\s+en_target\s+on\s+\(*en_target\.student_id\s*=\s*st\.id\)*\s+join\s+enrollments\s+en_viewer\s+on\s+\(*en_viewer\.schedule_id\s*=\s*en_target\.schedule_id\)*\s+where\s+\(*st\.profile_id\)*\s*=\s*\(?foldername\(name\)\)?\[1\]\)*\s+and\s+\(*en_viewer\.student_id\s*=\s*current_student_id\(\)\)*$'
  then
    raise exception 'TEST 13B FAILED: profile_images_select_authorized USING expression or OR-branch count (%) mismatch (%)', v_or_count, v_sel_qual;
  end if;

  -- Confirm top-level bucket_id + is_active_user() guard encloses all 5 OR branches
  -- (ignoring any parentheses inside single-quoted SQL string literals)
  v_gate_prefix := (regexp_match(v_sel_qual, '^(.*?\bis_active_user\(\)\)*\s+and\s+)'))[1];
  if v_gate_prefix is null then
    raise exception 'TEST 13B FAILED: profile_images_select_authorized missing top-level is_active_user() gate (%)', v_sel_qual;
  end if;

  v_gate_pos := length(v_gate_prefix);
  if substr(v_sel_qual, v_gate_pos + 1, 1) <> '(' then
    raise exception 'TEST 13B FAILED: profile_images_select_authorized OR branches not parenthesized under gate (%)', v_sel_qual;
  end if;

  v_depth := 0;
  v_gate_depth := 0;
  v_group_closed_at := 0;
  v_in_str := false;
  v_idx := 1;
  while v_idx <= length(v_sel_qual) loop
    v_ch := substr(v_sel_qual, v_idx, 1);
    if v_in_str then
      if v_ch = '''' then
        if substr(v_sel_qual, v_idx + 1, 1) = '''' then
          v_idx := v_idx + 1;
        else
          v_in_str := false;
        end if;
      end if;
    else
      if v_ch = '''' then
        v_in_str := true;
      elsif v_ch = '(' then
        v_depth := v_depth + 1;
      elsif v_ch = ')' then
        v_depth := v_depth - 1;
      end if;
    end if;

    if v_idx = v_gate_pos then
      v_gate_depth := v_depth;
    elsif v_idx > v_gate_pos and v_group_closed_at = 0 and v_depth <= v_gate_depth and not v_in_str then
      v_group_closed_at := v_idx;
    end if;

    v_idx := v_idx + 1;
  end loop;

  if v_in_str
    or v_depth <> 0
    or v_group_closed_at = 0
    or substr(v_sel_qual, v_group_closed_at + 1) !~ '^\)*\s*$'
  then
    raise exception 'TEST 13B FAILED: profile_images_select_authorized OR group escapes bucket/active-user gate (%)', v_sel_qual;
  end if;

  select qual, with_check
  into v_del_qual, v_del_check
  from pg_policies
  where schemaname = 'storage'
    and tablename = 'objects'
    and policyname = 'profile_images_delete_own'
    and cmd = 'DELETE'
    and permissive = 'PERMISSIVE'
    and 'authenticated' = any(roles);

  if not found or v_del_qual is null or v_del_check is not null then
    raise exception 'TEST 13B FAILED: profile_images_delete_own missing or has unexpected USING/WITH CHECK presence';
  end if;

  v_del_qual := trim(regexp_replace(
    replace(replace(replace(lower(v_del_qual), 'public.', ''), 'storage.', ''), '::text', ''),
    '\s+', ' ', 'g'
  ));
  if v_del_qual !~ '^\(*bucket_id\s*=\s*''profile-images''\)*\s+and\s+\(*is_active_user\(\)\)*\s+and\s+\(*array_length\(foldername\(name\),\s*1\)\s*=\s*1\)*\s+and\s+\(*foldername\(name\)\)?\[1\]\s*=\s*\(?auth\.uid\(\)\)?\)*$'
    or v_del_qual ~ '\bor\b'
  then
    raise exception 'TEST 13B FAILED: profile_images_delete_own USING expression mismatch (%)', v_del_qual;
  end if;

  -- Audit any additional PERMISSIVE policies on storage.objects by command type.
  -- Policies for other buckets are permitted only when EVERY applicable
  -- expression (qual for SELECT/DELETE; with_check for INSERT; both qual and
  -- coalesce(with_check, qual) for UPDATE/ALL) enforces a mandatory top-level
  -- non-profile-images bucket_id equality/allowlist restriction outside SQL
  -- string literals, without NOT negation or outer OR bypasses.
  for v_stray in
    select policyname, cmd, qual, with_check
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and permissive = 'PERMISSIVE'
      and policyname not in (
        'profile_images_insert_own',
        'profile_images_update_own',
        'profile_images_select_authorized',
        'profile_images_delete_own'
      )
  loop
    if v_stray.cmd in ('SELECT', 'DELETE') then
      v_stray_exprs := array[v_stray.qual];
    elsif v_stray.cmd = 'INSERT' then
      v_stray_exprs := array[v_stray.with_check];
    elsif v_stray.cmd in ('UPDATE', 'ALL') then
      v_stray_exprs := array[v_stray.qual, coalesce(v_stray.with_check, v_stray.qual)];
    else
      raise exception 'TEST 13B FAILED: Unexpected command "%" on stray storage.objects policy "%"',
        v_stray.cmd, v_stray.policyname;
    end if;

    foreach v_raw_expr in array v_stray_exprs loop
      if v_raw_expr is null or trim(v_raw_expr) = '' then
        raise exception 'TEST 13B FAILED: Stray permissive policy "%" (%) has empty or null expression',
          v_stray.policyname, v_stray.cmd;
      end if;

      -- Pass 1: Character-by-character SQL lexer (tracks '...' / E'...' string
      -- literals, "..." identifiers, SQL comments, operators, and SELECT subqueries)
      v_tok_types := array[]::text[];
      v_tok_vals := array[]::text[];
      v_tok_subq := array[]::boolean[];
      v_paren_subq := array[]::boolean[];
      v_expr_len := length(v_raw_expr);
      v_idx := 1;

      while v_idx <= v_expr_len loop
        v_ch := substr(v_raw_expr, v_idx, 1);
        v_next_ch := substr(v_raw_expr, v_idx + 1, 1);

        if v_ch ~ '\s' then
          v_idx := v_idx + 1;

        elsif v_ch = '-' and v_next_ch = '-' then
          v_idx := v_idx + 2;
          while v_idx <= v_expr_len and substr(v_raw_expr, v_idx, 1) <> E'\n' loop
            v_idx := v_idx + 1;
          end loop;

        elsif v_ch = '/' and v_next_ch = '*' then
          v_cmt_depth := 1;
          v_idx := v_idx + 2;
          while v_idx <= v_expr_len and v_cmt_depth > 0 loop
            if substr(v_raw_expr, v_idx, 2) = '/*' then
              v_cmt_depth := v_cmt_depth + 1;
              v_idx := v_idx + 2;
            elsif substr(v_raw_expr, v_idx, 2) = '*/' then
              v_cmt_depth := v_cmt_depth - 1;
              v_idx := v_idx + 2;
            else
              v_idx := v_idx + 1;
            end if;
          end loop;
          if v_cmt_depth > 0 then
            raise exception 'TEST 13B FAILED: Unterminated block comment in stray policy "%" (%)',
              v_stray.policyname, v_raw_expr;
          end if;

        elsif v_ch = '''' or ((v_ch = 'e' or v_ch = 'E') and v_next_ch = '''') then
          v_is_esc_str := (v_ch <> '''');
          if v_is_esc_str then
            v_idx := v_idx + 2;
          else
            v_idx := v_idx + 1;
          end if;
          v_tok_lit := '';
          v_tok_closed := false;

          while v_idx <= v_expr_len loop
            v_ch := substr(v_raw_expr, v_idx, 1);
            if v_is_esc_str and v_ch = '\' then
              if v_idx + 1 <= v_expr_len then
                v_tok_lit := v_tok_lit || substr(v_raw_expr, v_idx + 1, 1);
                v_idx := v_idx + 2;
              else
                v_idx := v_idx + 1;
              end if;
            elsif v_ch = '''' then
              if substr(v_raw_expr, v_idx + 1, 1) = '''' then
                v_tok_lit := v_tok_lit || '''';
                v_idx := v_idx + 2;
              else
                v_tok_closed := true;
                v_idx := v_idx + 1;
                exit;
              end if;
            else
              v_tok_lit := v_tok_lit || v_ch;
              v_idx := v_idx + 1;
            end if;
          end loop;

          if not v_tok_closed then
            raise exception 'TEST 13B FAILED: Unterminated string literal in stray policy "%" (%)',
              v_stray.policyname, v_raw_expr;
          end if;

          v_tok_types := array_append(v_tok_types, 'STR');
          v_tok_vals := array_append(v_tok_vals, v_tok_lit);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);

        elsif v_ch = '"' then
          v_idx := v_idx + 1;
          v_tok_lit := '';
          v_tok_closed := false;

          while v_idx <= v_expr_len loop
            v_ch := substr(v_raw_expr, v_idx, 1);
            if v_ch = '"' then
              if substr(v_raw_expr, v_idx + 1, 1) = '"' then
                v_tok_lit := v_tok_lit || '"';
                v_idx := v_idx + 2;
              else
                v_tok_closed := true;
                v_idx := v_idx + 1;
                exit;
              end if;
            else
              v_tok_lit := v_tok_lit || v_ch;
              v_idx := v_idx + 1;
            end if;
          end loop;

          if not v_tok_closed then
            raise exception 'TEST 13B FAILED: Unterminated quoted identifier in stray policy "%" (%)',
              v_stray.policyname, v_raw_expr;
          end if;

          v_tok_types := array_append(v_tok_types, 'IDENT');
          v_tok_vals := array_append(v_tok_vals, v_tok_lit);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);

        elsif v_ch = '(' then
          v_tok_types := array_append(v_tok_types, 'LPAREN');
          v_tok_vals := array_append(v_tok_vals, '(');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_paren_subq := array_append(v_paren_subq, false);
          v_idx := v_idx + 1;

        elsif v_ch = ')' then
          v_stack_len := coalesce(array_length(v_paren_subq, 1), 0);
          if v_stack_len = 0 then
            raise exception 'TEST 13B FAILED: Unbalanced parentheses in stray policy "%" (%)',
              v_stray.policyname, v_raw_expr;
          end if;
          if v_stack_len = 1 then
            v_paren_subq := array[]::boolean[];
          else
            v_paren_subq := v_paren_subq[1 : v_stack_len - 1];
          end if;
          v_tok_types := array_append(v_tok_types, 'RPAREN');
          v_tok_vals := array_append(v_tok_vals, ')');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;

        elsif v_ch = '[' then
          v_tok_types := array_append(v_tok_types, 'LBRACK');
          v_tok_vals := array_append(v_tok_vals, '[');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;

        elsif v_ch = ']' then
          v_tok_types := array_append(v_tok_types, 'RBRACK');
          v_tok_vals := array_append(v_tok_vals, ']');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;

        elsif v_ch = ',' then
          v_tok_types := array_append(v_tok_types, 'COMMA');
          v_tok_vals := array_append(v_tok_vals, ',');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;

        elsif v_ch = '.' then
          v_tok_types := array_append(v_tok_types, 'DOT');
          v_tok_vals := array_append(v_tok_vals, '.');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;

        elsif v_ch = ':' and v_next_ch = ':' then
          v_tok_types := array_append(v_tok_types, 'CAST');
          v_tok_vals := array_append(v_tok_vals, '::');
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 2;

        elsif v_ch ~ '[a-zA-Z_]' then
          v_tok_lit := '';
          while v_idx <= v_expr_len and substr(v_raw_expr, v_idx, 1) ~ '[a-zA-Z0-9_$]' loop
            v_tok_lit := v_tok_lit || substr(v_raw_expr, v_idx, 1);
            v_idx := v_idx + 1;
          end loop;
          v_tok_lit := lower(v_tok_lit);
          if v_tok_lit = 'select' and coalesce(array_length(v_paren_subq, 1), 0) > 0 then
            v_paren_subq[array_length(v_paren_subq, 1)] := true;
          end if;
          v_tok_types := array_append(v_tok_types, 'WORD');
          v_tok_vals := array_append(v_tok_vals, v_tok_lit);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);

        elsif v_ch ~ '[0-9]' then
          v_tok_lit := '';
          while v_idx <= v_expr_len and substr(v_raw_expr, v_idx, 1) ~ '[0-9.]' loop
            v_tok_lit := v_tok_lit || substr(v_raw_expr, v_idx, 1);
            v_idx := v_idx + 1;
          end loop;
          v_tok_types := array_append(v_tok_types, 'NUM');
          v_tok_vals := array_append(v_tok_vals, v_tok_lit);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);

        elsif v_ch ~ '[+\-*/<>=~!@#%^&|`?]' then
          v_tok_lit := '';
          while v_idx <= v_expr_len
            and substr(v_raw_expr, v_idx, 1) ~ '[+\-*/<>=~!@#%^&|`?]'
            and substr(v_raw_expr, v_idx, 2) not in ('--', '/*')
          loop
            v_tok_lit := v_tok_lit || substr(v_raw_expr, v_idx, 1);
            v_idx := v_idx + 1;
          end loop;
          v_tok_types := array_append(v_tok_types, 'OP');
          v_tok_vals := array_append(v_tok_vals, v_tok_lit);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);

        else
          v_tok_types := array_append(v_tok_types, 'OTHER');
          v_tok_vals := array_append(v_tok_vals, v_ch);
          v_tok_subq := array_append(v_tok_subq, coalesce(array_position(v_paren_subq, true), 0) > 0);
          v_idx := v_idx + 1;
        end if;
      end loop;

      if coalesce(array_length(v_paren_subq, 1), 0) <> 0 then
        raise exception 'TEST 13B FAILED: Unclosed parentheses in stray policy "%" (%)',
          v_stray.policyname, v_raw_expr;
      end if;

      v_raw_cnt := coalesce(array_length(v_tok_types, 1), 0);
      for v_k in 1 .. v_raw_cnt loop
        if v_tok_types[v_k] <> 'STR' and v_tok_vals[v_k] ~* 'profile-images' then
          raise exception 'TEST 13B FAILED: Stray permissive storage.objects policy "%" (%) references profile-images outside string literals (%)',
            v_stray.policyname, v_stray.cmd, v_raw_expr;
        end if;
      end loop;

      -- Pass 2: Strip benign PostgreSQL string-type casts (::text, ::varchar,
      -- ::bpchar, ::name, ::character varying, optional pg_catalog./[]) outside
      -- string literals and build paren depth + matching paren maps.
      v_clean_types := array[]::text[];
      v_clean_vals := array[]::text[];
      v_clean_subq := array[]::boolean[];
      v_k := 1;

      while v_k <= v_raw_cnt loop
        if v_tok_types[v_k] = 'CAST' then
          v_j := v_k + 1;
          v_is_text_cast := false;

          if v_j + 1 <= v_raw_cnt
            and v_tok_types[v_j] in ('WORD', 'IDENT')
            and lower(v_tok_vals[v_j]) = 'pg_catalog'
            and v_tok_types[v_j + 1] = 'DOT'
          then
            v_j := v_j + 2;
          end if;

          if v_j <= v_raw_cnt
            and v_tok_types[v_j] in ('WORD', 'IDENT')
            and lower(v_tok_vals[v_j]) in ('text', 'varchar', 'bpchar', 'name')
          then
            v_j := v_j + 1;
            v_is_text_cast := true;
          elsif v_j + 1 <= v_raw_cnt
            and v_tok_types[v_j] in ('WORD', 'IDENT')
            and lower(v_tok_vals[v_j]) = 'character'
            and v_tok_types[v_j + 1] in ('WORD', 'IDENT')
            and lower(v_tok_vals[v_j + 1]) = 'varying'
          then
            v_j := v_j + 2;
            v_is_text_cast := true;
          end if;

          if v_is_text_cast then
            if v_j + 2 <= v_raw_cnt
              and v_tok_types[v_j] = 'LPAREN'
              and v_tok_types[v_j + 1] = 'NUM'
              and v_tok_types[v_j + 2] = 'RPAREN'
            then
              v_j := v_j + 3;
            end if;
            while v_j + 1 <= v_raw_cnt
              and v_tok_types[v_j] = 'LBRACK'
              and v_tok_types[v_j + 1] = 'RBRACK'
            loop
              v_j := v_j + 2;
            end loop;
            v_k := v_j;
            continue;
          end if;
        end if;

        v_clean_types := array_append(v_clean_types, v_tok_types[v_k]);
        v_clean_vals := array_append(v_clean_vals, v_tok_vals[v_k]);
        v_clean_subq := array_append(v_clean_subq, v_tok_subq[v_k]);
        v_k := v_k + 1;
      end loop;

      v_clean_cnt := coalesce(array_length(v_clean_types, 1), 0);
      v_clean_depths := array_fill(0, array[v_clean_cnt]);
      v_clean_match := array_fill(0, array[v_clean_cnt]);
      v_paren_stack := array[]::integer[];
      v_depth := 0;

      for v_k in 1 .. v_clean_cnt loop
        if v_clean_types[v_k] = 'LPAREN' then
          v_clean_depths[v_k] := v_depth;
          v_depth := v_depth + 1;
          v_paren_stack := array_append(v_paren_stack, v_k);
        elsif v_clean_types[v_k] = 'RPAREN' then
          v_depth := v_depth - 1;
          v_stack_len := coalesce(array_length(v_paren_stack, 1), 0);
          v_open_idx := v_paren_stack[v_stack_len];
          if v_stack_len <= 1 then
            v_paren_stack := array[]::integer[];
          else
            v_paren_stack := v_paren_stack[1 : v_stack_len - 1];
          end if;
          v_clean_depths[v_k] := v_depth;
          v_clean_match[v_open_idx] := v_k;
          v_clean_match[v_k] := v_open_idx;
        else
          v_clean_depths[v_k] := v_depth;
        end if;
      end loop;

      -- Pass 3: Locate genuine non-subquery `bucket_id` equality / allowlist
      -- predicates anchored on an unquoted `=` operator token, then verify
      -- absence of enclosing NOT negation and outer OR bypasses.
      v_found_bkt_pred := false;
      v_safe_bkt_pred := false;
      v_fail_reason := '';

      for v_eq in 1 .. v_clean_cnt loop
        if v_clean_types[v_eq] <> 'OP'
          or v_clean_vals[v_eq] <> '='
          or v_clean_subq[v_eq]
        then
          continue;
        end if;

        v_lhs_end := v_eq - 1;
        if v_lhs_end < 1 then
          continue;
        end if;

        v_lhs_kind := '';
        if v_clean_types[v_lhs_end] = 'RPAREN' then
          v_open_idx := v_clean_match[v_lhs_end];
          if v_open_idx > 1
            and v_clean_types[v_open_idx - 1] in ('WORD', 'IDENT')
            and lower(v_clean_vals[v_open_idx - 1]) not in ('and', 'or', 'not')
          then
            continue;
          end if;
          v_lhs_start := v_open_idx;
          v_inner_l := v_open_idx + 1;
          v_inner_r := v_lhs_end - 1;
          while v_inner_l < v_inner_r
            and v_clean_types[v_inner_l] = 'LPAREN'
            and v_clean_match[v_inner_l] = v_inner_r
          loop
            v_inner_l := v_inner_l + 1;
            v_inner_r := v_inner_r - 1;
          end loop;
        elsif v_clean_types[v_lhs_end] = 'STR' then
          v_lhs_start := v_lhs_end;
          v_inner_l := v_lhs_end;
          v_inner_r := v_lhs_end;
        elsif v_clean_types[v_lhs_end] in ('WORD', 'IDENT')
          and v_clean_vals[v_lhs_end] = 'bucket_id'
        then
          if v_lhs_end >= 5
            and v_clean_types[v_lhs_end - 1] = 'DOT'
            and v_clean_types[v_lhs_end - 2] in ('WORD', 'IDENT')
            and v_clean_vals[v_lhs_end - 2] = 'objects'
            and v_clean_types[v_lhs_end - 3] = 'DOT'
            and v_clean_types[v_lhs_end - 4] in ('WORD', 'IDENT')
            and v_clean_vals[v_lhs_end - 4] = 'storage'
          then
            v_lhs_start := v_lhs_end - 4;
          elsif v_lhs_end >= 3
            and v_clean_types[v_lhs_end - 1] = 'DOT'
            and v_clean_types[v_lhs_end - 2] in ('WORD', 'IDENT')
            and v_clean_vals[v_lhs_end - 2] = 'objects'
          then
            v_lhs_start := v_lhs_end - 2;
          else
            v_lhs_start := v_lhs_end;
          end if;
          v_inner_l := v_lhs_start;
          v_inner_r := v_lhs_end;
        else
          continue;
        end if;

        if v_inner_l = v_inner_r
          and v_clean_types[v_inner_l] = 'STR'
          and length(v_clean_vals[v_inner_l]) > 0
          and lower(v_clean_vals[v_inner_l]) <> 'profile-images'
        then
          v_lhs_kind := 'STR';
        elsif (
          v_inner_r = v_inner_l
          and v_clean_types[v_inner_l] in ('WORD', 'IDENT')
          and v_clean_vals[v_inner_l] = 'bucket_id'
        ) or (
          v_inner_r = v_inner_l + 2
          and v_clean_types[v_inner_l] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l] = 'objects'
          and v_clean_types[v_inner_l + 1] = 'DOT'
          and v_clean_types[v_inner_l + 2] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 2] = 'bucket_id'
        ) or (
          v_inner_r = v_inner_l + 4
          and v_clean_types[v_inner_l] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l] = 'storage'
          and v_clean_types[v_inner_l + 1] = 'DOT'
          and v_clean_types[v_inner_l + 2] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 2] = 'objects'
          and v_clean_types[v_inner_l + 3] = 'DOT'
          and v_clean_types[v_inner_l + 4] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 4] = 'bucket_id'
        ) then
          v_lhs_kind := 'COL';
        else
          continue;
        end if;

        if v_lhs_start > 1 then
          if not (
            v_clean_types[v_lhs_start - 1] = 'LPAREN'
            or (
              v_clean_types[v_lhs_start - 1] = 'WORD'
              and v_clean_vals[v_lhs_start - 1] in ('and', 'or', 'not')
            )
          ) then
            continue;
          end if;
        end if;

        v_rhs_start := v_eq + 1;
        if v_rhs_start > v_clean_cnt then
          continue;
        end if;

        if v_lhs_kind = 'COL'
          and v_clean_types[v_rhs_start] = 'WORD'
          and v_clean_vals[v_rhs_start] = 'any'
        then
          if v_rhs_start + 1 > v_clean_cnt or v_clean_types[v_rhs_start + 1] <> 'LPAREN' then
            continue;
          end if;
          v_rhs_end := v_clean_match[v_rhs_start + 1];
          v_inner_l := v_rhs_start + 2;
          v_inner_r := v_rhs_end - 1;
          while v_inner_l < v_inner_r
            and v_clean_types[v_inner_l] = 'LPAREN'
            and v_clean_match[v_inner_l] = v_inner_r
          loop
            v_inner_l := v_inner_l + 1;
            v_inner_r := v_inner_r - 1;
          end loop;

          if v_inner_r < v_inner_l + 3
            or v_clean_types[v_inner_l] <> 'WORD'
            or v_clean_vals[v_inner_l] <> 'array'
            or v_clean_types[v_inner_l + 1] <> 'LBRACK'
            or v_clean_types[v_inner_r] <> 'RBRACK'
            or ((v_inner_r - 1) - (v_inner_l + 2)) % 2 <> 0
          then
            continue;
          end if;

          v_arr_ok := true;
          for v_k in (v_inner_l + 2) .. (v_inner_r - 1) loop
            if (v_k - (v_inner_l + 2)) % 2 = 0 then
              if v_clean_types[v_k] <> 'STR'
                or length(v_clean_vals[v_k]) = 0
                or lower(v_clean_vals[v_k]) = 'profile-images'
              then
                v_arr_ok := false;
                exit;
              end if;
            else
              if v_clean_types[v_k] <> 'COMMA' then
                v_arr_ok := false;
                exit;
              end if;
            end if;
          end loop;

          if not v_arr_ok then
            continue;
          end if;
        else
          if v_clean_types[v_rhs_start] = 'LPAREN' then
            v_rhs_end := v_clean_match[v_rhs_start];
            v_inner_l := v_rhs_start + 1;
            v_inner_r := v_rhs_end - 1;
            while v_inner_l < v_inner_r
              and v_clean_types[v_inner_l] = 'LPAREN'
              and v_clean_match[v_inner_l] = v_inner_r
            loop
              v_inner_l := v_inner_l + 1;
              v_inner_r := v_inner_r - 1;
            end loop;
          elsif v_lhs_kind = 'COL' and v_clean_types[v_rhs_start] = 'STR' then
            v_rhs_end := v_rhs_start;
            v_inner_l := v_rhs_start;
            v_inner_r := v_rhs_start;
          elsif v_lhs_kind = 'STR' and v_clean_types[v_rhs_start] in ('WORD', 'IDENT') then
            if v_rhs_start + 4 <= v_clean_cnt
              and v_clean_vals[v_rhs_start] = 'storage'
              and v_clean_types[v_rhs_start + 1] = 'DOT'
              and v_clean_types[v_rhs_start + 2] in ('WORD', 'IDENT') and v_clean_vals[v_rhs_start + 2] = 'objects'
              and v_clean_types[v_rhs_start + 3] = 'DOT'
              and v_clean_types[v_rhs_start + 4] in ('WORD', 'IDENT') and v_clean_vals[v_rhs_start + 4] = 'bucket_id'
            then
              v_rhs_end := v_rhs_start + 4;
            elsif v_rhs_start + 2 <= v_clean_cnt
              and v_clean_vals[v_rhs_start] = 'objects'
              and v_clean_types[v_rhs_start + 1] = 'DOT'
              and v_clean_types[v_rhs_start + 2] in ('WORD', 'IDENT') and v_clean_vals[v_rhs_start + 2] = 'bucket_id'
            then
              v_rhs_end := v_rhs_start + 2;
            elsif v_clean_vals[v_rhs_start] = 'bucket_id' then
              v_rhs_end := v_rhs_start;
            else
              continue;
            end if;
            v_inner_l := v_rhs_start;
            v_inner_r := v_rhs_end;
          else
            continue;
          end if;

          if v_lhs_kind = 'COL' then
            if v_inner_l <> v_inner_r
              or v_clean_types[v_inner_l] <> 'STR'
              or length(v_clean_vals[v_inner_l]) = 0
              or lower(v_clean_vals[v_inner_l]) = 'profile-images'
            then
              continue;
            end if;
          else
            if not (
              (
                v_inner_r = v_inner_l
                and v_clean_types[v_inner_l] in ('WORD', 'IDENT')
                and v_clean_vals[v_inner_l] = 'bucket_id'
              ) or (
                v_inner_r = v_inner_l + 2
                and v_clean_types[v_inner_l] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l] = 'objects'
                and v_clean_types[v_inner_l + 1] = 'DOT'
                and v_clean_types[v_inner_l + 2] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 2] = 'bucket_id'
              ) or (
                v_inner_r = v_inner_l + 4
                and v_clean_types[v_inner_l] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l] = 'storage'
                and v_clean_types[v_inner_l + 1] = 'DOT'
                and v_clean_types[v_inner_l + 2] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 2] = 'objects'
                and v_clean_types[v_inner_l + 3] = 'DOT'
                and v_clean_types[v_inner_l + 4] in ('WORD', 'IDENT') and v_clean_vals[v_inner_l + 4] = 'bucket_id'
              )
            ) then
              continue;
            end if;
          end if;
        end if;

        if v_rhs_end < v_clean_cnt then
          if not (
            v_clean_types[v_rhs_end + 1] = 'RPAREN'
            or (
              v_clean_types[v_rhs_end + 1] = 'WORD'
              and v_clean_vals[v_rhs_end + 1] in ('and', 'or')
            )
          ) then
            continue;
          end if;
        end if;

        v_found_bkt_pred := true;
        v_p_start := v_lhs_start;
        v_p_end := v_rhs_end;

        while v_p_start > 1
          and v_clean_types[v_p_start - 1] = 'LPAREN'
          and v_clean_match[v_p_start - 1] = v_p_end + 1
          and (
            v_p_start - 1 = 1
            or v_clean_types[v_p_start - 2] not in ('WORD', 'IDENT')
            or lower(v_clean_vals[v_p_start - 2]) in ('and', 'or', 'not')
          )
        loop
          v_p_start := v_p_start - 1;
          v_p_end := v_p_end + 1;
        end loop;

        if v_p_start > 1 then
          if not (
            v_clean_types[v_p_start - 1] = 'LPAREN'
            or (
              v_clean_types[v_p_start - 1] = 'WORD'
              and v_clean_vals[v_p_start - 1] in ('and', 'or', 'not')
            )
          ) then
            continue;
          end if;
        end if;

        if v_p_end < v_clean_cnt then
          if not (
            v_clean_types[v_p_end + 1] = 'RPAREN'
            or (
              v_clean_types[v_p_end + 1] = 'WORD'
              and v_clean_vals[v_p_end + 1] in ('and', 'or')
            )
          ) then
            continue;
          end if;
        end if;

        v_is_negated := false;
        for v_k in 1 .. (v_p_start - 1) loop
          if v_clean_types[v_k] = 'WORD' and v_clean_vals[v_k] = 'not' then
            if v_k = v_p_start - 1 then
              v_is_negated := true;
              exit;
            elsif v_clean_types[v_k + 1] = 'LPAREN' and v_clean_match[v_k + 1] > v_p_end then
              v_is_negated := true;
              exit;
            end if;
          end if;
        end loop;

        if v_is_negated then
          v_fail_reason := 'negates bucket_id restriction';
          continue;
        end if;

        v_guard_depth := v_clean_depths[v_p_start];
        v_has_outer_or := false;
        for v_k in 1 .. v_clean_cnt loop
          if v_clean_types[v_k] = 'WORD'
            and v_clean_vals[v_k] = 'or'
            and not v_clean_subq[v_k]
            and v_clean_depths[v_k] <= v_guard_depth
          then
            v_has_outer_or := true;
            exit;
          end if;
        end loop;

        if v_has_outer_or then
          v_fail_reason := 'contains outer OR that could bypass bucket_id restriction';
          continue;
        end if;

        v_safe_bkt_pred := true;
        exit;
      end loop;

      if not v_found_bkt_pred then
        raise exception 'TEST 13B FAILED: Stray permissive policy "%" (%) lacks explicit non-profile-images bucket_id equality/allowlist restriction (%)',
          v_stray.policyname, v_stray.cmd, v_raw_expr;
      elsif not v_safe_bkt_pred then
        raise exception 'TEST 13B FAILED: Stray permissive policy "%" (%) % (%)',
          v_stray.policyname, v_stray.cmd, v_fail_reason, v_raw_expr;
      end if;
    end loop;
  end loop;

  -- 13C: Positive DB metadata-row baseline as owner (v_stud_uid): INSERT, SELECT, UPDATE.
  -- NOTE: Direct SQL operations on storage.objects validate PostgreSQL RLS and
  -- metadata-row rules only; actual binary uploads, MIME/5 MB enforcement, signed
  -- URL downloads, and deletes must be verified via the Storage HTTP API / SDK.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_stud_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_stud_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  if auth.uid() is distinct from v_stud_uid then
    raise exception 'TEST 13C PRECHECK FAILED: auth.uid() mismatch (% vs %)', auth.uid(), v_stud_uid;
  end if;

  insert into storage.objects (bucket_id, name, owner)
  values (
    'profile-images',
    v_stud_uid::text || '/avatar_test_' || left(v_tag, 6) || '.png',
    v_stud_uid
  )
  returning id into v_obj_id;

  if v_obj_id is null then
    raise exception 'TEST 13C FAILED: Owner could not insert own profile image metadata row';
  end if;

  select count(*) into v_row_count from storage.objects where id = v_obj_id;
  if v_row_count <> 1 then
    raise exception 'TEST 13C FAILED: Owner could not read own profile image metadata row (rows=%)', v_row_count;
  end if;

  update storage.objects
  set metadata = jsonb_build_object('mimetype', 'image/png', 'size', 1024)
  where id = v_obj_id;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 13C FAILED: Owner could not update own profile image metadata (rows=%)', v_row_count;
  end if;

  -- 13D: Authorized readers (assigned instructor, active admin) CAN read student image metadata;
  -- unauthorized readers (unassigned instructor, unrelated student) CANNOT.
  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_instr_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_instr_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  select count(*) into v_row_count from storage.objects where id = v_obj_id;
  if v_row_count <> 1 then
    raise exception 'TEST 13D FAILED: Assigned instructor could not read enrolled student profile image (rows=%)', v_row_count;
  end if;

  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_admin_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_admin_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  select count(*) into v_row_count from storage.objects where id = v_obj_id;
  if v_row_count <> 1 then
    raise exception 'TEST 13D FAILED: Active admin could not read profile image (rows=%)', v_row_count;
  end if;

  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_other_instr_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_other_instr_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  select count(*) into v_row_count from storage.objects where id = v_obj_id;
  if v_row_count <> 0 then
    raise exception 'TEST 13D FAILED: Unassigned instructor could read non-enrolled student profile image (rows=%)', v_row_count;
  end if;

  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_other_stud_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_other_stud_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  select count(*) into v_row_count from storage.objects where id = v_obj_id;
  if v_row_count <> 0 then
    raise exception 'TEST 13D FAILED: Unrelated student could read another user private profile image (rows=%)', v_row_count;
  end if;

  -- 13E: Unauthorized user cannot insert metadata row into another user's folder or with disallowed extension
  v_blocked := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values (
      'profile-images',
      v_stud_uid::text || '/hijack_' || left(v_tag, 6) || '.png',
      v_other_stud_uid
    );
  exception
    when insufficient_privilege then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg like '%new row violates row-level security policy%objects%' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 13E FAILED: User inserted object row into another user folder';
  end if;

  v_blocked := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values (
      'profile-images',
      v_other_stud_uid::text || '/invalid_' || left(v_tag, 6) || '.exe',
      v_other_stud_uid
    );
  exception
    when insufficient_privilege then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg like '%new row violates row-level security policy%objects%' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 13E FAILED: User inserted disallowed extension into profile-images';
  end if;

  -- 13F: Unauthorized user cannot update another user's profile image metadata row
  update storage.objects
  set metadata = jsonb_build_object('tampered', true)
  where id = v_obj_id;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 0 then
    raise exception 'TEST 13F FAILED: Unauthorized user updated another user profile image (rows=%)', v_row_count;
  end if;

  -- Re-verify as owner that metadata remained intact
  execute 'reset role';
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_stud_uid::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', v_stud_uid::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  select metadata into v_obj_meta from storage.objects where id = v_obj_id;
  if v_obj_meta ->> 'tampered' is not null or v_obj_meta ->> 'mimetype' is distinct from 'image/png' then
    raise exception 'TEST 13F FAILED: Profile image metadata unexpectedly altered (%)', v_obj_meta;
  end if;

  -- 13G: Owner UPDATE WITH CHECK enforcement (currently impersonating v_stud_uid):
  -- First prove positive baseline: owner CAN update name within own folder to an
  -- allowed extension (.webp), confirming authenticated holds UPDATE privilege on
  -- storage.objects.name and no Storage trigger rejects valid name updates.
  update storage.objects
  set name = v_stud_uid::text || '/avatar_test_' || left(v_tag, 6) || '.webp'
  where id = v_obj_id;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 13G PRECHECK FAILED: Owner valid in-folder rename modified % rows', v_row_count;
  end if;

  -- Owner cannot move their own profile image into another user's folder
  v_blocked := false;
  begin
    update storage.objects
    set name = v_other_stud_uid::text || '/moved_' || left(v_tag, 6) || '.png'
    where id = v_obj_id;
  exception
    when insufficient_privilege then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg like '%new row violates row-level security policy%objects%' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 13G FAILED: Owner moved profile image into another user folder';
  end if;

  -- Owner cannot change extension to a disallowed type
  v_blocked := false;
  begin
    update storage.objects
    set name = v_stud_uid::text || '/avatar_test_' || left(v_tag, 6) || '.exe'
    where id = v_obj_id;
  exception
    when insufficient_privilege then
      get stacked diagnostics v_err_msg = message_text;
      if v_err_msg like '%new row violates row-level security policy%objects%' then
        v_blocked := true;
      else
        raise;
      end if;
  end;
  if not v_blocked then
    raise exception 'TEST 13G FAILED: Owner changed profile image extension to disallowed .exe';
  end if;

  select name into v_obj_name from storage.objects where id = v_obj_id;
  if v_obj_name is distinct from (v_stud_uid::text || '/avatar_test_' || left(v_tag, 6) || '.webp') then
    raise exception 'TEST 13G FAILED: Profile image object path unexpectedly altered (%)', v_obj_name;
  end if;

  execute 'reset role';
  perform set_config('request.jwt.claims', '{}', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);

  -- ==========================================================================
  -- TEST 14: Simulated PostgreSQL service_role session (DB-layer simulation ONLY)
  -- NOTE: Switching role in SQL via SET LOCAL ROLE service_role verifies how
  -- database triggers/RLS behave when invoked as PostgreSQL role service_role;
  -- it does NOT execute or verify the deployed Deno Edge Function HTTP endpoint,
  -- JWT verification, or environment secrets.
  -- ==========================================================================
  perform set_config(
    'request.jwt.claims',
    json_build_object('role', 'service_role')::text,
    true
  );
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'service_role', true);
  execute 'set local role service_role';

  if not public.is_trusted_service_context() then
    raise exception 'TEST 14A FAILED: Simulated service_role session was not recognized as trusted service context';
  end if;

  -- Simulated service_role write to protected profile columns (matching DB operations used by admin-create-user)
  update public.profiles
  set role = 'instructor', institutional_id = 'EMP-SIM-' || left(v_tag, 6), account_status = 'pending'
  where id = v_other_stud_uid;
  get diagnostics v_row_count = row_count;
  if v_row_count <> 1 then
    raise exception 'TEST 14B FAILED: Simulated service_role could not update protected profile columns';
  end if;

  -- Simulated service_role insert of automated wifi attendance within Asia/Manila class window (Fri 08:05 -> present)
  insert into public.attendance (
    student_id, subject_id, schedule_id, classroom_id,
    time_in, status, verification_method
  ) values (
    v_stud_id, v_subj_id, v_sched_id, v_room_id,
    '2026-12-18 08:05:00+08'::timestamptz, 'late', 'wifi'
  )
  returning status::text into v_att_status;

  if v_att_status is distinct from 'present' then
    raise exception 'TEST 14C FAILED: Expected simulated service_role wifi attendance at 08:05 to classify as present, got %', v_att_status;
  end if;

  execute 'reset role';
  perform set_config('request.jwt.claims', '{}', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);

  raise notice 'ALL DORSU SMARTCONNECT SECURITY & CONSTRAINT TESTS PASSED';
exception
  when others then
    execute 'reset role';
    perform set_config('request.jwt.claims', '{}', true);
    perform set_config('request.jwt.claim.sub', '', true);
    perform set_config('request.jwt.claim.role', '', true);
    raise;
end $$;

rollback;
