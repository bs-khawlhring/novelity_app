import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/scanner/presentation/screens/scanner_screen.dart';
import '../../features/reader/presentation/screens/reader_screen.dart';
import '../../features/quiz/presentation/screens/quiz_screen.dart';
import '../../features/quiz/presentation/screens/quiz_result_screen.dart';
import '../../features/progress/presentation/screens/progress_screen.dart';
import '../../features/bookmarks/presentation/screens/bookmarks_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,

    /// 🔐 AUTH GUARD
    redirect: (context, state) {
      final user = Supabase.instance.client.auth.currentUser;
      final isLoggedIn = user != null;

      final loc = state.matchedLocation;

      final isAuthRoute = loc == AppRoutes.login ||
          loc == AppRoutes.register ||
          loc == AppRoutes.splash;

      if (!isLoggedIn && !isAuthRoute) {
        return AppRoutes.login;
      }

      if (isLoggedIn && isAuthRoute && loc != AppRoutes.splash) {
        return AppRoutes.home;
      }

      return null;
    },

    routes: [
      /// 🚀 SPLASH
      _route(AppRoutes.splash, const SplashScreen()),

      /// 🔐 AUTH
      _route(AppRoutes.login, const LoginScreen()),
      _route(AppRoutes.register, const RegisterScreen()),

      /// 🏠 HOME
      _route(AppRoutes.home, const HomeScreen()),

      /// 👤 PROFILE
      _route(AppRoutes.profile, const ProfileScreen()),

      /// 📷 SCANNER
      _route(AppRoutes.scanner, const ScannerScreen()),

      /// 📖 READER
      GoRoute(
        path: '${AppRoutes.reader}/:bookId/:page',
        pageBuilder: (context, state) {
          final bookId = state.pathParameters['bookId'] ?? '';
          final pageStr = state.pathParameters['page'] ?? '1';
          final page = int.tryParse(pageStr) ?? 1;

          return _transitionPage(
            state,
            ReaderScreen(bookId: bookId, initialPage: page),
          );
        },
      ),

      /// 🧠 QUIZ
      GoRoute(
        path: '${AppRoutes.quiz}/:quizId',
        pageBuilder: (context, state) {
          final quizId = state.pathParameters['quizId'] ?? '';
          return _transitionPage(
            state,
            QuizScreen(quizId: quizId),
          );
        },
      ),

      /// 🎯 QUIZ RESULT
      GoRoute(
        path: '${AppRoutes.quiz}/result/:isCorrect',
        pageBuilder: (context, state) {
          final resultStr =
              state.pathParameters['isCorrect'] ?? 'false';
          final isCorrect = resultStr == 'true';

          return _transitionPage(
            state,
            QuizResultScreen(isCorrect: isCorrect),
          );
        },
      ),

      /// 🔖 BOOKMARKS
      _route(AppRoutes.bookmarks, const BookmarksScreen()),

      /// 📊 PROGRESS
      _route(AppRoutes.progress, const ProgressScreen()),
    ],
  );
});

/// 🔥 REUSABLE SIMPLE ROUTE
GoRoute _route(String path, Widget screen) {
  return GoRoute(
    path: path,
    pageBuilder: (context, state) =>
        _transitionPage(state, screen),
  );
}

/// 🎬 SMOOTH TRANSITION
CustomTransitionPage _transitionPage(
    GoRouterState state,
    Widget child,
    ) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
    },
  );
}

/// 📌 ROUTES
class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';

  static const String scanner = '/scanner';
  static const String reader = '/reader';
  static const String quiz = '/quiz';

  static const String progress = '/progress';
  static const String bookmarks = '/bookmarks';
  static const String profile = '/profile';
}