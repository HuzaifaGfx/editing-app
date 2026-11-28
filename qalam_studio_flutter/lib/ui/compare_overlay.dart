// Grade 2 — hold-to-compare overlay (mockup: Enhance / BG Remover).
//
// Press-and-hold on the canvas shows the ORIGINAL photo; releasing
// returns to the edited version. After Enhance or BG Remover runs, a
// "Hold to compare" pill shows for 3 seconds.
//
// This widget does NO image processing — it only swaps which of the two
// child widgets is visible. Both children stay in the tree (stacked),
// so the layout never jumps when the user holds or releases.
//
// Usage — wrap the editor canvas / preview:
// ```dart
// CompareOverlay(
//   edited: Image.file(editedFile, fit: BoxFit.contain),
//   original: Image.file(originalFile, fit: BoxFit.contain),
//   showHint: _justEnhanced, // true right after Enhance / BG remover
//   onHoldChanged: (holding) {
//     // optional: hide toolbars while the user is comparing
//   },
// )
// ```
// Or, to compare any two widgets (not just images), pass them as
// [edited] and [original] — both are plain [Widget]s.
//
// NOTE: the hold uses Flutter's long-press gesture, so the original
// appears after the platform long-press delay (~500ms). That delay is
// what keeps a normal tap / drag on the canvas from flashing the
// original by accident.

import 'dart:async';

import 'package:flutter/material.dart';

/// Hold-to-compare wrapper: long-press shows [original], release shows
/// [edited] again.
class CompareOverlay extends StatefulWidget {
  const CompareOverlay({
    super.key,
    required this.edited,
    required this.original,
    this.showHint = false,
    this.hintDuration = const Duration(seconds: 3),
    this.hintText = '👆 Hold to compare — see the original',
    this.onHoldChanged,
  });

  /// The edited version — visible normally and after release.
  final Widget edited;

  /// The original version — visible only while holding.
  final Widget original;

  /// Set true right after Enhance / BG Remover runs. The hint pill
  /// then shows for [hintDuration] (3s per the mockup) and fades out
  /// on its own. Set it back to false afterwards, or leave it — the
  /// pill only re-appears when it flips from false to true again.
  final bool showHint;

  /// How long the hint pill stays visible. Defaults to 3 seconds.
  final Duration hintDuration;

  /// Text of the hint pill.
  final String hintText;

  /// Called with true when the user starts holding (original shown)
  /// and false when they release (edited shown again).
  final ValueChanged<bool>? onHoldChanged;

  @override
  State<CompareOverlay> createState() => _CompareOverlayState();
}

class _CompareOverlayState extends State<CompareOverlay> {
  bool _holding = false;
  bool _hintVisible = false;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _maybeShowHint();
  }

  @override
  void didUpdateWidget(CompareOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showHint && !oldWidget.showHint) {
      _maybeShowHint();
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  /// Shows the hint pill for [CompareOverlay.hintDuration], then hides
  /// it. Calling again while it is visible restarts the timer.
  void _maybeShowHint() {
    if (!widget.showHint) {
      return;
    }
    _hintTimer?.cancel();
    setState(() {
      _hintVisible = true;
    });
    _hintTimer = Timer(widget.hintDuration, () {
      if (mounted) {
        setState(() {
          _hintVisible = false;
        });
      }
    });
  }

  void _setHolding(bool value) {
    if (_holding == value) {
      return;
    }
    setState(() {
      _holding = value;
    });
    widget.onHoldChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => _setHolding(true),
      onLongPressEnd: (_) => _setHolding(false),
      onLongPressCancel: () => _setHolding(false),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          widget.edited,
          AnimatedOpacity(
            opacity: _holding ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            child: widget.original,
          ),
          // Hint pill, top-centre, auto-hides after 3 seconds.
          // Kept in the tree so it can fade out instead of vanishing.
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  opacity: _hintVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1917).withOpacity(0.85),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.hintText,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
