import 'package:flutter/material.dart';

import '../constants/story_categories.dart';
import '../theme/app_theme.dart';
import '../utils/categories.dart';

/// Chips for choosing up to two categories for a story.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// The stored category text, e.g. "Projects, Ideas".
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final chosen = splitCategories(selected);
    final full = chosen.length >= kMaxCategories;

    void toggle(String name) {
      final next = [...chosen];
      if (next.contains(name)) {
        next.remove(name);
      } else if (!full) {
        next.add(name);
      } else {
        return;
      }
      onChanged(joinCategories(next));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in kStoryCategories)
              _CategoryChip(
                label: name,
                on: chosen.contains(name),
                locked: full && !chosen.contains(name),
                onTap: () => toggle(name),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          chosen.isEmpty
              ? 'Pick up to $kMaxCategories.'
              : (full
                    ? 'Two picked. Tap one to swap it.'
                    : 'You can add one more.'),
          style: t.caption,
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.on,
    required this.locked,
    required this.onTap,
  });

  final String label;
  final bool on;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final nb = t.isNotebook;
    final fill = on ? (nb ? t.accentSoft : t.accent) : Colors.transparent;
    final fg = on ? (nb ? t.accent : t.onAccent) : t.ink;
    return Semantics(
      button: true,
      selected: on,
      enabled: !locked,
      label: '$label category',
      child: MouseRegion(
        cursor: locked
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Opacity(
            opacity: locked ? 0.45 : 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(nb ? 999 : 0),
                border: Border.all(
                  color: on && nb ? t.accent : (nb ? t.hairline : t.ink),
                  width: nb ? 1 : 2,
                ),
              ),
              child: ExcludeSemantics(
                child: Text(
                  nb ? label : label.toUpperCase(),
                  style: t.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
