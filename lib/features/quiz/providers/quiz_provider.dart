import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../shared/models/book_model.dart';
import '../../profile/providers/xp_provider.dart'; // ✅ XP

/// ✅ FETCH QUIZ
final quizProvider = FutureProvider.family<Quiz?, String>((ref, quizId) async {
  final response = await Supabase.instance.client
      .from(SupabaseConstants.quizzesTable)
      .select()
      .eq('id', quizId)
      .maybeSingle();

  if (response == null) return null;

  return Quiz.fromJson(response);
});

/// ✅ SELECTED ANSWER
final selectedAnswerProvider = StateProvider<int?>((ref) => null);

/// ✅ SCORE TRACKER
final quizScoreProvider =
StateNotifierProvider<QuizScoreNotifier, int>(
      (ref) => QuizScoreNotifier(),
);

class QuizScoreNotifier extends StateNotifier<int> {
  QuizScoreNotifier() : super(0);

  void increment() => state++;
  void reset() => state = 0;
}

/// ✅ SUBMIT ANSWER (FULL FIXED VERSION)
Future<bool> submitQuizAnswer({
  required WidgetRef ref,
  required Quiz quiz,
}) async {
  final selected = ref.read(selectedAnswerProvider);

  if (selected == null) return false;

  final isCorrect = selected == quiz.correctIndex;

  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return isCorrect;

  final supabase = Supabase.instance.client;

  try {
    /// 🔥 1. SAVE QUIZ RESULT
    await supabase.from(SupabaseConstants.quizResultsTable).insert({
      'user_id': userId,
      'quiz_id': quiz.id,
      'correct': isCorrect,
      'answered_at': DateTime.now().toIso8601String(),
    });

    /// 🔥 2. GET EXISTING PROGRESS
    final existing = await supabase
        .from(SupabaseConstants.userProgressTable)
        .select()
        .eq('user_id', userId)
        .eq('book_id', quiz.pageId) // ⚠️ adjust if needed
        .maybeSingle();

    int quizzesCompleted = 0;
    int correctAnswers = 0;

    if (existing != null) {
      quizzesCompleted = (existing['quizzes_completed'] ?? 0) as int;
      correctAnswers = (existing['correct_answers'] ?? 0) as int;
    }

    /// 🔥 3. UPDATE PROGRESS (ACCUMULATE, NOT OVERWRITE)
    await supabase.from(SupabaseConstants.userProgressTable).upsert({
      'user_id': userId,
      'book_id': quiz.pageId,
      'quizzes_completed': quizzesCompleted + 1,
      'correct_answers': correctAnswers + (isCorrect ? 1 : 0),
      'last_read_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,book_id');

    /// 🔥 4. UPDATE LOCAL SCORE
    if (isCorrect) {
      ref.read(quizScoreProvider.notifier).increment();
    }

    /// 🔥 5. ADD XP
    await addXP(isCorrect ? 10 : 2); // 🎯 reward system

    /// 🔥 6. RESET SELECTION
    ref.read(selectedAnswerProvider.notifier).state = null;

    return isCorrect;
  } catch (e) {
    debugPrint('Quiz submit error: $e');
    return isCorrect;
  }
}
