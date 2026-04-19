// ✅ ONLY ERROR FIXES APPLIED

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/ai_service.dart';
import '../../../profile/providers/xp_provider.dart';

class ReaderScreen extends StatefulWidget {
  final String bookId;
  final int initialPage;

  const ReaderScreen({
    super.key,
    required this.bookId,
    required this.initialPage,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const double _swipeVelocityThreshold = 250;

  int currentPage = 1;
  int totalPages = 0;
  String pageText = '';
  String? imageUrl;

  bool isLoading = true;
  bool isFetchingBookMeta = true;

  String? summary;
  String? explanation;

  bool isSummarizing = false;
  bool isExplaining = false;

  final FlutterTts tts = FlutterTts();
  bool isSpeaking = false;

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
        isError ? const Color(0xFFB54444) : const Color(0xFF182338),
        content: Text(message),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    currentPage = widget.initialPage;
    _initTts();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadBookMeta(),
      loadPage(),
    ]);
  }

  void _initTts() {
    tts.setCompletionHandler(() {
      if (!mounted) return;
      setState(() => isSpeaking = false);
    });

    tts.setCancelHandler(() {
      if (!mounted) return;
      setState(() => isSpeaking = false);
    });
  }

  Future<void> _loadBookMeta() async {
    try {
      final book = await Supabase.instance.client
          .from('books')
          .select('total_pages')
          .eq('id', widget.bookId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        totalPages = (book?['total_pages'] as num?)?.toInt() ?? 0;
        isFetchingBookMeta = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isFetchingBookMeta = false);
    }
  }

  Future<void> loadPage() async {
    setState(() {
      isLoading = true;
      summary = null;
      explanation = null;
    });

    try {
      final res = await Supabase.instance.client
          .from('pages')
          .select()
          .eq('book_id', widget.bookId)
          .eq('page_number', currentPage)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        pageText = res?['text'] ?? 'No content found.';
        imageUrl = res?['image_url']?.toString(); // ✅ FIX
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        pageText = 'Unable to load this page right now.';
        imageUrl = null;
        isLoading = false;
      });
      _showSnack('Failed to load page.', isError: true);
    }
  }

  Future<void> saveBookmark() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      await Supabase.instance.client.from('bookmarks').insert({
        'user_id': user.id,
        'book_id': widget.bookId,
        'page_number': currentPage,
      });
      _showSnack('Bookmark saved');
    } catch (e) {
      _showSnack('Failed to save bookmark.', isError: true);
    }
  }

  Future<void> toggleSpeak() async {
    try {
      if (isSpeaking) {
        await tts.stop();
        if (!mounted) return;
        setState(() => isSpeaking = false);
      } else {
        await tts.speak(pageText);
        if (!mounted) return;
        setState(() => isSpeaking = true);
      }
    } catch (e) {
      _showSnack('Text to speech unavailable.', isError: true);
    }
  }

  Future<void> generateSummary() async {
    if (pageText.isEmpty) return;

    setState(() => isSummarizing = true);
    try {
      final result = await AIService.summarize(pageText);
      if (!mounted) return;
      setState(() {
        summary = result;
        isSummarizing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isSummarizing = false);
      _showSnack('Summary failed.', isError: true);
    }
  }

  Future<void> generateExplanation() async {
    if (pageText.isEmpty) return;

    setState(() => isExplaining = true);
    try {
      final result = await AIService.explain(pageText);
      if (!mounted) return;
      setState(() {
        explanation = result;
        isExplaining = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isExplaining = false);
      _showSnack('Explanation failed.', isError: true);
    }
  }

  Future<void> nextPage() async {
    if (totalPages > 0 && currentPage >= totalPages) return;

    setState(() => currentPage++);
    await loadPage();
    await addXP(5);
  }

  Future<void> prevPage() async {
    if (currentPage <= 1) return;

    setState(() => currentPage--);
    await loadPage();
  }

  @override
  void dispose() {
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (imageUrl != null && imageUrl!.isNotEmpty)
                    Image.network(imageUrl!),
                  const SizedBox(height: 20),
                  Text(
                    pageText,
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}