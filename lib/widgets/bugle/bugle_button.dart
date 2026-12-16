import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// The app's shared button. It reads the active theme, so it is a hard-edged
/// newspaper button in Bugle and a soft, flat one in Notebook.
class BugleButton extends StatelessWidget {
  const BugleButton({
    required this.label,
    required this.onPressed,
    this.variant = BugleButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expanded = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final BugleButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final nb = t.isNotebook;
    final spinnerColor = switch (variant) {
      BugleButtonVariant.primary => nb ? Colors.white : t.surface,
      BugleButtonVariant.secondary => t.ink,
      BugleButtonVariant.text => t.link,
    };
    final children = <Widget>[
      if (isLoading)
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(color: spinnerColor, strokeWidth: 2),
        )
      else if (icon != null)
        Icon(icon, size: 18),
      if (isLoading || icon != null) const SizedBox(width: 8),
      Text(label),
    ];
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );
    final callback = isLoading ? null : onPressed;
    final radius = BorderRadius.circular(nb ? t.radiusButton : 8);
    const padding = EdgeInsets.symmetric(horizontal: 24, vertical: 12);
    final notebookPadding = const EdgeInsets.symmetric(horizontal: 22);
    final minSize = nb ? const Size(44, 48) : null;

    final Widget button;
    switch (variant) {
      case BugleButtonVariant.primary:
        button = ElevatedButton(
          onPressed: callback,
          style: ElevatedButton.styleFrom(
            backgroundColor: t.accent,
            foregroundColor: nb ? Colors.white : t.surface,
            disabledBackgroundColor: nb ? t.accent.withValues(alpha: 0.5) : null,
            disabledForegroundColor: nb ? Colors.white : null,
            elevation: nb ? 0 : 6,
            shadowColor: t.ink,
            minimumSize: minSize,
            padding: nb ? notebookPadding : padding,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: nb ? BorderSide.none : BorderSide(color: t.ink, width: 2),
            ),
            textStyle: t.button,
          ),
          child: child,
        );
      case BugleButtonVariant.secondary:
        final side = nb
            ? BorderSide(color: t.hairline)
            : BorderSide(color: t.ink, width: 2);
        button = OutlinedButton(
          onPressed: callback,
          style: OutlinedButton.styleFrom(
            backgroundColor: t.surface,
            foregroundColor: t.ink,
            side: side,
            minimumSize: minSize,
            padding: nb ? notebookPadding : padding,
            shape: RoundedRectangleBorder(borderRadius: radius, side: side),
            textStyle: t.button,
          ),
          child: child,
        );
      case BugleButtonVariant.text:
        button = TextButton(
          onPressed: callback,
          style: TextButton.styleFrom(
            foregroundColor: t.link,
            minimumSize: minSize,
            textStyle: t.button,
          ),
          child: child,
        );
    }

    return SizedBox(width: expanded ? double.infinity : null, child: button);
  }
}

/// Selects the visual style of a [BugleButton].
enum BugleButtonVariant { primary, secondary, text }
