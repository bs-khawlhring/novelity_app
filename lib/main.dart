import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/supabase_constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// 🔥 GLOBAL ERROR HANDLING
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  try {
    /// 🔥 SUPABASE INIT (SAFE)
    await Supabase.initialize(
      url: SupabaseConstants.supabaseUrl,
      anonKey: SupabaseConstants.supabaseAnonKey,
      debug: true,
    );
  } catch (e) {
    debugPrint("Supabase init error: $e");
  }

  runApp(
    const ProviderScope(
      child: NovelityApp(),
    ),
  );
}

class NovelityApp extends ConsumerWidget {
  const NovelityApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Novelity',

      /// 🚫 REMOVE DEBUG BANNER
      debugShowCheckedModeBanner: false,

      /// 🎨 THEMES
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,

      /// 🔗 ROUTER
      routerConfig: router,

      /// 🔥 GLOBAL LOADING COLOR
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.0),
          ),
          child: child ?? const SizedBox(),
        );
      },
    );
  }
}
