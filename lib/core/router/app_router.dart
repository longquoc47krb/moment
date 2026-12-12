import 'package:go_router/go_router.dart';

import '../../features/calendar/calendar_page.dart';
import '../../features/countdown/countdown_detail_page.dart';
import '../../features/countdown/countdown_form_page.dart';
import '../../features/countdown/countdown_list_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/onboarding/onboarding_page.dart';
import '../../features/reminders/reminder_form_page.dart';
import '../../features/reminders/reminder_list_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/shell/main_shell.dart';
import '../../features/widgets/widget_gallery_page.dart';
import '../../features/splash/splash_page.dart';
import '../../features/tasks/task_detail_page.dart';
import '../../features/tasks/task_form_page.dart';
import '../../features/tasks/task_list_page.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const dashboard = '/dashboard';
  static const tasks = '/tasks';
  static const calendar = '/calendar';
  static const countdown = '/countdown';
  static const settings = '/settings';
  static const reminders = '/reminders';
}

DateTime? _dateParam(GoRouterState s) =>
    DateTime.tryParse(s.uri.queryParameters['date'] ?? '');

int _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? -1;

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: Routes.splash,
    // A `moment://` widget link is handled in main.dart; never show it as a route.
    redirect: (_, state) => state.uri.scheme == 'moment' ? Routes.dashboard : null,
    routes: [
      GoRoute(path: '/widgets', builder: (_, _) => const WidgetGalleryPage()),
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, _) => const OnboardingPage(),
      ),

      // Countdown ("new" must be declared before ":id").
      GoRoute(
        path: '/countdown/new',
        builder: (_, s) => CountdownFormPage(initialDate: _dateParam(s)),
      ),
      GoRoute(
        path: '/countdown/:id',
        builder: (_, s) => CountdownDetailPage(id: _id(s)),
      ),
      GoRoute(
        path: '/countdown/:id/edit',
        builder: (_, s) => CountdownFormPage(id: _id(s)),
      ),

      // Tasks
      GoRoute(
        path: '/tasks/new',
        builder: (_, s) => TaskFormPage(initialDate: _dateParam(s)),
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (_, s) => TaskDetailPage(id: _id(s)),
      ),
      GoRoute(
        path: '/tasks/:id/edit',
        builder: (_, s) => TaskFormPage(id: _id(s)),
      ),

      // Reminders (reachable from Dashboard and Calendar).
      GoRoute(
        path: Routes.reminders,
        builder: (_, _) => const ReminderListPage(),
      ),
      GoRoute(
        path: '/reminders/new',
        builder: (_, s) => ReminderFormPage(initialDate: _dateParam(s)),
      ),
      GoRoute(
        path: '/reminders/:id/edit',
        builder: (_, s) => ReminderFormPage(id: _id(s)),
      ),

      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (_, _) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.tasks,
                builder: (_, _) => const TaskListPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.calendar,
                builder: (_, _) => const CalendarPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.countdown,
                builder: (_, _) => const CountdownListPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (_, _) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
