import 'package:client/models/sessions.dart';
import 'package:client/screens/instances/instance_tables.dart';
import 'package:client/screens/settings/settings.dart';
import 'package:client/screens/about/about.dart';
import 'package:client/screens/sessions/sessions.dart';
import 'package:client/services/sessions/sessions.dart';
import 'package:client/services/settings/settings.dart';
import 'package:client/widgets/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:client/l10n/app_localizations.dart';
import 'package:window_manager/window_manager.dart';
import 'package:client/screens/tasks/task.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

class App extends HookConsumerWidget {
  App({super.key});

  final GoRouter _router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/sessions',
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: "/sessions",
        pageBuilder: (context, state) => const NoTransitionPage<void>(child: SessionsPage()),
      ),
      GoRoute(
        path: "/tasks",
        pageBuilder: (context, state) => const NoTransitionPage<void>(child: TaskPage()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => const NoTransitionPage<void>(child: SettingsPage()),
      ),
      // About 页面
      GoRoute(
        path: '/about',
        pageBuilder: (context, state) => const NoTransitionPage<void>(child: AboutPage()),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state, Widget child) {
          return NoTransitionPage<void>(child: child);
        },
        routes: [
          GoRoute(
            path: "/instances",
            redirect: (context, state) {
              if (lastInstancePage == '/instances/add') {
                return '/instances/list';
              }
              return lastInstancePage;
            },
          ),
          GoRoute(
            path: '/instances/list',
            pageBuilder: (context, state) {
              lastInstancePage = '/instances/list';
              return const NoTransitionPage<void>(child: InstancesPage());
            },
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        windowManager.addListener(_WindowListener(ref));
      });
      return null;
    }, []);

    // 顶层订阅设置, 其他容器里不需要再订阅
    final model = ref.watch(systemSettingProvider);

    return MaterialApp.router(
      title: 'openhare',
      theme: defaultTheme(model.theme),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(model.language),
    );
  }
}

String lastInstancePage = "/instances/list";

class _WindowListener with WindowListener {
  final WidgetRef ref;

  _WindowListener(this.ref);

  @override
  void onWindowClose() async {
    SessionDetailListModel sessions = ref.read(sessionTabProvider);
    for (var session in sessions.sessions) {
      ref.read(sessionsServicesProvider.notifier).saveCode(session.sessionId);
    }
    await windowManager.destroy();
  }
}
