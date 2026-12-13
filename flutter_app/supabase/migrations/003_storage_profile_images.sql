-- ============================================================================
-- DORSU SmartConnect - Phase 2 Supabase Storage Configuration (profile-images)
-- ============================================================================

-- Create private bucket with strict 5 MB limit and image MIME allowlist
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-images',
  'profile-images',
  false,
  5242880, -- 5 MB
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

-- Folder convention: <user_uuid>/<filename>.<ext>
-- Only active authenticated users can upload, replace, or delete inside their own folder.
drop policy if exists "profile_images_insert_own" on storage.objects;
create policy "profile_images_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profile-images'
    and public.is_active_user()
    and array_length(storage.foldername(name), 1) = 1
    and (storage.foldername(name))[1] = auth.uid()::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
  );

drop policy if exists "profile_images_update_own" on storage.objects;
create policy "profile_images_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'profile-images'
    and public.is_active_user()
    and array_length(storage.foldername(name), 1) = 1
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'profile-images'
    and public.is_active_user()
    and array_length(storage.foldername(name), 1) = 1
    and (storage.foldername(name))[1] = auth.uid()::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
  );

drop policy if exists "profile_images_delete_own" on storage.objects;
create policy "profile_images_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'profile-images'
    and public.is_active_user()
    and array_length(storage.foldername(name), 1) = 1
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Read policy: Owner, Admins, Instructors of enrolled students,
-- Students viewing their Instructors, and authorized classmates sharing a schedule.
drop policy if exists "profile_images_select_authorized" on storage.objects;
create policy "profile_images_select_authorized"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'profile-images'
    and public.is_active_user()
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
      -- Instructor viewing enrolled student's avatar
      or exists (
        select 1
        from public.students st
        join public.enrollments en on en.student_id = st.id
        join public.schedules sc on sc.id = en.schedule_id
        where st.profile_id::text = (storage.foldername(name))[1]
          and sc.instructor_id = public.current_instructor_id()
      )
      -- Student viewing their instructor's avatar
      or exists (
        select 1
        from public.instructors ins
        join public.schedules sc on sc.instructor_id = ins.id
        join public.enrollments en on en.schedule_id = sc.id
        where ins.profile_id::text = (storage.foldername(name))[1]
          and en.student_id = public.current_student_id()
      )
      -- Classmates sharing at least one enrolled schedule
      or exists (
        select 1
        from public.students st
        join public.enrollments en_target on en_target.student_id = st.id
        join public.enrollments en_viewer on en_viewer.schedule_id = en_target.schedule_id
        where st.profile_id::text = (storage.foldername(name))[1]
          and en_viewer.student_id = public.current_student_id()
      )
    )
  );
