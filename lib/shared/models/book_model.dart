class Book {
  final String id;
  final String title;
  final String author;
  final String? description;
  final String? coverUrl;
  final String? qrCode;
  final int totalPages;
  final String language;

  /// 🔥 NEW (for filtering)
  final List<String> genres;

  /// existing tags (optional keep)
  final List<String> tags;

  /// 🔥 NEW (who created it)
  final String? createdBy;

  final DateTime? createdAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    this.description,
    this.coverUrl,
    this.qrCode,
    this.totalPages = 0,
    this.language = 'en',
    this.genres = const [],
    this.tags = const [],
    this.createdBy,
    this.createdAt,
  });

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json['id']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    author: json['author']?.toString() ?? '',
    description: json['description']?.toString(),
    coverUrl: json['cover_url']?.toString(),
    qrCode: json['qr_code']?.toString(),
    totalPages: (json['total_pages'] as num?)?.toInt() ?? 0,
    language: json['language']?.toString() ?? 'en',

    /// 🔥 NEW
    genres: (json['genres'] as List?)
        ?.map((e) => e.toString())
        .toList() ??
        [],

    tags: (json['tags'] as List?)
        ?.map((e) => e.toString())
        .toList() ??
        [],

    /// 🔥 NEW
    createdBy: json['created_by']?.toString(),

    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null,
  );
}

/// 📄 BOOK PAGE
class BookPage {
  final String id;
  final String bookId;
  final int pageNumber;
  final String text;
  final String? sceneType;
  final String? animationKey;
  final String? audioUrl;
  final List<Quiz> quizzes;

  const BookPage({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    required this.text,
    this.sceneType,
    this.animationKey,
    this.audioUrl,
    this.quizzes = const [],
  });

  factory BookPage.fromJson(Map<String, dynamic> json) {
    final quizList = (json['quizzes'] as List?)
        ?.map((q) => Quiz.fromJson(q as Map<String, dynamic>))
        .toList() ??
        [];

    return BookPage(
      id: json['id']?.toString() ?? '',
      bookId: json['book_id']?.toString() ?? '',
      pageNumber: (json['page_number'] as num?)?.toInt() ?? 0,
      text: json['text']?.toString() ?? '',
      sceneType: json['scene_type']?.toString(),
      animationKey: json['animation_key']?.toString(),
      audioUrl: json['audio_url']?.toString(),
      quizzes: quizList,
    );
  }
}

/// 🧠 QUIZ
class Quiz {
  final String id;
  final String pageId;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String? explanation;

  const Quiz({
    required this.id,
    required this.pageId,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
    id: json['id']?.toString() ?? '',
    pageId: json['page_id']?.toString() ?? '',
    question: json['question']?.toString() ?? '',
    options: (json['options'] as List?)
        ?.map((e) => e.toString())
        .toList() ??
        [],
    correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
    explanation: json['explanation']?.toString(),
  );
}

/// 📊 USER PROGRESS
class UserProgress {
  final String userId;
  final String bookId;
  final int currentPage;
  final int totalPagesRead;
  final int quizzesCompleted;
  final int correctAnswers;
  final DateTime? lastReadAt;

  const UserProgress({
    required this.userId,
    required this.bookId,
    this.currentPage = 0,
    this.totalPagesRead = 0,
    this.quizzesCompleted = 0,
    this.correctAnswers = 0,
    this.lastReadAt,
  });

  factory UserProgress.fromJson(Map<String, dynamic> json) =>
      UserProgress(
        userId: json['user_id']?.toString() ?? '',
        bookId: json['book_id']?.toString() ?? '',
        currentPage: (json['current_page'] as num?)?.toInt() ?? 0,
        totalPagesRead:
        (json['total_pages_read'] as num?)?.toInt() ?? 0,
        quizzesCompleted:
        (json['quizzes_completed'] as num?)?.toInt() ?? 0,
        correctAnswers:
        (json['correct_answers'] as num?)?.toInt() ?? 0,
        lastReadAt: json['last_read_at'] != null
            ? DateTime.tryParse(json['last_read_at'].toString())
            : null,
      );
}

/// 🎬 SCENE MAPPER
class SceneMapper {
  static const Map<String, String> _sceneMap = {
    'forest': 'forest_scene',
    'ocean': 'ocean_scene',
    'battle': 'battle_scene',
    'castle': 'castle_scene',
    'village': 'village_scene',
    'cave': 'cave_scene',
    'mountain': 'mountain_scene',
    'city': 'city_scene',
    'night': 'night_scene',
    'rain': 'rain_scene',
    'fire': 'fire_scene',
    'magic': 'magic_scene',
  };

  static String getAnimationKey(String text) {
    final lower = text.toLowerCase();

    for (final entry in _sceneMap.entries) {
      if (lower.contains(entry.key)) {
        return entry.value;
      }
    }

    return 'default_scene';
  }
}