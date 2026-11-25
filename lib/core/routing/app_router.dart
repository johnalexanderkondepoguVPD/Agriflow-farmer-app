import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/language_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/home/presentation/main_layout_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/language',
      builder: (context, state) => const LanguageScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) {
        final action = state.uri.queryParameters['action'];
        return MainLayoutScreen(
          initialIndex: 0,
          showNotificationsOnLoad: action == 'notifications',
        );
      },
    ),
    GoRoute(
      path: '/seeds',
      builder: (context, state) {
        final tab = state.uri.queryParameters['tab'] ?? 'browse';
        return MainLayoutScreen(
          initialIndex: 1,
          initialSubTab: tab,
        );
      },
    ),
    GoRoute(
      path: '/crops',
      builder: (context, state) {
        final cropId = state.uri.queryParameters['crop_id'];
        return MainLayoutScreen(
          initialIndex: 2,
          initialCropId: cropId,
        );
      },
    ),
    GoRoute(
      path: '/grain',
      builder: (context, state) => const MainLayoutScreen(initialIndex: 3),
    ),
    GoRoute(
      path: '/account',
      builder: (context, state) {
        final tab = state.uri.queryParameters['tab'];
        return MainLayoutScreen(
          initialIndex: 4,
          initialSubTab: tab,
        );
      },
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const MainLayoutScreen(
        initialIndex: 0,
        showNotificationsOnLoad: true,
      ),
    ),
  ],
);
