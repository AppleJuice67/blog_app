import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'bugle_button.dart';
import 'bugle_eyebrow.dart';
import 'bugle_text_field.dart';

/// Presents the newsletter signup preview.
class BugleNewsletterCard extends StatefulWidget {
  const BugleNewsletterCard({super.key});

  @override
  State<BugleNewsletterCard> createState() => _BugleNewsletterCardState();
}

class _BugleNewsletterCardState extends State<BugleNewsletterCard> {
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BugleEyebrow('NEWSLETTER'),
          const SizedBox(height: 8),
          Text(
            'Your next good read, delivered.',
            style: AppTextStyles.headline,
          ),
          const SizedBox(height: 8),
          Text(
            'A thoughtful selection of stories. Straight to your inbox.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final field = BugleTextField(
                controller: _emailController,
                label: 'Your email address',
                keyboardType: TextInputType.emailAddress,
              );
              final button = BugleButton(
                label: 'Subscribe',
                expanded: constraints.maxWidth < 600,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Newsletter signups are coming soon.'),
                    ),
                  );
                },
              );
              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [field, const SizedBox(height: 12), button],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 12),
                  button,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            'No noise. Just stories. Unsubscribe anytime.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
