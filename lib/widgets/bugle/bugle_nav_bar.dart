import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../web_painter.dart';
import 'bugle_logo.dart';

/// Provides responsive navigation for The Daily Bugle.
class BugleNavBar extends StatelessWidget {
  const BugleNavBar({
    required this.isLoggedIn,
    required this.onLatestStories,
    required this.onWriteStory,
    required this.onLogin,
    required this.onJoin,
    required this.onLogout,
    super.key,
  });

  final bool isLoggedIn;
  final VoidCallback onLatestStories;
  final VoidCallback onWriteStory;
  final VoidCallback onLogin;
  final VoidCallback onJoin;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(bottom: BorderSide(color: AppColors.ink, width: 3)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              child: CustomPaint(painter: WebPainter(color: Colors.black12)),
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
                          if (!isLoggedIn)
                            TextButton(
                              onPressed: onLogin,
                              style: _linkStyle,
                              child: const Text('Log in'),
                            ),
                          PopupMenuButton<_NavAction>(
                            tooltip: 'Open navigation menu',
                            icon: const Icon(Icons.menu, color: AppColors.ink),
                            onSelected: _handleAction,
                            itemBuilder: (context) => _menuItems(),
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
                          style: _linkStyle,
                          child: const Text('Latest stories'),
                        ),
                        TextButton(
                          onPressed: onWriteStory,
                          style: _linkStyle,
                          child: const Text('Write a story'),
                        ),
                        if (!isLoggedIn) ...[
                          TextButton(
                            onPressed: onLogin,
                            style: _linkStyle,
                            child: const Text('Log in'),
                          ),
                          const SizedBox(width: 8),
                          _joinButton(),
                        ] else
                          TextButton(
                            onPressed: onLogout,
                            style: _linkStyle,
                            child: const Text('Log out'),
                          ),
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
      const PopupMenuItem(
        value: _NavAction.writeStory,
        child: Text('Write a story'),
      ),
      if (!isLoggedIn) ...[
        const PopupMenuItem(value: _NavAction.login, child: Text('Log in')),
        const PopupMenuItem(
          value: _NavAction.join,
          child: Text('Join the edition'),
        ),
      ] else
        const PopupMenuItem(value: _NavAction.logout, child: Text('Log out')),
    ];
  }

  void _handleAction(_NavAction action) {
    switch (action) {
      case _NavAction.latestStories:
        onLatestStories();
      case _NavAction.writeStory:
        onWriteStory();
      case _NavAction.login:
        onLogin();
      case _NavAction.join:
        onJoin();
      case _NavAction.logout:
        onLogout();
    }
  }

  Widget _joinButton() {
    return ElevatedButton(
      onPressed: onJoin,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.spideyBlue,
        foregroundColor: AppColors.paper,
        elevation: 4,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.ink, width: 2),
        ),
        textStyle: AppTextStyles.button,
      ),
      child: const Text('Join the edition'),
    );
  }

  ButtonStyle get _linkStyle => TextButton.styleFrom(
    foregroundColor: AppColors.ink,
    textStyle: AppTextStyles.button,
  );
}

enum _NavAction { latestStories, writeStory, login, join, logout }
