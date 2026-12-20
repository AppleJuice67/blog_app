import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme_selector.dart';
import '../web_painter.dart';
import '../night_toggle.dart';
import 'bugle_logo.dart';
import '../../theme/app_theme.dart';

/// Provides responsive navigation for The Daily Bugle.
///
/// Visitors only see "Latest stories". The author also sees "Write a story"
/// and "Log out" once signed in.
class BugleNavBar extends StatelessWidget {
  const BugleNavBar({
    required this.isLoggedIn,
    required this.isOwner,
    required this.onLatestStories,
    required this.onWriteStory,
    required this.onLogout,
    super.key,
  });

  final bool isLoggedIn;
  final bool isOwner;
  final VoidCallback onLatestStories;
  final VoidCallback onWriteStory;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.t.surface,
        border: Border(bottom: BorderSide(color: context.t.ink, width: 3)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              child: CustomPaint(
                painter: WebPainter(
                  color: context.t.ink.withValues(alpha: 0.07),
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 700) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const BugleLogo(size: 32),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const NightToggle(),
                              PopupMenuButton<_NavAction>(
                                tooltip: 'Open navigation menu',
                                icon: Icon(Icons.menu, color: context.t.ink),
                                onSelected: (a) => _handleAction(context, a),
                                itemBuilder: (context) => _menuItems(),
                              ),
                            ],
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        const BugleLogo(size: 32),
                        const Spacer(),
                        TextButton(
                          onPressed: onLatestStories,
                          style: _linkStyle(context),
                          child: const Text('Latest stories'),
                        ),
                        TextButton(
                          onPressed: () => context.push('/journal'),
                          style: _linkStyle(context),
                          child: const Text('Archive'),
                        ),
                        if (isOwner)
                          TextButton(
                            onPressed: onWriteStory,
                            style: _linkStyle(context),
                            child: const Text('Write a story'),
                          ),
                        if (isLoggedIn)
                          TextButton(
                            onPressed: onLogout,
                            style: _linkStyle(context),
                            child: const Text('Log out'),
                          ),
                        const SizedBox(width: 12),
                        const ThemeSelector(),
                        const SizedBox(width: 10),
                        const NightToggle(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PopupMenuEntry<_NavAction>> _menuItems() {
    return [
      const PopupMenuItem(
        value: _NavAction.latestStories,
        child: Text('Latest stories'),
      ),
      const PopupMenuItem(value: _NavAction.archive, child: Text('Archive')),
      if (isOwner)
        const PopupMenuItem(
          value: _NavAction.writeStory,
          child: Text('Write a story'),
        ),
      if (isLoggedIn)
        const PopupMenuItem(value: _NavAction.logout, child: Text('Log out')),
      const PopupMenuDivider(),
      const ThemeMenuEntry<_NavAction>(),
    ];
  }

  void _handleAction(BuildContext context, _NavAction action) {
    switch (action) {
      case _NavAction.latestStories:
        onLatestStories();
      case _NavAction.archive:
        context.push('/journal');
      case _NavAction.writeStory:
        onWriteStory();
      case _NavAction.logout:
        onLogout();
    }
  }

  ButtonStyle _linkStyle(BuildContext context) => TextButton.styleFrom(
    foregroundColor: context.t.ink,
    textStyle: context.t.button,
  );
}

enum _NavAction { latestStories, archive, writeStory, logout }
