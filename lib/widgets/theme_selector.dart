import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../theme/theme_transition.dart';

const _descriptions = {
  AppThemeId.notebook: 'Clean and calm. Soft cards and a serif headline.',
  AppThemeId.bugle: 'Newspaper front page. Bold type and hard shadows.',
};

/// Opens the theme picker: a dialog on wide screens, a bottom sheet on phones.
Future<void> showThemePicker(BuildContext context) {
  // Warm up the front page picture so the Bugle transition starts instantly.
  precacheImage(const AssetImage(kFrontPageAsset), context).catchError((_) {});
  final wide = MediaQuery.sizeOf(context).width >= 700;
  if (wide) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: context.t.surface,
        shape: context.t.isNotebook
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.t.radiusFeatured),
              )
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: const Padding(
            padding: EdgeInsets.all(28),
            child: _PickerContent(),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.t.surface,
    builder: (context) => const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: _PickerContent(),
      ),
    ),
  );
}

/// The "Theme" button in the top bar. Opens [showThemePicker].
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final nb = t.isNotebook;
    return Semantics(
      button: true,
      label: 'Change theme',
      excludeSemantics: true,
      onTap: () => showThemePicker(context),
      child: InkWell(
        onTap: () => showThemePicker(context),
        customBorder: nb ? const StadiumBorder() : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: nb ? BorderRadius.circular(999) : null,
                border: Border.all(
                  color: nb ? t.hairline : t.ink,
                  width: nb ? 1 : 2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.palette_outlined, size: 18, color: t.ink),
                  const SizedBox(width: 8),
                  Text(
                    nb ? 'Theme' : 'THEME',
                    style: t.button.copyWith(
                      fontSize: nb ? 14 : 15,
                      fontWeight: nb ? FontWeight.w500 : null,
                      color: t.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A "Theme" row for the phone menus; opens the picker.
class ThemeMenuEntry<T> extends PopupMenuEntry<T> {
  const ThemeMenuEntry({super.key});

  @override
  double get height => 48;

  @override
  bool represents(T? value) => false;

  @override
  State<ThemeMenuEntry<T>> createState() => _ThemeMenuEntryState<T>();
}

class _ThemeMenuEntryState<T> extends State<ThemeMenuEntry<T>> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return InkWell(
      onTap: () {
        final host = Navigator.of(context).context;
        Navigator.pop(context);
        showThemePicker(host);
      },
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(Icons.palette_outlined, size: 20, color: t.ink),
            const SizedBox(width: 10),
            const Text('Theme'),
          ],
        ),
      ),
    );
  }
}

class _PickerContent extends StatelessWidget {
  const _PickerContent();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final controller = context.watch<ThemeController>();
    final wide = MediaQuery.sizeOf(context).width >= 700;

    final cards = [
      for (final id in AppThemeId.values.reversed)
        _ThemeCard(
          id: id,
          selected: controller.id == id,
          onTap: () {
            controller.select(id);
            Navigator.of(context).pop();
          },
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('Choose a look', style: t.headline.copyWith(fontSize: 26)),
        ),
        const SizedBox(height: 6),
        Text(
          'Same stories, different feel. Your choice is remembered.',
          style: t.body.copyWith(fontSize: 14, color: t.muted),
        ),
        const SizedBox(height: 20),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 16),
              Expanded(child: cards[1]),
            ],
          )
        else ...[
          cards[0],
          const SizedBox(height: 16),
          cards[1],
        ],
      ],
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final AppThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final current = context.t;
    final p = AppTheme.of(id);
    final name = p.copy.selectorLabel;
    final nb = current.isNotebook;
    final accent = nb ? current.accent : current.link;

    return Semantics(
      button: true,
      selected: selected,
      label: '$name theme${selected ? ', current' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(nb ? 18 : 0),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(nb ? 18 : 0),
            border: Border.all(
              color: selected ? accent : (nb ? current.hairline : current.ink),
              width: selected ? 3 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MiniPreview(p: p),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: current.button.copyWith(
                        fontSize: 16,
                        color: current.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, size: 20, color: accent),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _descriptions[id]!,
                style: current.caption.copyWith(color: current.muted),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tiny drawing of a page in theme [p], using that theme's own colors,
/// fonts and shapes.
class _MiniPreview extends StatelessWidget {
  const _MiniPreview({required this.p});
  final AppTheme p;

  @override
  Widget build(BuildContext context) {
    final nb = p.isNotebook;
    Widget bar(double w, {Color? color}) => Container(
      width: w,
      height: 5,
      decoration: BoxDecoration(
        color: color ?? p.muted.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(nb ? 3 : 0),
      ),
    );

    return ExcludeSemantics(
      child: Container(
        height: 168,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(nb ? 12 : 0),
          border: Border.all(color: nb ? p.hairline : p.ink, width: nb ? 1 : 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: nb ? p.hairline : p.ink),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    nb ? 'RL Notes' : 'DAILY BUGLE.',
                    style: p.headline.copyWith(fontSize: 11, height: 1),
                  ),
                  const Spacer(),
                  bar(22, color: p.ink.withValues(alpha: 0.5)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nb ? 'Notes on code,\ncollege and life.' : 'STAY CURIOUS.\nREAD BEYOND.',
                    style: p.headline.copyWith(fontSize: 15, height: 1.1),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(nb ? 10 : 0),
                      border: Border.all(
                        color: nb ? p.hairline : p.ink,
                        width: nb ? 1 : 1.5,
                      ),
                      boxShadow: nb
                          ? const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : [BoxShadow(color: p.ink, offset: const Offset(2, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(26, color: nb ? p.accent : p.link),
                        const SizedBox(height: 5),
                        bar(90),
                        const SizedBox(height: 4),
                        bar(60),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
