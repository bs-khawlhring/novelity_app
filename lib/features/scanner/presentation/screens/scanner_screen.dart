import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/book_model.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  String extractedText = '';
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;
  String? detectedChapter;

  String? currentBookId;
  int currentPage = 1;

  final FlutterTts tts = FlutterTts();
  final TextEditingController titleController = TextEditingController();

  List<String> selectedGenres = [];
  XFile? selectedImage;
  XFile? scannedImage;

  Widget fadeIn(Widget child, {int delay = 0}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }

  Widget scaleIn(Widget child, {int delay = 0}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1),
      duration: Duration(milliseconds: 320 + delay),
      curve: Curves.easeOutBack,
      builder: (context, value, _) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0).toDouble(),
            child: child,
          ),
        );
      },
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E8A63),
        content: Text(message),
      ),
    );
  }

  List<String> detectGenres(String text) {
    final lower = text.toLowerCase();
    final genres = <String>[];

    if (lower.contains('magic')) genres.add('Fantasy');
    if (lower.contains('love')) genres.add('Romance');
    if (lower.contains('space')) genres.add('Sci-Fi');
    if (lower.contains('ghost')) genres.add('Horror');
    if (lower.contains('adventure')) genres.add('Adventure');

    return genres.isEmpty ? ['General'] : genres;
  }

  String? detectChapter(String text) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(8);

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.startsWith('chapter') ||
          lower.startsWith('lesson') ||
          lower.startsWith('unit') ||
          lower.startsWith('part')) {
        return line;
      }
    }

    return null;
  }

  Future<void> pickCoverImage() async {
    try {
      final file =
      await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file != null && mounted) {
        setState(() {
          selectedImage = file;
          errorMessage = null;
        });
      }
    } catch (e) {
      _showError('Failed to select cover image.');
      debugPrint('Cover pick error: $e');
    }
  }

  Future<String?> uploadCover() async {
    if (selectedImage == null) return null;

    final bytes = await selectedImage!.readAsBytes();
    final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await Supabase.instance.client.storage
        .from('book-covers')
        .uploadBinary(fileName, bytes);

    return Supabase.instance.client.storage
        .from('book-covers')
        .getPublicUrl(fileName);
  }

  Future<String?> uploadPageImage() async {
    if (scannedImage == null) return null;

    final bytes = await scannedImage!.readAsBytes();
    final fileName = 'page_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await Supabase.instance.client.storage
        .from('book-pages')
        .uploadBinary(fileName, bytes);

    return Supabase.instance.client.storage
        .from('book-pages')
        .getPublicUrl(fileName);
  }

  Future<void> createBook() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final coverUrl = await uploadCover();

    final res = await Supabase.instance.client
        .from('books')
        .insert({
      'title': titleController.text.isEmpty
          ? 'Untitled Book'
          : titleController.text,
      'author': user.email,
      'genres': selectedGenres.isEmpty ? ['General'] : selectedGenres,
      'cover_url': coverUrl,
      'created_by': user.id,
    })
        .select()
        .single();

    currentBookId = res['id'];
  }

  Future<void> scanImage() async {
    if (isLoading || isSaving) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final file =
      await ImagePicker().pickImage(source: ImageSource.camera);

      if (file == null) {
        if (!mounted) return;
        setState(() => isLoading = false);
        _showError('Camera capture cancelled.');
        return;
      }

      scannedImage = file;

      final input = InputImage.fromFilePath(file.path);
      final recognizer = TextRecognizer();

      try {
        final result = await recognizer.processImage(input);

        if (!mounted) return;
        setState(() {
          extractedText = result.text;
          selectedGenres = detectGenres(extractedText);
          detectedChapter = detectChapter(extractedText);
          isLoading = false;
        });

        if (result.text.trim().isEmpty) {
          _showError('No readable text found. Try retaking the scan.');
        }
      } finally {
        recognizer.close();
      }
    } catch (e) {
      debugPrint('OCR scan error: $e');
      if (!mounted) return;
      setState(() => isLoading = false);
      _showError('Scanning failed. Please try again.');
    }
  }

  Future<void> savePage() async {
    if (extractedText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scan first')),
      );
      return;
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    try {
      if (currentBookId == null) await createBook();

      final imageUrl = await uploadPageImage();

      await Supabase.instance.client.from('pages').insert({
        'book_id': currentBookId,
        'page_number': currentPage,
        'text': extractedText,
        'image_url': imageUrl,
        'animation_key': SceneMapper.getAnimationKey(extractedText),
      });

      final savedPage = currentPage;

      if (!mounted) return;
      setState(() {
        currentPage++;
        isSaving = false;
        extractedText = '';
        scannedImage = null;
        detectedChapter = null;
      });

      _showSuccess('Page $savedPage saved successfully');
    } catch (e) {
      debugPrint('Save page error: $e');
      if (!mounted) return;
      setState(() => isSaving = false);
      _showError('Saving failed. Please try again.');
    }
  }

  Future<void> speak() async {
    if (extractedText.isNotEmpty) {
      await tts.speak(extractedText);
    }
  }

  void retakeScan() {
    setState(() {
      scannedImage = null;
      extractedText = '';
      detectedChapter = null;
      errorMessage = null;
    });
  }

  void _showError(String message) {
    if (!mounted) return;

    setState(() => errorMessage = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFAA2E2E),
        content: Text(message),
      ),
    );
  }

  Widget chip(String genre) {
    final selected = selectedGenres.contains(genre);

    return ChoiceChip(
      label: Text(genre),
      selected: selected,
      selectedColor: const Color(0xFF7CC6FF),
      backgroundColor: Colors.white.withValues(alpha: 0.06),
      labelStyle: TextStyle(
        color: selected ? const Color(0xFF08111C) : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        setState(() {
          selected
              ? selectedGenres.remove(genre)
              : selectedGenres.add(genre);
        });
      },
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = isLoading || isSaving;
    final horizontalPadding =
    MediaQuery.of(context).size.width > 700 ? 40.0 : 16.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Scanner'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.all(horizontalPadding),
              child: fadeIn(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 16),
                    _buildBookSetupCard(),
                    const SizedBox(height: 16),
                    _buildScanCard(busy),
                    const SizedBox(height: 16),
                    _buildExtractedTextCard(),
                  ],
                ),
              ),
            ),
          ),
          if (busy)
            Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(
                child: scaleIn(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 22,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121A29),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isSaving ? 'Saving page...' : 'Scanning page...',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isSaving
                              ? 'Uploading image and storing text'
                              : 'Opening camera and running OCR',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF17243A),
                Color(0xFF101827),
                Color(0xFF1D3050),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Scan Pages Cleanly',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                currentBookId == null
                    ? 'Create a book, preview the captured page, then save when ready.'
                    : 'Book created. Continue scanning and pages will save sequentially.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _statusPill(
                    icon: Icons.auto_stories_rounded,
                    label: currentBookId == null
                        ? 'New book'
                        : 'Book linked',
                  ),
                  const SizedBox(width: 10),
                  _statusPill(
                    icon: Icons.layers_rounded,
                    label: 'Next page $currentPage',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookSetupCard() {
    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Book Setup',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Set the title, cover, and genres before saving the first scanned page.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: titleController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Book Title',
              labelStyle: const TextStyle(color: Colors.white70),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip('Fantasy'),
              chip('Adventure'),
              chip('Horror'),
              chip('Romance'),
              chip('Sci-Fi'),
            ],
          ),
          const SizedBox(height: 16),
          if (selectedImage != null)
            scaleIn(
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(
                  File(selectedImage!.path),
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          if (selectedImage != null) const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: pickCoverImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(selectedImage == null ? 'Select Cover' : 'Change Cover'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanCard(bool busy) {
    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Page Scanner',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Capture a page, review the photo preview, then choose when to save it.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: scannedImage == null
                ? Container(
              key: const ValueKey('scan-placeholder'),
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    color: Colors.white54,
                    size: 42,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No scanned page yet',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Use the camera to capture the page first.',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
                : scaleIn(
              Container(
                key: ValueKey(scannedImage!.path),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      Image.file(
                        File(scannedImage!.path),
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        left: 14,
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Preview • Page $currentPage',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              fadeIn(
                FilledButton.icon(
                  onPressed: busy ? null : scanImage,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(scannedImage == null ? 'Scan Page' : 'Scan Again'),
                ),
                delay: 40,
              ),
              fadeIn(
                OutlinedButton.icon(
                  onPressed: busy || scannedImage == null ? null : retakeScan,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retake Scan'),
                ),
                delay: 80,
              ),
              fadeIn(
                FilledButton.icon(
                  onPressed: busy || scannedImage == null || extractedText.isEmpty
                      ? null
                      : savePage,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Page'),
                ),
                delay: 120,
              ),
              fadeIn(
                OutlinedButton.icon(
                  onPressed: extractedText.isEmpty ? null : speak,
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Narrate'),
                ),
                delay: 160,
              ),
            ],
          ),
          if (detectedChapter != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF7CC6FF).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF7CC6FF).withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bookmark_added_rounded,
                      color: Color(0xFF7CC6FF)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Detected heading: $detectedChapter',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFAA2E2E).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFAA2E2E).withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                errorMessage!,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExtractedTextCard() {
    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Extracted Text',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (extractedText.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${extractedText.trim().split(RegExp(r'\s+')).length} words',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Review OCR output before saving. You keep manual control over when pages are stored.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: extractedText.isEmpty
                ? Container(
              key: const ValueKey('empty-text'),
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Text(
                'Scan a page to see extracted text here.',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            )
                : fadeIn(
              Container(
                key: ValueKey(extractedText.hashCode),
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F0E5),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: SelectableText(
                  extractedText,
                  style: const TextStyle(
                    color: Color(0xFF241F1A),
                    fontSize: 16,
                    height: 1.75,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              delay: 60,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _statusPill({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
