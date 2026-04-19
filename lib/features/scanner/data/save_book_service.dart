import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> saveScannedBook({
  required String title,
  required List<String> genres,
}) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return;

  await Supabase.instance.client.from('books').insert({
    'title': title,
    'author': 'You',
    'genres': genres,
    'created_by': user.id,
    'created_at': DateTime.now().toIso8601String(),
  });
}