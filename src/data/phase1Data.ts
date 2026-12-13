export type PreviewRole = 'student' | 'instructor' | 'admin';

export type MobileScreenId =
  | 'splash'
  | 'login'
  | 'register'
  | 'student-home'
  | 'student-dashboard'
  | 'student-alerts'
  | 'student-profile'
  | 'wifi-verify'
  | 'qr-scan'
  | 'instructor-dashboard'
  | 'admin-dashboard';

export type PlatformMode = 'android' | 'ios';

export interface ClassSession {
  id: string;
  code: string;
  title: string;
  room: string;
  building: string;
  timeRange: string;
  instructor: string;
  enrolledCount: number;
  wifiSsid: string;
  status: 'Present' | 'Late' | 'Upcoming' | 'Absent';
  verifiedVia?: 'Campus Wi-Fi' | 'QR Backup';
  timeIn?: string;
}

export interface CampusAlert {
  id: string;
  category: 'Attendance' | 'General' | 'Academic' | 'Emergency' | 'Class';
  title: string;
  message: string;
  timestamp: string;
  priority: boolean;
  read: boolean;
}

export const SAMPLE_SESSIONS: ClassSession[] = [
  {
    id: 'cs304',
    code: 'CS 304',
    title: 'Mobile Application Development',
    room: 'IT Laboratory 1',
    building: 'ICT Building',
    timeRange: '8:00 AM - 10:00 AM',
    instructor: 'Prof. Marco Santos',
    enrolledCount: 42,
    wifiSsid: 'DORSU-ITLab1',
    status: 'Present',
    verifiedVia: 'Campus Wi-Fi',
    timeIn: '8:02 AM',
  },
  {
    id: 'it312',
    code: 'IT 312',
    title: 'Information Assurance & Security',
    room: 'Room 204',
    building: 'Academic Bldg',
    timeRange: '10:30 AM - 12:00 PM',
    instructor: 'Engr. Clarisse Vega',
    enrolledCount: 38,
    wifiSsid: 'DORSU-Acad2F',
    status: 'Upcoming',
  },
  {
    id: 'cs308',
    code: 'CS 308',
    title: 'Software Engineering II',
    room: 'IT Laboratory 2',
    building: 'ICT Building',
    timeRange: '1:30 PM - 3:00 PM',
    instructor: 'Prof. Marco Santos',
    enrolledCount: 40,
    wifiSsid: 'DORSU-ITLab2',
    status: 'Late',
    verifiedVia: 'QR Backup',
    timeIn: '1:49 PM',
  },
  {
    id: 'ge105',
    code: 'GE 105',
    title: 'Science, Technology & Society',
    room: 'Hall 102',
    building: 'Main Building',
    timeRange: '3:30 PM - 5:00 PM',
    instructor: 'Dr. Elena Ramos',
    enrolledCount: 46,
    wifiSsid: 'DORSU-Main1F',
    status: 'Absent',
  },
];

export const SAMPLE_ALERTS: CampusAlert[] = [
  {
    id: 'a1',
    category: 'Attendance',
    title: 'CS 304 attendance recorded at 8:02 AM',
    message: 'Verified via IT Laboratory 1 access point and registered device token.',
    timestamp: 'Today · 8:02 AM',
    priority: false,
    read: false,
  },
  {
    id: 'a2',
    category: 'General',
    title: 'DORSU Foundation Week Assembly',
    message: 'Morning classes on Friday will hold assembly attendance at the University Gymnasium.',
    timestamp: 'Today · 7:15 AM',
    priority: true,
    read: false,
  },
  {
    id: 'a3',
    category: 'Class',
    title: 'IT 312 Lab Manual Uploaded',
    message: 'Engr. Vega posted Week 6 security audit lab instructions prior to 10:30 AM session.',
    timestamp: 'Yesterday · 4:40 PM',
    priority: false,
    read: true,
  },
];

export const COLOR_TOKENS = [
  {
    name: 'Coral Brand Primary',
    hex: '#FA6423',
    token: 'AppColors.primary',
    role: '10% Accent · Active tabs, primary CTAs, active category tiles',
  },
  {
    name: 'Warm Peach Header Wash',
    hex: '#FDE2D2',
    token: 'AppColors.peachWashTop',
    role: 'Atmospheric top gradient fading seamlessly into the neutral canvas',
  },
  {
    name: 'Emerald Gauge Accent',
    hex: '#22C55E',
    token: 'AppColors.success',
    role: '16-segment attendance arc gauge & verified present states',
  },
  {
    name: 'Soft Canvas Background',
    hex: '#F7F8FA',
    token: 'AppColors.scaffoldBackground',
    role: '60% Neutral Canvas · Main scaffold and scrollable body field',
  },
  {
    name: 'Elevated Card Surface',
    hex: '#FFFFFF',
    token: 'AppColors.surface',
    role: '30% Structural Surfaces · Rounded-2xl cards with 1px subtle border',
  },
  {
    name: 'Ink Charcoal',
    hex: '#14151A',
    token: 'AppColors.textPrimary',
    role: 'High-contrast headings, numeric metrics, and active icons',
  },
];

export const FLUTTER_TREE = [
  {
    path: 'flutter_app/lib/main.dart',
    layer: 'Entrypoint',
    summary: 'Initializes Supabase PKCE client when configured and wraps app in Riverpod ProviderScope.',
  },
  {
    path: 'flutter_app/lib/core/config/supabase_config.dart',
    layer: 'Configuration',
    summary: 'Reads SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via String.fromEnvironment without exposing secrets.',
  },
  {
    path: 'flutter_app/lib/core/services/supabase_auth_service.dart',
    layer: 'Auth Service',
    summary: 'Handles signInWithPassword, student-only registerStudent, password reset, and signOut.',
  },
  {
    path: 'flutter_app/lib/core/services/supabase_database_service.dart',
    layer: 'DB Service',
    summary: 'Fetches trusted profile/role records and RLS-scoped academic, schedule, and announcement data.',
  },
  {
    path: 'flutter_app/lib/core/services/supabase_storage_service.dart',
    layer: 'Storage Service',
    summary: 'Validates JPG/JPEG/PNG/WebP and <= 5MB limit, uploads to profile-images/<uid>/, and signs URLs.',
  },
  {
    path: 'flutter_app/lib/core/widgets/profile_avatar_widget.dart',
    layer: 'Profile UI',
    summary: 'Reusable ProfileAvatar + ProfileImageManagerSheet (Gallery, Camera, Preview, Replace, Remove).',
  },
  {
    path: 'flutter_app/lib/data/repositories/auth_repository.dart',
    layer: 'Repository',
    summary: 'Coordinates Supabase Auth sessions with trusted DB role verification and avatar hydration.',
  },
  {
    path: 'flutter_app/lib/providers/supabase_providers.dart',
    layer: 'Riverpod State',
    summary: 'Provides authStateChangesProvider and CurrentProfileNotifier across all role dashboards.',
  },
  {
    path: 'flutter_app/lib/navigation/app_router.dart',
    layer: 'Navigation',
    summary: 'Role-guarded GoRouter redirecting unauthenticated users and blocking cross-role route access.',
  },
  {
    path: 'flutter_app/supabase/migrations/',
    layer: 'SQL & Security',
    summary: '001_initial_schema.sql (13 tables), 002_rls_policies.sql, and 003_storage_profile_images.sql.',
  },
];

export const SUPABASE_TABLES = [
  { name: 'profiles', fields: 'id (auth.users FK), full_name, email, institutional_id, role, avatar_path, account_status' },
  { name: 'students', fields: 'id, profile_id (FK), student_number, course, year_level, section' },
  { name: 'instructors', fields: 'id, profile_id (FK), employee_number, department' },
  { name: 'classrooms', fields: 'id, room_name, building, capacity' },
  { name: 'wifi_networks', fields: 'id, classroom_id (FK), ssid, bssid, status' },
  { name: 'subjects', fields: 'id, subject_code, subject_name, instructor_id (FK)' },
  { name: 'schedules', fields: 'id, subject_id (FK), classroom_id (FK), instructor_id (FK), start_time, end_time, days_of_week' },
  { name: 'enrollments', fields: 'id, student_id (FK), subject_id (FK), schedule_id (FK)' },
  { name: 'attendance', fields: 'id, student_id (FK), subject_id (FK), schedule_id (FK), classroom_id (FK), session_date, status' },
  { name: 'announcements', fields: 'id, title, message, category, posted_by (FK), schedule_id (FK), is_priority' },
  { name: 'notifications', fields: 'id, profile_id (FK), announcement_id (FK), title, message, is_read' },
  { name: 'devices', fields: 'id, profile_id (FK), device_uuid, platform, fcm_token, is_active' },
  { name: 'network_events', fields: 'id, profile_id (FK), device_id (FK), wifi_network_id (FK), bssid, event_type, verified' },
];
