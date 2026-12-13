enum UserRole {
  student,
  instructor,
  admin;

  String get label {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.instructor:
        return 'Instructor';
      case UserRole.admin:
        return 'Administrator';
    }
  }

  String get dbValue => name;

  String get homeRoute {
    switch (this) {
      case UserRole.student:
        return '/student';
      case UserRole.instructor:
        return '/instructor';
      case UserRole.admin:
        return '/admin';
    }
  }

  static UserRole fromString(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'instructor':
        return UserRole.instructor;
      case 'admin':
        return UserRole.admin;
      case 'student':
      default:
        return UserRole.student;
    }
  }
}
