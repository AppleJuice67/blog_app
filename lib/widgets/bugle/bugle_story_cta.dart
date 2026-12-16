import 'package:flutter/material.dart';

import 'bugle_button.dart';
import 'bugle_eyebrow.dart';
import '../../theme/app_theme.dart';

/// Prompt shown only to the author, at the bottom of the front page.
class BugleStoryCta extends StatelessWidget {
  const BugleStoryCta({required this.onWriteStory, super.key});

  final VoidCallback onWriteStory;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.t.surface,
        border: Border.all(color: context.t.ink, width: 2),
        boxShadow: [
          BoxShadow(color: context.t.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BugleEyebrow('EDITOR\'S DESK'),
          const SizedBox(height: 8),
          Text('Ready for the next edition?', style: context.t.headline),
          const SizedBox(height: 8),
          Text(
            'Write a new update, story or project note.',
            style: context.t.body,
          ),
          const SizedBox(height: 20),
          BugleButton(label: 'Write a story', onPressed: onWriteStory),
        ],
      ),
    );
  }
}
