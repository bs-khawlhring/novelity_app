import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../providers/xp_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController nameController = TextEditingController();

  bool isLoading = true;
  bool isUploading = false;
  bool isSaving = false;

  String email = '';
  String currentName = '';
  String? avatarUrl;

  int booksRead = 0;
  int pagesRead = 0;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> _ensureProfileExists(User user) async {
    final existing = await Supabase.instance.client
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();

    if (existing != null) return;

    await Supabase.instance.client.from('profiles').insert({
      'id': user.id,
      'full_name': '',
      'avatar_url': null,
      'xp': 0,
      'level': 1,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => isLoading = true);

    email = user.email ?? '';

    try {
      await _ensureProfileExists(user);

      final profile = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null) {
        currentName = (profile['full_name'] ?? '').toString();
        nameController.text = currentName;
        avatarUrl = profile['avatar_url']?.toString();
      }

      final progress = await Supabase.instance.client
          .from('user_progress')
          .select()
          .eq('user_id', user.id);

      final List safeProgress =
      (progress is List) ? progress : [];

      booksRead = safeProgress.length;
      pagesRead = safeProgress.fold<int>(
        0,
            (sum, item) =>
        sum + ((item['current_page'] ?? 0) as num).toInt(),
      );
    } catch (e) {
      debugPrint('Profile load error: $e');
    }

    if (mounted) setState(() => isLoading = false);
  }

  /// ✅ IMPROVED UPLOAD (WITH FEEDBACK + SAFE)
  Future<void> uploadAvatar() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || isUploading) return;

    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      setState(() => isUploading = true);

      final bytes = await file.readAsBytes();

      final storagePath = '${user.id}.jpg';

      await Supabase.instance.client.storage
          .from(SupabaseConstants.avatarsBucket)
          .uploadBinary(
        storagePath,
        bytes,
        fileOptions: const FileOptions(upsert: true),
      );

      final publicUrl = Supabase.instance.client.storage
          .from(SupabaseConstants.avatarsBucket)
          .getPublicUrl(storagePath);

      final versionedUrl =
          '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';

      await Supabase.instance.client.from('profiles').upsert({
        'id': user.id,
        'avatar_url': versionedUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      await loadProfile();

      if (mounted) {
        setState(() => isUploading = false);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avatar updated ✅')),
      );
    } catch (e) {
      if (mounted) setState(() => isUploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload failed ❌')),
      );
    }
  }

  /// ✅ IMPROVED SAVE (NO EMPTY NAME BUG)
  Future<void> updateProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || isSaving) return;

    final trimmedName = nameController.text.trim();

    if (trimmedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty')),
      );
      return;
    }

    try {
      setState(() => isSaving = true);

      await Supabase.instance.client.from('profiles').upsert({
        'id': user.id,
        'full_name': trimmedName,
        'updated_at': DateTime.now().toIso8601String(),
      });

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'full_name': trimmedName}),
      );

      ref.invalidate(xpProvider);

      if (mounted) {
        setState(() {
          currentName = trimmedName;
          isSaving = false;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated ✅')),
      );
    } catch (e) {
      if (mounted) setState(() => isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Update failed ❌')),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final xpAsync = ref.watch(xpProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF09111E),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: loadProfile,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                /// 🔥 AVATAR (WITH LOADING OVERLAY)
                Stack(
                  alignment: Alignment.center,
                  children: [
                    GestureDetector(
                      onTap: uploadAvatar,
                      child: CircleAvatar(
                        radius: 50,
                        backgroundImage: avatarUrl != null
                            ? NetworkImage(avatarUrl!)
                            : null,
                        child: avatarUrl == null
                            ? const Icon(Icons.person, size: 40)
                            : null,
                      ),
                    ),
                    if (isUploading)
                      const CircularProgressIndicator(),
                  ],
                ),

                const SizedBox(height: 15),

                Text(
                  currentName.isEmpty ? 'Your Name' : currentName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),

                Text(email,
                    style: const TextStyle(color: Colors.white70)),

                const SizedBox(height: 20),

                /// ✏️ NAME FIELD
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Name",
                    filled: true,
                  ),
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: isSaving ? null : updateProfile,
                  child: isSaving
                      ? const CircularProgressIndicator()
                      : const Text("Save"),
                ),

                const SizedBox(height: 20),

                /// 📊 STATS
                Text("Books: $booksRead",
                    style: const TextStyle(color: Colors.white)),
                Text("Pages: $pagesRead",
                    style: const TextStyle(color: Colors.white)),

                const SizedBox(height: 20),

                /// ⚡ XP
                xpAsync.when(
                  data: (data) => Text(
                    "XP: ${data['xp']}",
                    style: const TextStyle(color: Colors.white),
                  ),
                  loading: () =>
                  const CircularProgressIndicator(),
                  error: (_, __) =>
                  const Text("XP Error",
                      style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}