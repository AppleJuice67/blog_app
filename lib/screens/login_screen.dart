import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../providers/auth_provider.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../widgets/bugle/bugle_text_field.dart';
import '../widgets/notebook/notebook_home_parts.dart';
import '../widgets/notebook/notebook_nav_bar.dart';
import '../widgets/web_painter.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isLoading = false;

  /// Notebook shows sign-in problems inline, under the fields.
  String? _error;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.t.isNotebook) return _buildNotebook(context);

    return Scaffold(
      backgroundColor: context.t.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;

            if (isWide) {
              return _buildWideLayout(context, constraints.maxHeight);
            }

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: _buildCompactLayout(context),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, double height) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 45, child: _buildEditorialPanel()),
          Expanded(
            flex: 55,
            child: Container(
              color: context.t.background,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 32,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildBackButton(context),
                                ),
                                const SizedBox(height: 20),
                                _buildFormCard(context),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCompactHeader(),
        Container(
          width: double.infinity,
          color: context.t.background,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _buildBackButton(context),
                  ),
                  const SizedBox(height: 20),
                  _buildFormCard(context),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactHeader() {
    return Container(
      height: 72,
      width: double.infinity,
      color: context.t.accent,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: WebPainter(color: Colors.white24)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: BugleLogo(light: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorialPanel() {
    return Container(
      color: context.t.accent,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: WebPainter(color: Colors.white24)),
          ),
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(48, 40, 48, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BugleLogo(light: true, size: 32),
                  const SizedBox(height: 96),
                  BugleEyebrow(
                    "THE DAILY BUGLE  /  EDITOR'S DESK",
                    color: context.t.surface,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'The next edition starts here.',
                    style: context.t.bodyLarge.copyWith(
                      color: context.t.surface,
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Sign in to write, edit and publish stories.',
                    style: context.t.body.copyWith(
                      color: context.t.surface,
                      fontSize: 17,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return TextButton.icon(
      onPressed: () => context.canPop() ? context.pop() : context.go('/'),
      icon: const Icon(Icons.arrow_back, size: 18),
      label: const Text('Back to the edition'),
      style: TextButton.styleFrom(
        alignment: Alignment.centerLeft,
        foregroundColor: context.t.muted,
        padding: EdgeInsets.zero,
        textStyle: context.t.body.copyWith(fontSize: 14),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: context.t.surface,
        border: Border.all(color: context.t.ink, width: 2),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: context.t.ink, offset: Offset(4, 4), blurRadius: 0),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BugleEyebrow('AUTHOR LOGIN'),
          const SizedBox(height: 12),
          Text(
            'Welcome back,\neditor.',
            style: context.t.bodyLarge.copyWith(
              color: context.t.ink,
              fontSize: 40,
              fontWeight: FontWeight.w600,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sign in to manage your stories.',
            style: context.t.body.copyWith(
              color: context.t.muted,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 26),
          BugleTextField(
            controller: emailController,
            label: 'Email address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 18),
          BugleTextField(
            controller: passwordController,
            label: 'Password',
            hint: 'Enter your password',
            obscure: true,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _forgotPassword,
              style: TextButton.styleFrom(
                foregroundColor: context.t.accent,
                padding: EdgeInsets.zero,
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: 12),
          BugleButton(
            label: 'Sign in',
            expanded: true,
            isLoading: _isLoading,
            onPressed: _submitLogin,
          ),
        ],
      ),
    );
  }

  Widget _buildNotebook(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final margin = notebookMargin(context);

    return Scaffold(
      backgroundColor: t.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            NotebookNavBar(
              isLoggedIn: false,
              isOwner: false,
              onStories: () => context.go('/'),
              onWriteStory: () {},
              onLogout: () {},
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, wide ? 88 : 32, 20, 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(wide ? 40 : 24),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(t.radiusFeatured),
                      border: Border.all(color: t.hairline),
                      boxShadow: t.cardShadow,
                    ),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              t.copy.loginTitle,
                              style: t.headline.copyWith(
                                fontSize: 32,
                                height: 1.1,
                                letterSpacing: -0.02 * 32,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Only the author can sign in to write and edit stories.',
                            style: t.body.copyWith(fontSize: 15, color: t.muted),
                          ),
                          const SizedBox(height: 20),
                          BugleTextField(
                            controller: emailController,
                            label: 'Email',
                            hint: 'you@example.com',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 20),
                          BugleTextField(
                            controller: passwordController,
                            label: 'Password',
                            hint: 'Your password',
                            obscure: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submitLogin(),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _forgotPassword,
                              style: TextButton.styleFrom(
                                foregroundColor: t.link,
                                minimumSize: const Size(44, 44),
                              ),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                          if (_error != null) ...[
                            Semantics(
                              liveRegion: true,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: t.errorBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _error!,
                                  style: t.caption.copyWith(color: t.error),
                                ),
                              ),
                            ),
                          ],
                          BugleButton(
                            label: 'Sign in',
                            expanded: true,
                            isLoading: _isLoading,
                            onPressed: _submitLogin,
                          ),
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: () =>
                                context.canPop() ? context.pop() : context.go('/'),
                            style: TextButton.styleFrom(
                              foregroundColor: t.link,
                              minimumSize: const Size(44, 44),
                              textStyle: t.button.copyWith(
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                            child: Text(t.copy.backLink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: NotebookFooter(isLoggedIn: false),
            ),
          ],
        ),
      ),
    );
  }

  /// Reports a sign-in problem: inline in Notebook, a snack bar in Bugle.
  void _problem(String message) {
    if (context.t.isNotebook) {
      setState(() => _error = message);
    } else {
      _toast(message);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  Future<void> _forgotPassword() async {
    final email = emailController.text.trim();
    if (!_validEmail(email)) {
      _toast('Enter your email address above, then tap "Forgot password?".');
      return;
    }
    try {
      await context.read<AuthProvider>().sendPasswordReset(email);
      if (!mounted) return;
      _toast('If that account exists, a reset link is on its way.');
    } catch (e) {
      if (!mounted) return;
      _toast(AuthProvider.friendlyError(e));
    }
  }

  Future<void> _submitLogin() async {
    if (_isLoading) return;

    final email = emailController.text.trim();
    final password = passwordController.text;
    if (!_validEmail(email)) {
      _problem('Please enter a valid email address.');
      return;
    }
    if (password.isEmpty) {
      _problem('Please enter your password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await context.read<AuthProvider>().login(
        email: email,
        password: password,
      );
      if (!mounted) return;

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    } catch (e) {
      if (!mounted) return;
      final wrong = e is AuthException && e.message.toLowerCase().contains('invalid login');
      _problem(wrong ? context.t.copy.loginError : AuthProvider.friendlyError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
