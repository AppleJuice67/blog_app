import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Notebook's top bar: logo mark, "Stories" link and, for the author only,
/// "Write a story" and "Log out". On phones the links move into a menu.
class NotebookNavBar extends StatelessWidget {
  const NotebookNavBar({
    required this.isLoggedIn,
    required this.isOwner,
    required this.onStories,
    required this.onWriteStory,
    required this.onLogout,
    super.key,
  });

  final bool isLoggedIn;
  final bool isOwner;
  final VoidCallback onStories;
  final VoidCallback onWriteStory;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;

    return Container(
      height: wide ? 76 : 64,
      decoration: BoxDecoration(
        color: t.background,
        border: Border(bottom: BorderSide(color: t.hairline)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kNotebookMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: wide ? 64 : 20),
            child: Row(
              children: [
                const NotebookLogo(),
                const Spacer(),
                if (wide) ...[
                  _NavLink(label: t.copy.navFeed, active: true, onTap: onStories),
                  if (isOwner) ...[
                    const SizedBox(width: 36),
                    _NavLink(label: 'Write a story', onTap: onWriteStory),
                  ],
                  if (isLoggedIn) ...[
                    const SizedBox(width: 36),
                    _NavLink(label: 'Log out', onTap: onLogout),
                  ],
                ] else
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'Open menu',
                    icon: Icon(Icons.menu, color: t.ink, size: 24),
                    iconSize: 24,
                    constraints: const BoxConstraints(minWidth: 200),
                    onSelected: (action) => action(),
                    itemBuilder: (context) => [
                      PopupMenuItem(value: onStories, child: Text(t.copy.navFeed)),
                      if (isOwner)
                        PopupMenuItem(
                          value: onWriteStory,
                          child: const Text('Write a story'),
                        ),
                      if (isLoggedIn)
                        PopupMenuItem(value: onLogout, child: const Text('Log out')),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Widest the Notebook layout grows; content is centred beyond this.
const double kNotebookMaxWidth = 1440;

class NotebookLogo extends StatelessWidget {
  const NotebookLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Semantics(
      label: t.copy.brand,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.ink,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'N',
                style: t.headline.copyWith(
                  fontSize: 17,
                  height: 1,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              t.copy.brand,
              style: t.headline.copyWith(
                fontSize: wide ? 22 : 20,
                height: 1.2,
                letterSpacing: -0.01 * 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({required this.label, required this.onTap, this.active = false});

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? t.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: t.button.copyWith(
              fontWeight: FontWeight.w500,
              color: active ? t.ink : t.muted,
            ),
          ),
        ),
      ),
    );
  }
}
