import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:dorsu_smartconnect/core/services/supabase_storage_service.dart';
import 'package:dorsu_smartconnect/data/models/user_profile.dart';
import 'package:dorsu_smartconnect/data/models/user_role.dart';

void main() {
  group('UserRole parsing and route mapping', () {
    test('defaults unknown role strings safely to student', () {
      expect(UserRole.fromString(null), UserRole.student);
      expect(UserRole.fromString('superadmin'), UserRole.student);
      expect(UserRole.fromString('instructor'), UserRole.instructor);
      expect(UserRole.fromString('admin'), UserRole.admin);
    });

    test('maps roles to expected home routes', () {
      expect(UserRole.student.homeRoute, '/student');
      expect(UserRole.instructor.homeRoute, '/instructor');
      expect(UserRole.admin.homeRoute, '/admin');
    });
  });

  group('ProfileImageValidator', () {
    // Minimal PNG magic header
    final validPngHeader = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D,
    ]);

    test('accepts valid PNG under 5MB', () {
      final ext = ProfileImageValidator.validate(
        fileName: 'avatar.png',
        bytes: validPngHeader,
      );
      expect(ext, 'png');
    });

    test('rejects unsupported file extensions such as PDF or SVG', () {
      expect(
        () => ProfileImageValidator.validate(
          fileName: 'document.pdf',
          bytes: validPngHeader,
        ),
        throwsA(isA<ProfileImageValidationException>()),
      );
    });

    test('rejects files larger than 5MB', () {
      final oversized = Uint8List(5 * 1024 * 1024 + 1);
      oversized.setRange(0, validPngHeader.length, validPngHeader);
      expect(
        () => ProfileImageValidator.validate(
          fileName: 'large.png',
          bytes: oversized,
        ),
        throwsA(isA<ProfileImageValidationException>()),
      );
    });

    test('rejects spoofed extension with mismatched magic bytes', () {
      final fakeText = Uint8List.fromList('not an image'.codeUnits);
      expect(
        () => ProfileImageValidator.validate(
          fileName: 'spoof.jpg',
          bytes: fakeText,
        ),
        throwsA(isA<ProfileImageValidationException>()),
      );
    });
  });

  group('UserProfile hydration', () {
    test('computes initials and student subtitle accurately', () {
      final profile = UserProfile.fromMap(
        {
          'id': '11111111-1111-1111-1111-111111111111',
          'full_name': 'Juan Dela Cruz',
          'email': 'juan@dorsu.edu.ph',
          'role': 'student',
          'account_status': 'active',
        },
        studentDetails: const StudentDetails(
          id: '22222222-2222-2222-2222-222222222222',
          studentNumber: '2024-01482',
          course: 'BS Information Technology',
          yearLevel: '3rd Year',
          section: 'A',
        ),
      );

      expect(profile.initials, 'JC');
      expect(profile.subtitle, 'BS Information Technology · 2024-01482');
    });
  });
}
