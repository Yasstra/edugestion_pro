import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase/supabase_config.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/password_recovery_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/setup/presentation/setup_page.dart';
import '../../features/students/presentation/students_page.dart';
import '../../features/attendance/presentation/attendance_page.dart';
import '../../features/lesson_plans/presentation/lesson_plans_page.dart';
import '../../features/assessments/presentation/assessments_page.dart';
import '../../features/assessments/presentation/import_resultats_page.dart';
import '../../features/library/presentation/library_page.dart';
import '../../features/more/presentation/more_page.dart';
import '../../features/settings/presentation/settings_page.dart';

const String kLoginPath = '/login';
const String kSetupPath = '/setup';
const String kResetPasswordPath = '/reset-password';
const String kShellPath = '/';
const String kStudentsPath = '/students';
const String kAttendancePath = '/attendance';
const String kLessonPlansPath = '/lesson-plans';
const String kAssessmentsPath = '/assessments';
const String kLibraryPath = '/library';
const String kMorePath = '/more';
const String kSettingsPath = '/settings';
const String kImportResultatsPath = '/import-resultats';

final GoRouter appRouter = GoRouter(
  observers: [],
  redirect: (context, state) async {
    if (!SupabaseConfig.isConfigured) return null;

    final client = Supabase.instance.client;
    final session = client.auth.currentSession;
    final loggingIn = state.matchedLocation == kLoginPath;
    final settingUp = state.matchedLocation == kSetupPath;
    final resettingPassword = state.matchedLocation == kResetPasswordPath;

    if (session == null) {
      return loggingIn || resettingPassword ? null : kLoginPath;
    }

    bool hasSchool;
    try {
      final profile = await client
          .from('profiles')
          .select('school_id')
          .eq('id', session.user.id)
          .maybeSingle();
      hasSchool = profile?['school_id'] != null;
    } catch (_) {
      return null;
    }

    if (!hasSchool) {
      return settingUp || resettingPassword ? null : kSetupPath;
    }
    if (loggingIn || settingUp) return kShellPath;
    return null;
  },
  routes: [
    GoRoute(path: kLoginPath, builder: (context, state) => const LoginPage()),
    GoRoute(path: kSetupPath, builder: (context, state) => const SetupPage()),
    GoRoute(
      path: kResetPasswordPath,
      builder: (context, state) => const PasswordRecoveryPage(),
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: kShellPath,
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: kStudentsPath,
          builder: (context, state) => const StudentsPage(),
        ),
        GoRoute(
          path: kAttendancePath,
          builder: (context, state) => const AttendancePage(),
        ),
        GoRoute(
          path: kLessonPlansPath,
          builder: (context, state) => const LessonPlansPage(),
        ),
        GoRoute(
          path: kAssessmentsPath,
          builder: (context, state) => const AssessmentsPage(),
        ),
        GoRoute(
          path: kLibraryPath,
          builder: (context, state) => const LibraryPage(),
        ),
        GoRoute(path: kMorePath, builder: (context, state) => const MorePage()),
        GoRoute(
          path: kSettingsPath,
          builder: (context, state) => const SettingsPage(),
        ),
        GoRoute(
          path: kImportResultatsPath,
          builder: (context, state) => const ImportResultatsPage(),
        ),
      ],
    ),
  ],
);
