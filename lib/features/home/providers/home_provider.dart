import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/book_model.dart';
import '../../../core/constants/supabase_constants.dart';

/// 📚 FETCH ALL BOOKS (SAFE + STABLE)
final booksProvider = FutureProvider<List<Book>>((ref) async {
  try {
    final response = await Supabase.instance.client
        .from(SupabaseConstants.booksTable)
        .select()
        .order('created_at', ascending: false);

    return response
        .map((json) =>
        Book.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  } catch (e) {
    if (kDebugMode) {
      debugPrint("Books fetch error: $e");
    }
    return [];
  }
});

/// 📊 FETCH USER PROGRESS (SAFE VERSION)
final userProgressListProvider =
FutureProvider<List<UserProgress>>((ref) async {
  try {
    final user = Supabase.instance.client.auth.currentUser;

    /// ✅ SAFETY CHECK
    if (user == null || user.id.isEmpty || user.id == r'\1') {
      if (kDebugMode) {
        debugPrint("INVALID USER ID: ${user?.id}");
      }
      return [];
    }

    final response = await Supabase.instance.client
        .from(SupabaseConstants.userProgressTable)
        .select()
        .eq('user_id', user.id)
        .order('last_read_at', ascending: false)
        .limit(5);

    return response
        .map((json) => UserProgress.fromJson(
        Map<String, dynamic>.from(json)))
        .toList();
  } catch (e) {
    if (kDebugMode) {
      debugPrint("Progress fetch error: $e");
    }
    return [];
  }
});
