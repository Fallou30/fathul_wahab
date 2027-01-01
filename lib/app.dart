import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data.dart';
import 'l10n/app_localizations.dart';
import 'l10n/wolof_fallback.dart';
import 'ui/auth_screens.dart';
import 'ui/shell.dart';
import 'ui/update_banner.dart';
import 'ui/welcome_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(userIdProvider, (_, __) => refresh.value++);
  ref.listen(profileProvider, (_, __) => refresh.value++);

  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final signedIn = db.auth.currentSession != null;
      final public = const ['/welcome', '/login', '/signup', '/forgot'].contains(path);
      if (!signedIn) return public ? null : '/welcome';
      // Pendant la réinitialisation, on laisse finir le changement de mot de passe.
      if (path == '/forgot') return null;
      final accepted = ref.read(profileProvider).valueOrNull?.accepted ?? false;
      if (!accepted) return path == '/status' ? null : '/status';
      if (db.auth.currentUser?.userMetadata?['password_pending'] == true) {
        return path == '/password' ? null : '/password';
      }
      return public || path == '/status' ? '/' : null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/', builder: (_, __) => const Shell()),
      GoRoute(path: '/login', builder: (_, __) => const AuthScreen(key: ValueKey('in'), signUp: false)),
      GoRoute(path: '/signup', builder: (_, __) => const AuthScreen(key: ValueKey('up'), signUp: true)),
      GoRoute(path: '/forgot', builder: (_, __) => const ForgotScreen()),
      GoRoute(path: '/password', builder: (_, __) => const PasswordScreen()),
      GoRoute(path: '/status', builder: (_, __) => const StatusScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class App extends ConsumerWidget {
  const App({super.key});

  ThemeData theme(Brightness brightness) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF14532D), brightness: brightness),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'Fathoul Wahab',
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
              textScaler: TextScaler.linear(media.textScaler.scale(1) * settings.scale)),
          child: UpdateBanner(child: child!),
        );
      },
      routerConfig: ref.watch(routerProvider),
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        ...wolofFallbackDelegates,
        ...AppLocalizations.localizationsDelegates,
      ],
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: settings.theme,
    );
  }
}
