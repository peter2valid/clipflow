import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Very basic splash/home screen to verify routing works.
import '../../features/projects/presentation/home_screen.dart';
import '../../features/import_video/presentation/import_video_screen.dart';
import '../../features/split_engine/presentation/split_settings_screen.dart';
import '../../features/split_engine/presentation/processing_screen.dart';
import '../../features/projects/presentation/project_dashboard_screen.dart';
import '../../features/clips/presentation/clip_detail_screen.dart';
import '../../features/sharing/presentation/analytics_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/import',
        name: 'import-video',
        builder: (context, state) => const ImportVideoScreen(),
      ),
      GoRoute(
        path: '/split-settings/:projectId',
        name: 'split-settings',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId']!;
          return SplitSettingsScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/processing/:projectId',
        name: 'processing',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId']!;
          final settings = state.extra as Map<String, dynamic>? ?? {
            'mode': 'count',
            'value': 5,
          };
          return ProcessingScreen(projectId: projectId, splitSettings: settings);
        },
      ),
      GoRoute(
        path: '/dashboard/:projectId',
        name: 'dashboard',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId']!;
          return ProjectDashboardScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/clip-detail/:clipId',
        name: 'clip-detail',
        builder: (context, state) {
          final clipId = state.pathParameters['clipId']!;
          return ClipDetailScreen(clipId: clipId);
        },
      ),
      GoRoute(
        path: '/analytics',
        name: 'analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
    ],
  );
});
