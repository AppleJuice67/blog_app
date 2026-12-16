import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Shows the live completion status of the story publishing essentials.
/// Bugle lists three essentials; Notebook lists the five from the design.
class BuglePublishChecklist extends StatelessWidget {
  const BuglePublishChecklist({
    required this.hasTitle,
    required this.hasCoverImage,
    required this.hasStory,
    this.hasSubtitle = false,
    this.hasCategory = false,
    this.hasLongStory = false,
    super.key,
  });

  final bool hasTitle;
  final bool hasCoverImage;
  final bool hasStory;
  final bool hasSubtitle;
  final bool hasCategory;
  final bool hasLongStory;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (t.isNotebook) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PUBLISH CHECKLIST',
            style: t.eyebrow.copyWith(color: t.muted, fontSize: 13, letterSpacing: 0.06 * 13),
          ),
          const SizedBox(height: 12),
          _ChecklistRow(label: 'Title added', isDone: hasTitle),
          _ChecklistRow(label: 'Subtitle added', isDone: hasSubtitle),
          _ChecklistRow(label: 'Story has 150+ words', isDone: hasLongStory),
          _ChecklistRow(label: 'Category chosen', isDone: hasCategory),
          _ChecklistRow(label: 'At least one photo', isDone: hasCoverImage),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Before you publish', style: t.headline),
        const SizedBox(height: 12),
        _ChecklistRow(label: 'Add a clear title', isDone: hasTitle),
        _ChecklistRow(label: 'Choose a cover image', isDone: hasCoverImage),
        _ChecklistRow(label: 'Write your story', isDone: hasStory),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.isDone});

  final String label;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final Widget marker = t.isNotebook
        ? Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone ? t.success : t.surface,
              border: Border.all(color: isDone ? t.success : t.fieldBorder, width: 2),
            ),
            child: isDone
                ? const Icon(Icons.check, size: 13, color: Colors.white)
                : null,
          )
        : Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isDone ? t.link : t.muted,
            size: 20,
          );

    return Semantics(
      label: '$label: ${isDone ? 'done' : 'not yet'}',
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: t.isNotebook ? 6 : 6),
          child: Row(
            children: [
              marker,
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: t.body.copyWith(fontSize: t.isNotebook ? 15 : null))),
            ],
          ),
        ),
      ),
    );
  }
}
