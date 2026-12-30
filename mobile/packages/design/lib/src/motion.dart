import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Everything here plays once and stops: no timers and no endless loops. A
/// person who turns animations off in the phone's settings sees none of it.
bool stillness(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Fades and slides its child up as it appears. [order] staggers a list.
class Entrance extends StatelessWidget {
  const Entrance({
    required this.child,
    this.order = 0,
    this.enabled = true,
    this.onDone,
    super.key,
  });
  final Widget child;
  final int order;

  /// Only read when first shown; turning it off later changes nothing.
  final bool enabled;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final wait = 70 * order;
    final total = wait + 420;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: enabled && !stillness(context) ? 0 : 1, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(wait / total, 1, curve: Curves.easeOutCubic),
      onEnd: onDone,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

/// Sinks a little while a finger is on it.
class Pressable extends StatefulWidget {
  const Pressable({required this.child, this.enabled = true, super.key});
  final Widget child;
  final bool enabled;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && !stillness(context) ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// A navy-to-blue banner with soap bubbles that drift into place.
class BubbleBanner extends StatelessWidget {
  const BubbleBanner({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Brand.navy, Color(0xFF16306B), Brand.blue],
          stops: [0, 0.6, 1],
        ),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: stillness(context) ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeOutCubic,
        child: Padding(padding: const EdgeInsets.all(22), child: child),
        builder: (context, t, child) => CustomPaint(
          painter: _Bubbles(t, Directionality.of(context)),
          child: child,
        ),
      ),
    ),
  );
}

class _Bubbles extends CustomPainter {
  _Bubbles(this.t, this.direction);
  final double t;
  final TextDirection direction;

  /// Position from the end and top as fractions, then radius and opacity.
  static const _all = [
    (0.02, 0.06, 70.0, 0.10),
    (0.26, 0.00, 26.0, 0.16),
    (0.10, 0.34, 14.0, 0.28),
    (0.00, 0.72, 46.0, 0.12),
    (0.34, 0.16, 8.0, 0.34),
    (0.92, 0.98, 60.0, 0.08),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, (end, top, radius, alpha)) in _all.indexed) {
      final x = direction == TextDirection.ltr ? 1 - end : end;
      final rise = (1 - t) * (60 + 18 * i);
      final centre = Offset(x * size.width, top * size.height + rise);
      final r = radius * (0.6 + 0.4 * t);
      final colour = i == 2 || i == 4 ? Brand.lime : Brand.white;
      canvas
        ..drawCircle(
          centre,
          r,
          Paint()..color = colour.withValues(alpha: alpha * t),
        )
        ..drawCircle(
          centre,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = colour.withValues(alpha: (alpha + 0.12) * t),
        );
    }
  }

  @override
  bool shouldRepaint(_Bubbles old) => old.t != t || old.direction != direction;
}
