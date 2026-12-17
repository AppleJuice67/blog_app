import 'package:flutter/material.dart';

const kDoodlesAsset = 'assets/images/doodles.png';

/// The notebook mascot with doodles around it (note card, coffee, lightbulb), shown next
/// to the home headline. Floats gently unless the device asks for less motion.
class DoodleStickers extends StatefulWidget {
  const DoodleStickers({super.key});

  @override
  State<DoodleStickers> createState() => _DoodleStickersState();
}

class _DoodleStickersState extends State<DoodleStickers>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -6 * Curves.easeInOut.transform(_c.value)),
          child: child,
        ),
        // The picture has empty margin at the bottom; crop it away.
        child: ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 720 / 900,
            child: Image.asset(kDoodlesAsset, fit: BoxFit.fitWidth),
          ),
        ),
      ),
    );
  }
}
