import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:novelity_app/main.dart';
import 'package:novelity_app/core/constants/supabase_constants.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    /// 🔥 INIT SUPABASE FOR TEST
    await Supabase.initialize(
      url: SupabaseConstants.supabaseUrl,
      anonKey: SupabaseConstants.supabaseAnonKey,
    );
  });

  testWidgets('App loads without crashing', (WidgetTester tester) async {
    /// ✅ BUILD APP
    await tester.pumpWidget(
      const ProviderScope(
        child: NovelityApp(),
      ),
    );

    /// Wait for frames
    await tester.pumpAndSettle();

    /// ✅ BASIC CHECK
    expect(find.byType(ProviderScope), findsOneWidget);
  });

  testWidgets('Login screen appears if not authenticated',
          (WidgetTester tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: NovelityApp(),
          ),
        );

        await tester.pumpAndSettle();

        /// 🔐 Check login UI
        expect(find.textContaining('Login'), findsWidgets);
      });
}