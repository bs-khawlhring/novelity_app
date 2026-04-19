import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 📊 XP + LEVEL PROVIDER (SAFE VERSION)
final xpProvider = FutureProvider<Map<String, int>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;

  if (user == null) {
    return {'xp': 0, 'level': 1};
  }

  final res = await Supabase.instance.client
      .from('profiles')
      .select('xp, level')
      .eq('id', user.id)
      .maybeSingle(); // ✅ FIX

  /// ✅ HANDLE NO PROFILE
  if (res == null) {
    return {'xp': 0, 'level': 1};
  }

  /// ✅ SAFE PARSE
  int xp = 0;
  int level = 1;

  final rawXp = res['xp'];
  final rawLevel = res['level'];

  if (rawXp is int) {
    xp = rawXp;
  } else if (rawXp is num) {
    xp = rawXp.toInt();
  }

  if (rawLevel is int) {
    level = rawLevel;
  } else if (rawLevel is num) {
    level = rawLevel.toInt();
  }

  return {
    'xp': xp,
    'level': level,
  };
});

/// ⚡ ADD XP FUNCTION (IMPROVED SAFE VERSION)
Future<void> addXP(int amount) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return;

  final supabase = Supabase.instance.client;

  try {
    final data = await supabase
        .from('profiles')
        .select('xp, level')
        .eq('id', user.id)
        .maybeSingle(); // ✅ FIX

    /// ✅ DEFAULT IF NO PROFILE
    int xp = 0;
    int level = 1;

    if (data != null) {
      final rawXp = data['xp'];
      final rawLevel = data['level'];

      if (rawXp is int) {
        xp = rawXp;
      } else if (rawXp is num) {
        xp = rawXp.toInt();
      }

      if (rawLevel is int) {
        level = rawLevel;
      } else if (rawLevel is num) {
        level = rawLevel.toInt();
      }
    }

    /// ➕ ADD XP
    xp += amount;

    /// 🧠 LEVEL SYSTEM (UNCHANGED LOGIC)
    if (xp >= level * 100) {
      xp = 0;
      level++;
    }

    /// ✅ UPSERT (SAFE)
    await supabase.from('profiles').upsert({
      'id': user.id,
      'xp': xp,
      'level': level,
      'updated_at': DateTime.now().toIso8601String(),
    });

  } catch (e) {
    // optional debug
    // print("XP update error: $e");
  }
}