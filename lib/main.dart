import 'dart:async';

import 'core/glass/liquid_glass_layer.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/notifications/background.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/notification_sync.dart';
import 'core/router/app_router.dart';
import 'core/widgets_sync/widget_sync.dart';
import 'core/settings/settings_providers.dart';
import 'core/theme/app_theme.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fire and forget: glass falls back to a plain blur until the shader is ready.
  unawaited(LiquidGlassProgram.load());
  await initializeDateFormatting('vi');
  final prefs = await SharedPreferences.getInstance();
  try {
    await bootstrapNotifications();
  } catch (e, st) {
    // The app stays usable without notifications; Settings shows the state.
    debugPrint('Notification bootstrap failed: $e\n$st');
  }
  try {
    await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
  } catch (e) {
    debugPrint('Widget callback registration failed: $e');
  }
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const MomentApp(),
    ),
  );
}

class MomentApp extends ConsumerStatefulWidget {
  const MomentApp({super.key});

  @override
  ConsumerState<MomentApp> createState() => _MomentAppState();
}

class _MomentAppState extends ConsumerState<MomentApp>
    with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    completeFromNotification = (payload) =>
        completeEntityFromPayload(ref.read(databaseProvider), payload);
    final service = LocalNotificationService.instance;
    service.onRoute = _openRoute;
    _router.routerDelegate.addListener(_openLaunchRoute);
    _listenToWidgetTaps();
  }

  StreamSubscription<Uri?>? _widgetTaps;

  Future<void> _listenToWidgetTaps() async {
    try {
      final initial = await HomeWidget.initiallyLaunchedFromHomeWidget();
      final route = routeFromWidgetUri(initial);
      if (route != null) {
        LocalNotificationService.instance.launchRoute = route;
      }
      _widgetTaps = HomeWidget.widgetClicked.listen((uri) {
        final r = routeFromWidgetUri(uri);
        if (r != null) _openRoute(r);
      }, onError: (Object _) {});
    } catch (e) {
      debugPrint('Widget tap listener unavailable: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetTaps?.cancel();
    _router.routerDelegate.removeListener(_openLaunchRoute);
    LocalNotificationService.instance.onRoute = null;
    super.dispose();
  }

  static const _tabRoutes = {'/calendar', '/tasks', '/dashboard', '/countdown'};

  void _openRoute(String route) =>
      _tabRoutes.contains(route) ? _router.go(route) : _router.push(route);

  /// A notification that cold-started the app is opened once the splash has
  /// handed over to the dashboard.
  void _openLaunchRoute() {
    final service = LocalNotificationService.instance;
    final route = service.launchRoute;
    if (route == null) return;
    final path = _router.routerDelegate.currentConfiguration.uri.path;
    if (path.startsWith(Routes.dashboard)) {
      service.launchRoute = null;
      _openRoute(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A background isolate (notification action) may have written to the
    // database; re-query and roll the notification plan forward.
    ref.invalidate(remindersProvider);
    ref.invalidate(tasksProvider);
    ref.invalidate(countdownsProvider);
    ref.invalidate(calendarEventsProvider);
    ref.invalidate(notificationPermissionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationSyncProvider);
    ref.watch(widgetSyncProvider);
    return MaterialApp.router(
      title: 'Moment',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
