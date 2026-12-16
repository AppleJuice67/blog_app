import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

/// Two-option control that switches between the RL Notes and Bugle themes.
/// Each segment has a 44px touch target, a spoken label, and works with the
/// keyboard (Tab to focus, Enter or Space to choose).
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({this.onChanged, super.key});

  /// Called after the choice is made (e.g. to close a menu).
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();
    final t = context.t;

    final segments = [
      for (final id in AppThemeId.values.reversed) // RL Notes | Bugle
        _Segment(
          label: AppTheme.of(id).copy.selectorLabel,
          selected: controller.id == id,
          onTap: () {
            controller.select(id);
            onChanged?.call();
          },
        ),
    ];

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < segments.length; i++) ...[
          if (i > 0) SizedBox(width: t.isNotebook ? 4 : 0),
          segments[i],
        ],
      ],
    );

    return Semantics(
      container: true,
      label: 'Theme',
      child: t.isNotebook
          ? Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFEEEBE3),
                borderRadius: BorderRadius.circular(999),
              ),
              child: row,
            )
          : Container(
              decoration: BoxDecoration(
                border: Border.all(color: t.ink, width: 2),
                color: t.surface,
              ),
              child: row,
            ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final nb = t.isNotebook;

    final Widget visual = nb
        ? Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: selected
                  ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 2, offset: Offset(0, 1))]
                  : null,
            ),
            child: Text(
              label,
              style: t.button.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: selected ? t.ink : t.muted,
              ),
            ),
          )
        : Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            color: selected ? t.ink : Colors.transparent,
            child: Text(
              label.toUpperCase(),
              style: t.button.copyWith(
                fontSize: 15,
                color: selected ? t.surface : t.ink,
              ),
            ),
          );

    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        customBorder: nb ? const StadiumBorder() : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(widthFactor: 1, heightFactor: 1, child: visual),
        ),
      ),
    );
  }
}

/// The selector as a row inside a popup menu; closes the menu once chosen.
class ThemeMenuEntry<T> extends PopupMenuEntry<T> {
  const ThemeMenuEntry({super.key});

  @override
  double get height => 64;

  @override
  bool represents(T? value) => false;

  @override
  State<ThemeMenuEntry<T>> createState() => _ThemeMenuEntryState<T>();
}

class _ThemeMenuEntryState<T> extends State<ThemeMenuEntry<T>> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ThemeSelector(onChanged: () => Navigator.pop(context)),
    );
  }
}
