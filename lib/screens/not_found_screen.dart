import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../widgets/notebook/notebook_home_parts.dart';
import '../widgets/notebook/notebook_nav_bar.dart';

/// Which message a [NotFoundScreen] shows in the Notebook theme.
enum NotFoundKind { page, story, privateDesk }

/// Shown for unknown routes, stories that no longer exist, and the author's
/// desk when a visitor opens it.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({
    super.key,
    this.kind = NotFoundKind.page,
    this.headline = 'Story pulled from the presses.',
    this.message = "We couldn't find the page you were looking for.",
  });

  final NotFoundKind kind;

  /// Bugle wording (Notebook uses its own copy for each [kind]).
  final String headline;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (context.t.isNotebook) return _buildNotebook(context);

    return Scaffold(
      backgroundColor: context.t.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: context.t.surface,
                  border: Border.all(color: context.t.ink, width: 2),
                  boxShadow: [
                    BoxShadow(color: context.t.ink, offset: Offset(4, 4)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BugleLogo(size: 32),
                    const SizedBox(height: 20),
                    const BugleEyebrow('ERROR 404 · EXTRA! EXTRA!'),
                    const SizedBox(height: 12),
                    Text(headline, style: context.t.display),
                    const SizedBox(height: 8),
                    Text(message, style: context.t.body),
                    const SizedBox(height: 20),
                    BugleButton(
                      label: 'Back to the front page',
                      onPressed: () => context.go('/'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotebook(BuildContext context) {
    final t = context.t;
    final auth = context.watch<AuthProvider>();
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final margin = notebookMargin(context);

    final (big, title, body) = switch (kind) {
      NotFoundKind.privateDesk => (
        'Shh',
        t.copy.privateDeskTitle,
        'Only the author can see this page. If that is you, sign in to continue.',
      ),
      NotFoundKind.story => (
        '404',
        'This story has been pulled',
        'It may have been deleted, or the link is wrong. Let\'s get you back.',
      ),
      NotFoundKind.page => (
        '404',
        t.copy.notFoundTitle,
        'The story you are looking for may have moved or never existed. Let\'s get you back.',
      ),
    };
    final toLogin = kind == NotFoundKind.privateDesk && !auth.isLoggedIn;

    return Scaffold(
      backgroundColor: t.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            NotebookNavBar(
              isLoggedIn: auth.isLoggedIn,
              isOwner: auth.isOwner,
              onStories: () => context.go('/'),
              onWriteStory: () => context.go('/create-post'),
              onLogout: auth.logout,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margin, wide ? 72 : 32, margin, wide ? 96 : 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      vertical: wide ? 56 : 40,
                      horizontal: wide ? 40 : 24,
                    ),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(t.radiusFeatured),
                      border: Border.all(color: t.hairline),
                      boxShadow: t.cardShadow,
                    ),
                    child: Column(
                      children: [
                        ExcludeSemantics(
                          child: Stack(
                            children: [
                              Text(
                                big,
                                style: t.display.copyWith(
                                  fontSize: 96,
                                  height: 1,
                                  letterSpacing: -0.03 * 96,
                                  foreground: Paint()
                                    ..style = PaintingStyle.stroke
                                    ..strokeWidth = 2
                                    ..color = t.accent,
                                ),
                              ),
                              Text(
                                big,
                                style: t.display.copyWith(
                                  fontSize: 96,
                                  height: 1,
                                  letterSpacing: -0.03 * 96,
                                  color: t.accentSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: t.headline.copyWith(fontSize: wide ? 32 : 26),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: Text(
                            body,
                            textAlign: TextAlign.center,
                            style: t.body.copyWith(fontSize: 17, color: t.muted),
                          ),
                        ),
                        const SizedBox(height: 22),
                        BugleButton(
                          label: toLogin ? 'Author login' : t.copy.backLink,
                          onPressed: () => toLogin ? context.push('/login') : context.go('/'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: NotebookFooter(isLoggedIn: auth.isLoggedIn),
            ),
          ],
        ),
      ),
    );
  }
}
