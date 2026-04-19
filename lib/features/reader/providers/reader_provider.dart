import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../shared/models/book_model.dart';

/// ─────────────────────────────────────────────────────────
/// 📘 BookPage params
/// ─────────────────────────────────────────────────────────
class BookPageParams {
  final String bookId;
  final String pageId;

  const BookPageParams({
    required this.bookId,
    required this.pageId,
  });

  @override
  bool operator ==(Object other) =>
      other is BookPageParams &&
          bookId == other.bookId &&
          pageId == other.pageId;

  @override
  int get hashCode => Object.hash(bookId, pageId);
}

/// ─────────────────────────────────────────────────────────
/// 📖 FETCH PAGE + QUIZ
/// ─────────────────────────────────────────────────────────
final bookPageProvider =
FutureProvider.family<BookPage?, BookPageParams>((ref, params) async {
  final response = await Supabase.instance.client
      .from(SupabaseConstants.pagesTable)
      .select('*, quizzes(*)')
      .eq('book_id', params.bookId)
      .eq('id', params.pageId)
      .maybeSingle();

  if (response == null) return null;

  final data = Map<String, dynamic>.from(response as Map);

  final text = data['text']?.toString() ?? '';

  /// 🔥 AUTO ANIMATION
  data['animation_key'] ??= SceneMapper.getAnimationKey(text);

  return BookPage.fromJson(data);
});

/// ─────────────────────────────────────────────────────────
/// 🔊 TTS STATE
/// ─────────────────────────────────────────────────────────
class TtsState {
  final bool isPlaying;
  final int currentWordIndex;
  final double progress;
  final String language;
  final double speechRate;

  const TtsState({
    this.isPlaying = false,
    this.currentWordIndex = 0,
    this.progress = 0.0,
    this.language = 'en-US',
    this.speechRate = 0.5,
  });

  TtsState copyWith({
    bool? isPlaying,
    int? currentWordIndex,
    double? progress,
    String? language,
    double? speechRate,
  }) {
    return TtsState(
      isPlaying: isPlaying ?? this.isPlaying,
      currentWordIndex: currentWordIndex ?? this.currentWordIndex,
      progress: progress ?? this.progress,
      language: language ?? this.language,
      speechRate: speechRate ?? this.speechRate,
    );
  }
}

/// ─────────────────────────────────────────────────────────
/// 🔊 TTS NOTIFIER
/// ─────────────────────────────────────────────────────────
class TtsNotifier extends StateNotifier<TtsState> {
  final FlutterTts _tts = FlutterTts();
  List<String> _words = [];

  TtsNotifier() : super(const TtsState()) {
    _setup();
  }

  void _setup() {
    _tts.setProgressHandler((text, start, end, word) {
      final idx = _words.indexOf(word);

      final progress =
      _words.isEmpty ? 0.0 : (idx / _words.length).clamp(0.0, 1.0);

      state = state.copyWith(
        currentWordIndex:
        idx >= 0 ? idx : state.currentWordIndex,
        progress: progress,
      );
    });

    _tts.setCompletionHandler(() {
      state = state.copyWith(
        isPlaying: false,
        currentWordIndex: 0,
        progress: 0,
      );
    });

    _tts.setCancelHandler(() {
      state = state.copyWith(isPlaying: false);
    });
  }

  Future<void> speak(String text) async {
    if (text.isEmpty) return;

    _words = text.split(' ');

    await _tts.setLanguage(state.language);
    await _tts.setSpeechRate(state.speechRate);
    await _tts.speak(text);

    state = state.copyWith(isPlaying: true);
  }

  Future<void> stop() async {
    await _tts.stop();

    state = state.copyWith(
      isPlaying: false,
      currentWordIndex: 0,
      progress: 0,
    );
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}

final ttsProvider =
StateNotifierProvider<TtsNotifier, TtsState>((ref) {
  return TtsNotifier();
});

/// ─────────────────────────────────────────────────────────
/// 💾 SAVE PROGRESS + 🔥 STREAK
/// ─────────────────────────────────────────────────────────
Future<void> saveProgress({
  required String bookId,
  required int pageNumber,
}) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return;

  try {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    final res = await Supabase.instance.client
        .from(SupabaseConstants.userProgressTable)
        .select()
        .eq('user_id', user.id)
        .eq('book_id', bookId)
        .maybeSingle();

    int streak = 1;

    if (res != null && res['last_read_date'] != null) {
      final lastDate =
      DateTime.tryParse(res['last_read_date'].toString());

      if (lastDate != null) {
        if (lastDate.day == yesterday.day) {
          streak = (res['streak_count'] ?? 0) + 1;
        } else if (lastDate.day == today.day) {
          streak = res['streak_count'] ?? 1;
        }
      }
    }

    await Supabase.instance.client
        .from(SupabaseConstants.userProgressTable)
        .upsert({
      'user_id': user.id,
      'book_id': bookId,
      'current_page': pageNumber,
      'last_read_at': today.toIso8601String(),
      'last_read_date': today.toIso8601String(),
      'streak_count': streak,
    }, onConflict: 'user_id,book_id');
  } catch (e) {
    debugPrint('Save progress error: $e');
  }
}

/// ─────────────────────────────────────────────────────────
/// 🔖 SAVE BOOKMARK
/// ─────────────────────────────────────────────────────────
Future<void> saveBookmark({
  required String bookId,
  required int pageNumber,
}) async {
  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return;

  try {
    await Supabase.instance.client
        .from('bookmarks')
        .insert({
      'user_id': userId,
      'book_id': bookId,
      'page_number': pageNumber,
      'created_at': DateTime.now().toIso8601String(),
    });
  } catch (e) {
    debugPrint('Bookmark error: $e');
  }
}