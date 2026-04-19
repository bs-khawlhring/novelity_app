import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProgressData {
  final int pagesRead;
  final int quizzesDone;
  final int correctAnswers;
  final int totalAnswers;
  final int booksStarted;
  final Map<String, bool> streak;

  ProgressData({
    required this.pagesRead,
    required this.quizzesDone,
    required this.correctAnswers,
    required this.totalAnswers,
    required this.booksStarted,
    required this.streak,
  });

  double get accuracy =>
      totalAnswers == 0 ? 0 : (correctAnswers / totalAnswers) * 100;
}

final progressProvider = FutureProvider<ProgressData>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;

  /// 🔐 NO USER → RETURN EMPTY
  if (user == null) {
    return ProgressData(
      pagesRead: 0,
      quizzesDone: 0,
      correctAnswers: 0,
      totalAnswers: 0,
      booksStarted: 0,
      streak: {},
    );
  }

  final supabase = Supabase.instance.client;

  /// 📚 USER PROGRESS (SAFE)
  final progressResponse = await supabase
      .from('user_progress')
      .select()
      .eq('user_id', user.id);

  /// 🧠 QUIZ RESULTS (SAFE)
  final quizResponse = await supabase
      .from('quiz_results')
      .select()
      .eq('user_id', user.id);

  /// ✅ FORCE LIST SAFETY
  final List progress =
  (progressResponse is List) ? progressResponse : [];

  final List quizzes =
  (quizResponse is List) ? quizResponse : [];

  /// 📊 CALCULATIONS
  int pagesRead = 0;
  int booksStarted = progress.length;

  for (var p in progress) {
    final page = p['current_page'];

    /// ✅ SAFE INT PARSE
    if (page is int) {
      pagesRead += page;
    } else if (page is num) {
      pagesRead += page.toInt();
    } else if (page is String) {
      pagesRead += int.tryParse(page) ?? 0;
    }
  }

  int totalAnswers = quizzes.length;

  int correctAnswers = quizzes.where((q) {
    final val = q['correct'];
    return val == true || val == 1;
  }).length;

  /// 🔥 STREAK (last 7 days)
  final Map<String, bool> streak = {};
  final now = DateTime.now();

  for (int i = 0; i < 7; i++) {
    final day = now.subtract(Duration(days: i));
    final key = "${day.year}-${day.month}-${day.day}";

    final didRead = progress.any((p) {
      final rawDate = p['last_read_at'];

      if (rawDate == null) return false;

      final date = DateTime.tryParse(rawDate.toString());
      if (date == null) return false;

      return date.year == day.year &&
          date.month == day.month &&
          date.day == day.day;
    });

    streak[key] = didRead;
  }

  return ProgressData(
    pagesRead: pagesRead,
    quizzesDone: totalAnswers,
    correctAnswers: correctAnswers,
    totalAnswers: totalAnswers,
    booksStarted: booksStarted,
    streak: streak,
  );
});