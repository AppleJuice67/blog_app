import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/now_note.dart';
import '../utils/server_time.dart';

/// "Now": one short line on the home page about what the author is working on.
/// The author edits it right here; visitors only read it. It hides itself when
/// the database is not set up, and for visitors while the note is empty.
class NowNoteCard extends StatefulWidget {
  const NowNoteCard({super.key});

  @override
  State<NowNoteCard> createState() => _NowNoteCardState();
}

class _NowNoteCardState extends State<NowNoteCard> {
  NowNote? _note;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final note = await NowNoteService.fetch();
    if (mounted) setState(() => _note = note);
  }

  Future<void> _edit() async {
    final current = _note?.body ?? '';
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _EditDialog(initial: current),
    );
    if (text == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await NowNoteService.save(text);
      messenger.showSnackBar(const SnackBar(content: Text('Note saved.')));
      await _load();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't save the note. Try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = _note;
    if (note == null) return const SizedBox.shrink();
    final owner = context.watch<AuthProvider>().isOwner;
    if (note.isEmpty && !owner) return const SizedBox.shrink();

    final t = context.t;
    final notebook = t.isNotebook;
    final updated = note.updatedAt == null
        ? null
        : DateFormat('MMM d').format(parseServerTime(note.updatedAt!));

    final label = Text(
      notebook ? 'NOW' : 'STOP PRESS',
      style: t.eyebrow.copyWith(fontSize: 12),
    );

    final body = note.isEmpty
        ? Text(
            'Tell visitors what you are working on right now.',
            style: t.body.copyWith(color: t.muted, fontStyle: FontStyle.italic),
          )
        : Text(note.body, style: t.body.copyWith(fontSize: 17, height: 1.5));

    return Padding(
      padding: EdgeInsets.only(top: 20, bottom: notebook ? 4 : 20),
      child: Semantics(
        container: true,
        label: 'What the author is working on now',
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          decoration: BoxDecoration(
            color: notebook ? t.accentSoft : t.surface,
            borderRadius: BorderRadius.circular(notebook ? t.radiusCard : 0),
            border: notebook ? null : Border.all(color: t.ink, width: 2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        label,
                        if (updated != null && !note.isEmpty) ...[
                          const SizedBox(width: 10),
                          Text('Updated $updated', style: t.caption),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    body,
                  ],
                ),
              ),
              if (owner)
                IconButton(
                  tooltip: note.isEmpty ? 'Add a note' : 'Edit note',
                  icon: Icon(Icons.edit_outlined, color: t.ink, size: 20),
                  onPressed: _edit,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.initial});

  final String initial;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      backgroundColor: t.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.isNotebook ? t.radiusCard : 0),
        side: BorderSide(
          color: t.isNotebook ? t.hairline : t.ink,
          width: t.isNotebook ? 1 : 2,
        ),
      ),
      title: Text(
        t.isNotebook ? 'What are you working on?' : 'STOP PRESS',
        style: t.headline,
      ),
      content: SizedBox(
        width: 460,
        child: TextField(
          controller: _c,
          autofocus: true,
          maxLines: 4,
          minLines: 2,
          maxLength: NowNoteService.maxLength,
          style: t.body,
          decoration: const InputDecoration(
            hintText: 'Building a Flutter blog and studying for exams',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: t.ink),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _c.text),
          style: TextButton.styleFrom(foregroundColor: t.accent),
          child: const Text('SAVE'),
        ),
      ],
    );
  }
}
