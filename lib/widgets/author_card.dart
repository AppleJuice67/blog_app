import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'notebook/rl_mark.dart';

/// The one-line bio under the author's name at the end of every story.
/// Change this text to change it everywhere.
const String kAuthorBio = 'My projects, career, ideas and perspectives.';

/// "Written by" card that closes a story, with a link to every entry.
class AuthorCard extends StatelessWidget {
  const AuthorCard({required this.name, super.key});

  final String name;

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return context.t.isNotebook ? _notebook(context) : _bugle(context);
  }

  Widget _allEntries(BuildContext context, String label) {
    final t = context.t;
    return TextButton(
      onPressed: () => context.push('/journal'),
      style: TextButton.styleFrom(
        foregroundColor: t.link,
        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
        minimumSize: const Size(44, 44),
      ),
      child: Text(
        label,
        style: t.isNotebook
            ? t.caption.copyWith(color: t.link, fontWeight: FontWeight.w600)
            : t.button.copyWith(color: t.link),
      ),
    );
  }

  Widget _notebook(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.hairline),
        borderRadius: BorderRadius.circular(t.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RlMark(size: 52),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Written by ', style: t.caption),
                      TextSpan(
                        text: name,
                        style: t.headline.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kAuthorBio,
                  style: t.body.copyWith(fontSize: 15, color: t.muted),
                ),
                _allEntries(context, 'See all entries →'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bugle(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.ink, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            color: t.ink,
            child: Text(
              initials(name),
              style: t.headline.copyWith(
                fontSize: 26,
                height: 1,
                color: t.background,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ABOUT THE REPORTER', style: t.eyebrow),
                const SizedBox(height: 4),
                Text(name, style: t.headline.copyWith(fontSize: 24)),
                const SizedBox(height: 2),
                Text(kAuthorBio, style: t.body),
                _allEntries(context, 'See the full archive →'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
