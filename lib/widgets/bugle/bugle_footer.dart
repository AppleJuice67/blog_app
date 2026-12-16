import 'package:flutter/material.dart';

import 'bugle_logo.dart';

/// Displays the simple Daily Bugle site footer.
class BugleFooter extends StatelessWidget {
  const BugleFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 12,
        children: const [
          BugleLogo(size: 26),
          Text('Independent voices. A clearer perspective.'),
          Text('About'),
          Text('Guidelines'),
          Text('Privacy'),
          Text('© 2026 Daily Bugle'),
        ],
      ),
    );
  }
}
