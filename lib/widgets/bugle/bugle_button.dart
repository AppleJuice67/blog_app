import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';


/// A reusable button styled for The Daily Bugle.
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
    final spinnerColor = switch (variant) {
      BugleButtonVariant.primary => context.t.surface,
      BugleButtonVariant.secondary => context.t.ink,
      BugleButtonVariant.text => context.t.link,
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

    final Widget button;
    switch (variant) {
      case BugleButtonVariant.primary:
        button = ElevatedButton(
          onPressed: callback,
          style: ElevatedButton.styleFrom(
            backgroundColor: context.t.accent,
            foregroundColor: context.t.surface,
            elevation: 6,
            shadowColor: context.t.ink,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: context.t.ink, width: 2),
            ),
            textStyle: context.t.button,
          ),
          child: child,
        );
      case BugleButtonVariant.secondary:
        button = OutlinedButton(
          onPressed: callback,
          style: OutlinedButton.styleFrom(
            backgroundColor: context.t.surface,
            foregroundColor: context.t.ink,
            side: BorderSide(color: context.t.ink, width: 2),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: context.t.ink, width: 2),
            ),
            textStyle: context.t.button,
          ),
          child: child,
        );
      case BugleButtonVariant.text:
        button = TextButton(
          onPressed: callback,
          style: TextButton.styleFrom(
            foregroundColor: context.t.link,
            textStyle: context.t.button,
          ),
          child: child,
        );
    }

    return SizedBox(width: expanded ? double.infinity : null, child: button);
  }
}

/// Selects the visual style of a [BugleButton].
enum BugleButtonVariant { primary, secondary, text }
