import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../widgets/bugle/bugle_text_field.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/web_painter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isLoading = false;
  bool _acceptedTerms = false;

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.newsprint,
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
              color: AppColors.newsprint,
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
          color: AppColors.newsprint,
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
      color: AppColors.spideyRed,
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
      color: AppColors.spideyRed,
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
                  const BugleEyebrow(
                    "THE DAILY BUGLE  /  READER'S EDITION",
                    color: AppColors.paper,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Your stories, saved. Your perspective, welcome.',
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.paper,
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Read, react, and share stories that deserve to be heard. '
                    'Your next chapter starts here.',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.paper,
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
      onPressed: () => context.pop(),
      icon: const Icon(Icons.arrow_back, size: 18),
      label: const Text('Back to the edition'),
      style: TextButton.styleFrom(
        alignment: Alignment.centerLeft,
        foregroundColor: AppColors.mutedText,
        padding: EdgeInsets.zero,
        textStyle: AppTextStyles.body.copyWith(fontSize: 14),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4), blurRadius: 0),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BugleEyebrow('JOIN THE EDITION'),
          const SizedBox(height: 12),
          Text(
            'Every perspective has a place here.',
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.ink,
              fontSize: 38,
              fontWeight: FontWeight.w600,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Create your free account to save stories, join the conversation, '
            'and share your perspective.',
            style: AppTextStyles.body.copyWith(
              color: AppColors.mutedText,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 26),
          BugleTextField(
            controller: usernameController,
            label: 'Username',
            hint: 'Choose a username',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 18),
          BugleTextField(
            controller: emailController,
            label: 'Email address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 18),
          BugleTextField(
            controller: passwordController,
            label: 'Password',
            hint: 'Create a password',
            helperText: 'Use at least 8 characters.',
            obscure: true,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _acceptedTerms,
                onChanged: (value) {
                  setState(() {
                    _acceptedTerms = value ?? false;
                  });
                },
                activeColor: AppColors.spideyRed,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text.rich(
                    TextSpan(
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.mutedText,
                        fontSize: 14,
                      ),
                      children: [
                        const TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms of service',
                          style: TextStyle(color: AppColors.spideyRed),
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy policy.',
                          style: TextStyle(color: AppColors.spideyRed),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BugleButton(
            label: 'Create account',
            expanded: true,
            isLoading: _isLoading,
            onPressed: _acceptedTerms ? _submitRegister : null,
          ),
          const SizedBox(height: 12),
          const BugleWebDivider(),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Already part of the edition?',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.mutedText,
                  fontSize: 14,
                ),
              ),
              BugleButton(
                label: 'Sign in',
                variant: BugleButtonVariant.text,
                onPressed: () => context.push('/login'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _submitRegister() async {
    if (_isLoading || !_acceptedTerms) return;

    final messenger = ScaffoldMessenger.of(context);
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    String? problem;
    if (username.length < 3) {
      problem = 'Pick a username with at least 3 characters.';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      problem = 'Please enter a valid email address.';
    } else if (password.length < 6) {
      problem = 'Your password needs at least 6 characters.';
    }
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final signedIn = await context.read<AuthProvider>().register(
        email: email,
        password: password,
        username: username,
      );
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            signedIn
                ? 'Welcome to the Daily Bugle, $username!'
                : 'Almost there: check your email to confirm your account, then sign in.',
          ),
        ),
      );

      // Land on the front page when signed in; otherwise on the login page.
      if (signedIn) {
        context.go('/');
      } else {
        context.go('/login');
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(AuthProvider.friendlyError(e))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
