import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/user_profile.dart';

class SupabaseDatabaseService {
  final SupabaseClient _client;

  SupabaseDatabaseService(this._client);

  Future<UserProfile?> fetchUserProfile(String userId) async {
    final profileRow = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (profileRow == null) return null;

    StudentDetails? studentDetails;
    InstructorDetails? instructorDetails;

    final role = (profileRow['role'] as String?) ?? 'student';
    if (role == 'student') {
      final studentRow = await _client
          .from('students')
          .select()
          .eq('profile_id', userId)
          .maybeSingle();
      if (studentRow != null) {
        studentDetails = StudentDetails.fromMap(studentRow);
      }
    } else if (role == 'instructor') {
      final instructorRow = await _client
          .from('instructors')
          .select()
          .eq('profile_id', userId)
          .maybeSingle();
      if (instructorRow != null) {
        instructorDetails = InstructorDetails.fromMap(instructorRow);
      }
    }

    return UserProfile.fromMap(
      profileRow,
      studentDetails: studentDetails,
      instructorDetails: instructorDetails,
    );
  }

  Future<void> updateProfileAvatarPath({
    required String userId,
    required String? avatarPath,
  }) async {
    await _client.from('profiles').update({
      'avatar_path': avatarPath,
      'avatar_updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', userId);
  }

  Future<void> updateFullName({
    required String userId,
    required String fullName,
  }) async {
    await _client.from('profiles').update({
      'full_name': fullName.trim(),
    }).eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> fetchStudentSchedules() async {
    final rows = await _client
        .from('schedules')
        .select('id, start_time, end_time, days_of_week, subjects(subject_code, subject_name), classrooms(room_name, building)')
        .order('start_time');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchMyAttendance() async {
    final rows = await _client
        .from('attendance')
        .select('id, session_date, time_in, status, verification_method, subjects(subject_code, subject_name), classrooms(room_name)')
        .order('session_date', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchAnnouncements() async {
    final rows = await _client
        .from('announcements')
        .select('id, title, message, category, is_priority, target_audience, date_posted')
        .order('date_posted', ascending: false)
        .limit(20);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchNotifications(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('profile_id', userId)
        .order('created_at', ascending: false)
        .limit(30);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Admin directory preview (enforced by RLS `is_admin()` policy)
  Future<List<UserProfile>> fetchManagedProfiles({int limit = 25}) async {
    final rows = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows)
        .map((row) => UserProfile.fromMap(row))
        .toList();
  }
}
