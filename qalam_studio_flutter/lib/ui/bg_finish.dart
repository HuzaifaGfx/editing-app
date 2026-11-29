/// Background finish strip (mockup fix #4, screen ㉖).
///
/// Shown right after the BG remover finishes. Row 1: background choices
/// (Transparent / White / Amber tint / Gradient / Photo). Row 2: shadow
/// presets (None / Soft / Floor / Floating) plus an Intensity slider.
///
/// This widget is selection state + callbacks only. The actual compositing
/// uses the existing export/canvas pipeline: the coordinator takes the
/// [BackgroundFinish] from [onFinishChanged] and composites the cutout
/// (transparent PNG from `removeBackgroundOffline`) onto the chosen
/// background when exporting. Nothing here writes pixels.
///
/// Wiring (coordinator):
/// ```dart
/// BackgroundFinishStrip(
///   cutoutBytes: result.pngBytes, // from removeBackgroundOffline
///   onFinishChanged: (choice) => _bgFinish = choice, // apply at export
/// )
/// ```
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';

const Color _amber = Color(0xFFF59E0B);

enum BackgroundChoice { transparent, white, amberTint, gradient, photo }

enum ShadowPreset { none, soft, floor, floating }

String _backgroundLabel(BackgroundChoice choice) {
  switch (choice) {
    case BackgroundChoice.transparent:
      return 'Transparent';
    case BackgroundChoice.white:
      return 'White';
    case BackgroundChoice.amberTint:
      return 'Amber tint';
    case BackgroundChoice.gradient:
      return 'Gradient';
    case BackgroundChoice.photo:
      return 'Photo';
  }
}

String _shadowLabel(ShadowPreset preset) {
  switch (preset) {
    case ShadowPreset.none:
      return 'None';
    case ShadowPreset.soft:
      return 'Soft';
    case ShadowPreset.floor:
      return 'Floor';
    case ShadowPreset.floating:
      return 'Floating';
  }
}

/// The coordinator's compositing input: which background, which shadow,
/// and how strong (0..100).
class BackgroundFinish {
  const BackgroundFinish({
    this.background = BackgroundChoice.transparent,
    this.shadow = ShadowPreset.soft,
    this.intensity = 55,
  });

  final BackgroundChoice background;
  final ShadowPreset shadow;
  final double intensity;

  BackgroundFinish copyWith({
    BackgroundChoice? background,
    ShadowPreset? shadow,
    double? intensity,
  }) {
    return BackgroundFinish(
      background: background ?? this.background,
      shadow: shadow ?? this.shadow,
      intensity: intensity ?? this.intensity,
    );
  }
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 12.0;
    final light = Paint()..color = const Color(0xFFFFFFFF);
    final dark = Paint()..color = const Color(0xFFE7E5E4);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      light,
    );
    var row = 0;
    for (var y = 0.0; y < size.height; y += cell, row++) {
      for (var x = (row.isEven ? 0.0 : cell); x < size.width; x += cell * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), dark);
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) => false;
}

class BackgroundFinishStrip extends StatefulWidget {
  const BackgroundFinishStrip({
    super.key,
    this.cutoutBytes,
    this.initialFinish = const BackgroundFinish(),
    required this.onFinishChanged,
  });

  /// Transparent PNG bytes from `removeBackgroundOffline`; null shows a
  /// placeholder cutout circle.
  final Uint8List? cutoutBytes;

  final BackgroundFinish initialFinish;

  /// Fires on every selection change. The coordinator composites at export.
  final void Function(BackgroundFinish choice) onFinishChanged;

  @override
  State<BackgroundFinishStrip> createState() => _BackgroundFinishStripState();
}

class _BackgroundFinishStripState extends State<BackgroundFinishStrip> {
  late BackgroundFinish _finish;

  @override
  void initState() {
    super.initState();
    _finish = widget.initialFinish;
  }

  void _update(BackgroundFinish next) {
    setState(() => _finish = next);
    widget.onFinishChanged(next);
  }

  Widget _backgroundSwatch(BackgroundChoice choice) {
    switch (choice) {
      case BackgroundChoice.transparent:
        return CustomPaint(painter: const _CheckerPainter());
      case BackgroundChoice.white:
        return Container(color: Colors.white);
      case BackgroundChoice.amberTint:
        return Container(color: const Color(0xFFFEF3C7));
      case BackgroundChoice.gradient:
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF59E0B), Color(0xFFBE123C)],
            ),
          ),
        );
      case BackgroundChoice.photo:
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0EA5E9), Color(0xFF134E4A)],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _backgroundSwatch(_finish.background),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: _finish.shadow == ShadowPreset.none
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(
                                      0.35 * (_finish.intensity / 100),
                                    ),
                                    blurRadius:
                                        _finish.shadow == ShadowPreset.soft
                                            ? 18
                                            : 10,
                                    offset: Offset(
                                      0,
                                      _finish.shadow == ShadowPreset.floating
                                          ? 14
                                          : 6,
                                    ),
                                  ),
                                ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: widget.cutoutBytes == null
                            ? Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFF59E0B),
                                      Color(0xFFB45309),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.person,
                                  size: 36,
                                  color: Colors.white,
                                ),
                              )
                            : Image.memory(
                                widget.cutoutBytes!,
                                fit: BoxFit.cover,
                                cacheWidth: 600,
                                cacheHeight: 600,
                              ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Cutout — ready to finish',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text(
              'Background',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'appears right after BG Remover',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF92400E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in BackgroundChoice.values)
              GestureDetector(
                onTap: () => _update(
                  _finish.copyWith(background: choice),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _finish.background == choice
                              ? _amber
                              : Colors.black12,
                          width: _finish.background == choice ? 2.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _backgroundSwatch(choice),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _backgroundLabel(choice),
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _finish.background == choice
                            ? const Color(0xFF92400E)
                            : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Shadow:',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final preset in ShadowPreset.values)
              ChoiceChip(
                label: Text(_shadowLabel(preset)),
                selected: _finish.shadow == preset,
                onSelected: (_) => _update(
                  _finish.copyWith(shadow: preset),
                ),
                selectedColor: _amber.withOpacity(0.18),
                labelStyle: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color:
                      _finish.shadow == preset ? const Color(0xFF92400E) : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(
              width: 64,
              child: Text(
                'Intensity',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _finish.intensity,
                min: 0,
                max: 100,
                activeColor: _amber,
                onChanged: (value) => _update(
                  _finish.copyWith(intensity: value),
                ),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '${_finish.intensity.round()}%',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
