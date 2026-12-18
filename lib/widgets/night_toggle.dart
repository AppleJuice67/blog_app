import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

/// Round (RL Notes) or square (Bugle) button that switches night mode. In
/// night mode it uses the accent colour for the sun and its outline, so it
/// stays easy to spot on a dark page.
class NightToggle extends StatelessWidget {
  const NightToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final nb = t.isNotebook;
    final night = t.night;
    final label = night ? 'Switch to day mode' : 'Switch to night mode';
    final line = night ? t.accent : (nb ? t.hairline : t.ink);

    void toggle() {
      final box = context.findRenderObject();
      Offset? origin;
      if (box is RenderBox && box.hasSize) {
        origin = box.localToGlobal(box.size.center(Offset.zero));
      }
      context.read<ThemeController>().toggleNight(origin: origin);
    }

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: toggle,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: toggle,
          customBorder: nb ? const CircleBorder() : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.surface,
                  shape: nb ? BoxShape.circle : BoxShape.rectangle,
                  border: Border.all(
                    color: line,
                    width: nb ? (night ? 1.5 : 1) : 2,
                  ),
                  boxShadow: nb
                      ? null
                      : [BoxShadow(color: line, offset: const Offset(2, 2))],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, anim) => RotationTransition(
                    turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    night ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    key: ValueKey(night),
                    size: 20,
                    color: night ? t.accent : t.ink,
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
