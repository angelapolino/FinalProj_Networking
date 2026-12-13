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
-- Only authenticated users can upload, replace, or delete inside their own folder.
create policy "profile_images_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "profile_images_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "profile_images_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Read policy: Owner, Admins, Instructors of enrolled students, or Students viewing their Instructors.
-- Flutter app calls createSignedUrl() so unauthenticated public access is blocked.
create policy "profile_images_select_authorized"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'profile-images'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
      or exists (
        select 1
        from public.students st
        join public.enrollments en on en.student_id = st.id
        join public.schedules sc on sc.id = en.schedule_id
        where st.profile_id::text = (storage.foldername(name))[1]
          and sc.instructor_id = public.current_instructor_id()
      )
      or exists (
        select 1
        from public.instructors ins
        join public.schedules sc on sc.instructor_id = ins.id
        join public.enrollments en on en.schedule_id = sc.id
        where ins.profile_id::text = (storage.foldername(name))[1]
          and en.student_id = public.current_student_id()
      )
    )
  );
