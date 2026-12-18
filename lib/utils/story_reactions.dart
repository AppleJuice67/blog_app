import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// How many hearts a story has, and whether this device gave one.
class ReactionInfo {
  const ReactionInfo(this.count, this.mine);

  final int count;
  final bool mine;

  ReactionInfo flipped() =>
      ReactionInfo(mine ? (count - 1).clamp(0, 1 << 30) : count + 1, !mine);
}

/// Hearts on stories. A device is a random id kept in the browser, so one
/// device can heart a story once; visitors never sign in. All access goes
/// through two database functions (see supabase/phase5_reactions_and_now.sql),
/// and every call returns null when they are not set up, so the page simply
/// shows no heart.
class StoryReactions {
  StoryReactions._();

  static const _key = 'device_id';
  static String? _device;

  static Future<String> deviceId() async {
    final cached = _device;
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_key);
    if (id == null || id.length < 16) {
      final r = Random.secure();
      id = List.generate(
        24,
        (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[r.nextInt(36)],
      ).join();
      await prefs.setString(_key, id);
    }
    return _device = id;
  }

  static ReactionInfo? _parse(Object? data) {
    if (data is! Map) return null;
    final count = data['count'];
    return ReactionInfo(count is num ? count.toInt() : 0, data['mine'] == true);
  }

  static Future<ReactionInfo?> info(int postId) async {
    try {
      final data = await Supabase.instance.client.rpc(
        'reaction_info',
        params: {'p_post_id': postId, 'p_device': await deviceId()},
      );
      return _parse(data);
    } catch (_) {
      return null;
    }
  }

  static Future<ReactionInfo?> toggle(int postId) async {
    try {
      final data = await Supabase.instance.client.rpc(
        'toggle_reaction',
        params: {'p_post_id': postId, 'p_device': await deviceId()},
      );
      return _parse(data);
    } catch (_) {
      return null;
    }
  }
}
