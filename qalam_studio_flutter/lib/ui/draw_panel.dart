/// Draw / doodle brush panel (mockup watch-list item, for the editor
/// rail's Draw tool).
///
/// Freehand drawing canvas: finger strokes, colour picker, brush-size
/// slider, undo stroke, clear. Strokes are drawn live in the panel and
/// reported via [onStrokesDone].
///
/// Schema finding — read from `lib/models/design_project.dart` and
/// `lib/engine/layer_canvas.dart` before writing this: [DesignLayer] has
/// only three kinds (`LayerType.text | image | shape`), and the canvas
/// renderer only draws shapes whose `shapeKind` is one of `rect`,
/// `circle`, `arrow`, `double_arrow`, `triangle`, `star`, `line`,
/// `rounded`. There is NO freehand / path layer kind and no points field,
/// so strokes CANNOT be saved into a `.qalamix.json` project without a
/// schema change — and this track must not touch the schema. The panel
/// therefore keeps strokes in memory for the session and reports them; the
/// coordinator must NOT write them into the project file. Saving strokes
/// is a 3 Dec decision (new layer kind + renderer support).
///
/// Wiring (coordinator):
/// ```dart
/// DrawPanel(
///   imageBytes: photoBytes, // optional background photo to draw on
///   onStrokesDone: (strokes) => holdStrokesInMemory(strokes),
///   onClose: () => closeDrawTool(),
/// )
/// ```
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';

const Color _amber = Color(0xFFF59E0B);

/// One freehand stroke. [points] are fractional (0..1) across the drawing
/// area, so strokes survive a canvas resize.
class Stroke {
  const Stroke({
    required this.points,
    required this.color,
    required this.width,
  });

  final List<Offset> points;
  final Color color;
  final double width;
}

class _StrokesPainter extends CustomPainter {
  const _StrokesPainter({required this.strokes, this.current});

  final List<Stroke> strokes;
  final Stroke? current;

  void _drawStroke(Canvas canvas, Stroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (final point in stroke.points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        stroke.width / 2,
        Paint()..color = stroke.color,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawScaled(canvas, size, stroke);
    }
    final currentStroke = current;
    if (currentStroke != null) {
      _drawScaled(canvas, size, currentStroke);
    }
  }

  void _drawScaled(Canvas canvas, Size size, Stroke stroke) {
    if (stroke.points.isEmpty) return;
    final scaled = Stroke(
      points: stroke.points
          .map(
            (p) => Offset(p.dx * size.width, p.dy * size.height),
          )
          .toList(),
      color: stroke.color,
      width: stroke.width,
    );
    _drawStroke(canvas, scaled);
  }

  @override
  bool shouldRepaint(_StrokesPainter oldDelegate) {
    return oldDelegate.strokes != strokes || oldDelegate.current != current;
  }
}

const List<Color> _kBrushColors = [
  Color(0xFF1C1917),
  Color(0xFFFFFFFF),
  Color(0xFFF59E0B),
  Color(0xFFDC2626),
  Color(0xFF2563EB),
  Color(0xFF16A34A),
  Color(0xFFDB2777),
  Color(0xFF7C3AED),
];

class DrawPanel extends StatefulWidget {
  const DrawPanel({
    super.key,
    this.imageBytes,
    required this.onStrokesDone,
    this.onClose,
  });

  /// Optional background photo to draw on; null draws on a blank canvas.
  final Uint8List? imageBytes;

  /// Fires with the session's strokes when Done is tapped. The strokes
  /// are NOT saved to the project — see the file doc comment.
  final void Function(List<Stroke> strokes) onStrokesDone;

  final VoidCallback? onClose;

  @override
  State<DrawPanel> createState() => _DrawPanelState();
}

class _DrawPanelState extends State<DrawPanel> {
  final List<Stroke> _strokes = [];
  List<Offset> _currentPoints = [];
  Color _color = _kBrushColors[0];
  double _width = 6;

  Offset _fractional(Offset local, Size size) {
    return Offset(
      (local.dx / size.width).clamp(0.0, 1.0),
      (local.dy / size.height).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text(
              'Draw',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() => _strokes.removeLast()),
              child: const Text(
                'Undo stroke',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: _strokes.isEmpty && _currentPoints.isEmpty
                  ? null
                  : () => setState(() {
                      _strokes.clear();
                      _currentPoints = [];
                    }),
              child: const Text(
                'Clear',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.red,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 4 / 3,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (widget.imageBytes != null)
                      Image.memory(widget.imageBytes!, fit: BoxFit.cover),
                    GestureDetector(
                      onPanStart: (details) {
                        setState(() {
                          _currentPoints = [
                            _fractional(details.localPosition, size),
                          ];
                        });
                      },
                      onPanUpdate: (details) {
                        setState(() {
                          _currentPoints = [
                            ..._currentPoints,
                            _fractional(details.localPosition, size),
                          ];
                        });
                      },
                      onPanEnd: (_) {
                        if (_currentPoints.isEmpty) return;
                        setState(() {
                          _strokes.add(
                            Stroke(
                              points: List<Offset>.from(_currentPoints),
                              color: _color,
                              width: _width,
                            ),
                          );
                          _currentPoints = [];
                        });
                      },
                      child: CustomPaint(
                        painter: _StrokesPainter(
                          strokes: _strokes,
                          current: _currentPoints.isEmpty
                              ? null
                              : Stroke(
                                  points: _currentPoints,
                                  color: _color,
                                  width: _width,
                                ),
                        ),
                      ),
                    ),
                    if (_strokes.isEmpty && _currentPoints.isEmpty)
                      const Center(
                        child: Text(
                          'Draw with your finger',
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final color in _kBrushColors)
              GestureDetector(
                onTap: () => setState(() => _color = color),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _color == color ? _amber : Colors.black26,
                      width: _color == color ? 2.5 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(
              width: 76,
              child: Text(
                'Brush size',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _width,
                min: 1,
                max: 32,
                activeColor: _amber,
                onChanged: (value) => setState(() => _width = value),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '${_width.round()}',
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
        const SizedBox(height: 4),
        const Text(
          'Strokes are kept for this session only — the project file has '
          'no freehand layer kind yet (3 Dec schema decision).',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: widget.onClose ??
                    () => Navigator.of(context).maybePop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _strokes.isEmpty
                    ? null
                    : () => widget.onStrokesDone(
                          List<Stroke>.unmodifiable(_strokes),
                        ),
                style: FilledButton.styleFrom(backgroundColor: _amber),
                child: Text(
                  'Done (${_strokes.length} stroke${_strokes.length == 1 ? '' : 's'})',
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
