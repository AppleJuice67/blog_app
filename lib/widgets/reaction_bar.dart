import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/story_reactions.dart';

/// A heart under a story. Shows nothing when reactions are off for the story
/// or the database is not set up for them.
class ReactionBar extends StatefulWidget {
  const ReactionBar({required this.postId, this.allowed = true, super.key});

  final int postId;
  final bool allowed;

  @override
  State<ReactionBar> createState() => _ReactionBarState();
}

class _ReactionBarState extends State<ReactionBar> {
  ReactionInfo? _info;
  bool _busy = false;
  bool _pop = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ReactionBar old) {
    super.didUpdateWidget(old);
    if (old.postId != widget.postId) {
      _info = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (!widget.allowed) return;
    final id = widget.postId;
    final info = await StoryReactions.info(id);
    if (mounted && id == widget.postId) setState(() => _info = info);
  }

  Future<void> _tap() async {
    final before = _info;
    if (before == null || _busy) return;
    _busy = true;
    // Show the change at once; the database answer replaces it a moment later.
    setState(() {
      _info = before.flipped();
      _pop = true;
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _pop = false);
    });
    final saved = await StoryReactions.toggle(widget.postId);
    _busy = false;
    if (!mounted) return;
    if (saved == null) {
      setState(() => _info = before);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save your heart. Try again.")),
      );
    } else {
      setState(() => _info = saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (!widget.allowed || info == null) return const SizedBox.shrink();
    final t = context.t;
    final mine = info.mine;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(t.isNotebook ? 999 : 0);
    final fill = mine
        ? (t.isNotebook ? t.accentSoft : t.accent)
        : Colors.transparent;
    final fg = mine && t.isBugle ? t.onAccent : (mine ? t.accent : t.ink);
    final label = info.count == 0
        ? 'Love this'
        : (info.count == 1 ? '1 loved this' : '${info.count} loved this');

    return Semantics(
      button: true,
      toggled: mine,
      label: mine ? 'Remove your heart. $label' : 'Heart this story. $label',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: _tap,
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: Border.all(
                color: mine && t.isNotebook
                    ? t.accent
                    : (t.isNotebook ? t.hairline : t.ink),
                width: t.isBugle ? 2 : 1,
              ),
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    scale: _pop ? 1.4 : 1,
                    curve: Curves.easeOutBack,
                    child: Icon(
                      mine ? Icons.favorite : Icons.favorite_border,
                      size: 20,
                      color: mine && t.isNotebook ? t.accent : fg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: t.caption.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
