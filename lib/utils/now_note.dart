import 'package:supabase_flutter/supabase_flutter.dart';

/// The short "what I'm working on" line on the home page.
class NowNote {
  const NowNote(this.body, this.updatedAt);

  final String body;
  final String? updatedAt;

  bool get isEmpty => body.trim().isEmpty;
}

class NowNoteService {
  NowNoteService._();

  static const maxLength = 280;

  /// The saved note, an empty note when nothing is saved yet, or null when the
  /// table is not set up (the page then hides the whole feature).
  static Future<NowNote?> fetch() async {
    try {
      final row = await Supabase.instance.client
          .from('now_note')
          .select('body, updated_at')
          .eq('id', 1)
          .maybeSingle();
      if (row == null) return const NowNote('', null);
      return NowNote(
        (row['body'] as String?) ?? '',
        row['updated_at'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves the note. Only the author's account is allowed to by the database.
  static Future<void> save(String body) async {
    await Supabase.instance.client.from('now_note').upsert({
      'id': 1,
      'body': body.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
