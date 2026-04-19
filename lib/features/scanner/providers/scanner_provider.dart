import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../shared/models/book_model.dart';

class OcrService {
  Future<String> extractTextFromImage(File imageFile) async {
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognized = await textRecognizer.processImage(inputImage);
      return recognized.text;
    } finally {
      await textRecognizer.close();
    }
  }

  Future<String?> pickAndExtractText() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile == null) return null;
    return extractTextFromImage(File(pickedFile.path));
  }
}

class ContentResolver {
  Future<BookPage?> resolveFromText(String extractedText) async {
    try {
      final words = extractedText.split(' ').take(5).join(' ');
      final response = await Supabase.instance.client
          .from(SupabaseConstants.pagesTable)
          .select('*, quizzes(*)')
          .textSearch('text', words)
          .limit(1)
          .maybeSingle();
      if (response == null) return null;
      return BookPage.fromJson(response);
    } catch (e) {
      debugPrint('ContentResolver error: $e');
      return null;
    }
  }

  Future<BookPage?> resolveFromQr(String bookId, String pageId) async {
    final response = await Supabase.instance.client
        .from(SupabaseConstants.pagesTable)
        .select('*, quizzes(*)')
        .eq('book_id', bookId)
        .eq('id', pageId)
        .maybeSingle();
    if (response == null) return null;
    return BookPage.fromJson(response);
  }
}

final ocrServiceProvider = Provider((ref) => OcrService());
final contentResolverProvider = Provider((ref) => ContentResolver());
