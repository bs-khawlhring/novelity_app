class SupabaseConstants {
  // 🔥 Your Supabase Project URL
  static const String supabaseUrl =
      'https://vgxynleapbgmfstycliu.supabase.co';

  // ✅ FIXED: Use REAL anon public key (JWT format)
  static const String supabaseAnonKey =
      'sb_publishable_ZBrH_SqRd9oxFJXFjqG91Q_IololOEx';

  // ───────── TABLES ─────────
  static const String booksTable = 'books';
  static const String pagesTable = 'pages';
  static const String scenesTable = 'scenes';
  static const String quizzesTable = 'quizzes';
  static const String userProgressTable = 'user_progress';
  static const String profilesTable = 'profiles';
  static const String quizResultsTable = 'quiz_results';

  // ───────── STORAGE ─────────
  static const String avatarsBucket = 'avatars';
  static const String bookCoversBucket = 'book-covers';
  static const String animationsBucket = 'animations';
  static const String audioBucket = 'audio';
}