import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/config/supabase_config.dart';
import '../features/administrator/presentation/admin_dashboard_screen.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/register_screen.dart';
import '../features/authentication/presentation/splash_screen.dart';
import '../features/instructor/presentation/instructor_dashboard_screen.dart';
import '../features/student/presentation/student_dashboard_screen.dart';
import '../providers/supabase_providers.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final profileState = ref.watch(currentUserProfileProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.matchedLocation;

      // Always let splash run initial check when Supabase isn't configured yet
      if (!SupabaseConfig.isConfigured) {
        return null;
      }

      if (profileState.isLoading) {
        return null;
      }

      final profile = profileState.valueOrNull;
      final isAuthRoute = loc == '/login' || loc == '/register' || loc == '/splash';

      if (profile == null) {
        if (loc == '/splash') return null;
        return isAuthRoute ? null : '/login';
      }

      // Authenticated: enforce trusted DB role route boundaries
      final allowedHome = profile.role.homeRoute;
      if (isAuthRoute) {
        return allowedHome;
      }

      if ((loc.startsWith('/student') && allowedHome != '/student') ||
          (loc.startsWith('/instructor') && allowedHome != '/instructor') ||
          (loc.startsWith('/admin') && allowedHome != '/admin')) {
        return allowedHome;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const StudentDashboardScreen(),
      ),
      GoRoute(
        path: '/instructor',
        builder: (context, state) => const InstructorDashboardScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
    ],
  );
});
