import 'user_role.dart';

class StudentDetails {
  final String id;
  final String studentNumber;
  final String course;
  final String yearLevel;
  final String section;

  const StudentDetails({
    required this.id,
    required this.studentNumber,
    required this.course,
    required this.yearLevel,
    required this.section,
  });

  factory StudentDetails.fromMap(Map<String, dynamic> map) {
    return StudentDetails(
      id: map['id'] as String,
      studentNumber: (map['student_number'] as String?) ?? '',
      course: (map['course'] as String?) ?? '',
      yearLevel: (map['year_level'] as String?) ?? '',
      section: (map['section'] as String?) ?? 'A',
    );
  }
}

class InstructorDetails {
  final String id;
  final String employeeNumber;
  final String department;

  const InstructorDetails({
    required this.id,
    required this.employeeNumber,
    required this.department,
  });

  factory InstructorDetails.fromMap(Map<String, dynamic> map) {
    return InstructorDetails(
      id: map['id'] as String,
      employeeNumber: (map['employee_number'] as String?) ?? '',
      department: (map['department'] as String?) ?? '',
    );
  }
}

class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String? institutionalId;
  final UserRole role;
  final String? avatarPath;
  final String? avatarSignedUrl;
  final String accountStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final StudentDetails? studentDetails;
  final InstructorDetails? instructorDetails;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.institutionalId,
    this.avatarPath,
    this.avatarSignedUrl,
    this.createdAt,
    this.updatedAt,
    this.studentDetails,
    this.instructorDetails,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'DS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get subtitle {
    if (studentDetails != null) {
      return '${studentDetails!.course} · ${studentDetails!.studentNumber}';
    }
    if (instructorDetails != null) {
      return '${instructorDetails!.department} · ${instructorDetails!.employeeNumber}';
    }
    return institutionalId != null && institutionalId!.isNotEmpty
        ? '${role.label} · $institutionalId'
        : role.label;
  }

  UserProfile copyWith({
    String? fullName,
    String? avatarPath,
    bool clearAvatar = false,
    String? avatarSignedUrl,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      institutionalId: institutionalId,
      role: role,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      avatarSignedUrl: clearAvatar ? null : (avatarSignedUrl ?? this.avatarSignedUrl),
      accountStatus: accountStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
      studentDetails: studentDetails,
      instructorDetails: instructorDetails,
    );
  }

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    String? signedAvatarUrl,
    StudentDetails? studentDetails,
    InstructorDetails? instructorDetails,
  }) {
    return UserProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? 'DORSU User',
      email: (map['email'] as String?) ?? '',
      institutionalId: map['institutional_id'] as String?,
      role: UserRole.fromString(map['role'] as String?),
      avatarPath: map['avatar_path'] as String?,
      avatarSignedUrl: signedAvatarUrl,
      accountStatus: (map['account_status'] as String?) ?? 'active',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'] as String)
          : null,
      studentDetails: studentDetails,
      instructorDetails: instructorDetails,
    );
  }
}
