// Grade 2 — spring-like motion helpers, stock Flutter only.
//
// No new packages: everything here is built on Flutter's own animation
// primitives (Curve, Cubic, AnimatedScale, PageRouteBuilder). The goal
// is one consistent feel across the app — a soft overshoot on presses
// and pushes, never a stiff linear slide.
//
// Usage:
//   // Press-down bounce on any tappable card or button:
//   SpringScale(onTap: _openEditor, child: MyCard())
//
//   // Push a screen with the standard slide + fade:
//   Navigator.of(context).push(QalamixPageRoute(page: const MyScreen()));
//
//   // Or animate anything else with the shared curves/durations:
//   AnimatedContainer(duration: QalamixSpring.standard, ...)

import 'package:flutter/material.dart';

/// Shared spring curves and durations for Qalamix motion.
///
/// The curves are deliberately gentle: a small overshoot that reads as
/// "springy" without the long wobble of [Curves.elasticOut] on full
/// screen transitions.
class QalamixSpring {
  QalamixSpring._();

  /// Bouncy spring with a visible overshoot. Best for small elements
  /// (press feedback, chips, toggles). Based on [Curves.elasticOut],
  /// which settles after a short overshoot.
  static const Curve spring = Curves.elasticOut;

  /// Snappy spring with a single quick overshoot and a fast settle.
  /// Best for buttons, cards, and page transitions. A custom cubic
  /// (overshoot past 1.0, then easing back) — cheaper than elastic
  /// and never wobbles.
  static const Curve springSnappy = Cubic(0.34, 1.4, 0.5, 1);

  /// Soft spring with a barely-there overshoot. Best for large
  /// surfaces (sheets, panels) where a big bounce would feel heavy.
  static const Curve springSoft = Cubic(0.22, 1.15, 0.36, 1);

  /// Quick micro-interaction (press feedback, dots, toggles).
  static const Duration fast = Duration(milliseconds: 200);

  /// Standard screen push / sheet duration.
  static const Duration standard = Duration(milliseconds: 300);

  /// Slow, deliberate motion (onboarding page changes, large reveals).
  static const Duration slow = Duration(milliseconds: 450);
}

/// Press-down scale with a spring back.
///
/// Wraps any child; on press it shrinks to [scale] (default 0.96) and
/// on release springs back with [QalamixSpring.springSnappy]. Works
/// with any [onTap] handler — it only adds the motion, it does not
/// swallow taps.
///
/// ```dart
/// SpringScale(
///   onTap: () => _openTemplate(template),
///   child: TemplateCard(template: template),
/// )
/// ```
class SpringScale extends StatefulWidget {
  const SpringScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
    this.duration = QalamixSpring.fast,
    this.curve = QalamixSpring.springSnappy,
  });

  /// The widget that scales on press.
  final Widget child;

  /// Fired on tap, like [GestureDetector.onTap]. Null means the child
  /// still gets press feedback but no tap action.
  final VoidCallback? onTap;

  /// Scale while pressed. 0.96 is a subtle press; go lower (0.92)
  /// only for large hero buttons.
  final double scale;

  /// How long the press-down and the spring-back take.
  final Duration duration;

  /// Curve for the spring-back. Defaults to [QalamixSpring.springSnappy].
  final Curve curve;

  @override
  State<SpringScale> createState() => _SpringScaleState();
}

class _SpringScaleState extends State<SpringScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() {
        _pressed = value;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: _setPressedFalse,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: widget.duration,
        curve: widget.curve,
        child: widget.child,
      ),
    );
  }

  void _setPressedFalse() => _setPressed(false);
}

/// Standard Qalamix screen transition: slide in from the right with a
/// fade, ~300ms, spring curve. Use for screen pushes so every route
/// feels the same.
///
/// ```dart
/// Navigator.of(context).push(
///   QalamixPageRoute(page: const TemplatesScreen()),
/// );
/// ```
class QalamixPageRoute<T> extends PageRouteBuilder<T> {
  QalamixPageRoute({
    required Widget page,
    Duration duration = QalamixSpring.standard,
    Curve curve = QalamixSpring.springSoft,
    super.settings,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: duration,
          reverseTransitionDuration: const Duration(milliseconds: 250),
          transitionsBuilder: (_, animation, __, child) {
            final CurveTween curveTween = CurveTween(curve: curve);
            final Animation<double> curved =
                animation.drive(curveTween);
            final Animation<Offset> slide = Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(curved);
            final Animation<double> fade = Tween<double>(
              begin: 0,
              end: 1,
            ).animate(curved);
            return SlideTransition(
              position: slide,
              child: FadeTransition(
                opacity: fade,
                child: child,
              ),
            );
          },
        );
}
