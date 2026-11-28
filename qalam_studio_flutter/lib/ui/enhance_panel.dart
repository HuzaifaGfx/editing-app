/// Enhance previews + Save as Look (mockup fix #10, screens ⑩⑪㉗).
///
/// Three live preview thumbnails (Auto / Vivid / Soft) + an Amount slider
/// 0–100 + "Save as Look" + "Copy edits". Also exposes [PasteEditsButton]
/// for the Projects multi-select bar.
///
/// Honest rendering note — read from `lib/engine/enhance.dart` first: the
/// existing Enhance pipeline is a single baked operation,
/// `enhanceImageOffline(String filePath)` (auto-levels + a fixed
/// brightness 1.05 / contrast 1.15 / saturation 1.15 lift + unsharp mask),
/// with no strength or mode parameter. So the three thumbnails CANNOT be
/// three runs of that engine. Instead each thumbnail is the same photo at
/// a different Amount level through the existing Adjust colour pipeline
/// ([buildLayerColorFilter]), with the Auto preset mirroring the Enhance
/// engine's own lift (1.05 / 1.15 / 1.15 at Amount 100). The labels say
/// "Preview" and the caption says so. Tapping a thumbnail + Apply runs the
/// real baked Enhance via [onApplyEnhance] — the coordinator calls
/// `enhanceImageOffline` and stores the result in the layer's
/// `enhancedPath`, exactly as the studio does today.
///
/// Wiring (coordinator):
/// ```dart
/// EnhancePanel(
///   imageBytes: photoBytes,
///   onApplyEnhance: (mode, amount) => runEnhance(mode, amount),
///   onSaveLook: (name) => saveLook(name),
///   onCopyEdits: () => copyEditsToClipboard(),
/// )
/// // ...in the Projects multi-select bar:
/// PasteEditsButton(onPasteEdits: () => pasteCopiedEdits())
/// ```
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../engine/filter_matrix.dart';
import '../models/design_project.dart';

const Color _amber = Color(0xFFF59E0B);

enum EnhanceMode { auto, vivid, soft }

String _modeLabel(EnhanceMode mode) {
  switch (mode) {
    case EnhanceMode.auto:
      return 'Auto';
    case EnhanceMode.vivid:
      return 'Vivid';
    case EnhanceMode.soft:
      return 'Soft';
  }
}

/// The Adjust-pipeline grade behind each preview thumbnail at Amount 100.
/// Auto mirrors the baked Enhance engine's own lift (1.05 / 1.15 / 1.15).
FilterSettings _previewSettings(EnhanceMode mode, double amount) {
  final a = amount / 100;
  switch (mode) {
    case EnhanceMode.auto:
      return FilterSettings(
        brightness: 1 + 0.05 * a,
        contrast: 1 + 0.15 * a,
        saturate: 1 + 0.15 * a,
      );
    case EnhanceMode.vivid:
      return FilterSettings(
        brightness: 1 + 0.02 * a,
        contrast: 1 + 0.20 * a,
        saturate: 1 + 0.40 * a,
      );
    case EnhanceMode.soft:
      return FilterSettings(
        brightness: 1 + 0.08 * a,
        contrast: 1 - 0.05 * a,
        saturate: 1 + 0.05 * a,
      );
  }
}

class EnhancePanel extends StatefulWidget {
  const EnhancePanel({
    super.key,
    this.imageBytes,
    this.initialMode = EnhanceMode.auto,
    this.initialAmount = 60,
    required this.onApplyEnhance,
    required this.onSaveLook,
    required this.onCopyEdits,
  });

  /// Photo bytes for the preview thumbnails; null shows placeholders.
  final Uint8List? imageBytes;

  final EnhanceMode initialMode;

  /// 0..100.
  final double initialAmount;

  /// Runs the real baked Enhance (`enhanceImageOffline`) for the chosen
  /// mode + amount. Amount is a hint for the coordinator — the engine
  /// itself has a fixed strength today.
  final void Function(EnhanceMode mode, double amount) onApplyEnhance;

  /// "Save as Look" with the name the user typed. The saved Look appears
  /// first in the Effects / Looks row (coordinator-owned).
  final void Function(String name) onSaveLook;

  /// Copies the current edits so they can be pasted from Projects.
  final VoidCallback onCopyEdits;

  @override
  State<EnhancePanel> createState() => _EnhancePanelState();
}

class _EnhancePanelState extends State<EnhancePanel> {
  late EnhanceMode _mode;
  late double _amount;
  final TextEditingController _lookNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _amount = widget.initialAmount;
  }

  @override
  void dispose() {
    _lookNameController.dispose();
    super.dispose();
  }

  Widget _previewThumb(EnhanceMode mode) {
    final selected = _mode == mode;
    final child = widget.imageBytes == null
        ? Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFBAE6FD), Color(0xFFFDE68A)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.image, color: Colors.black45),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColorFiltered(
              colorFilter: buildLayerColorFilter(
                _previewSettings(mode, _amount),
              ),
              child: Image.memory(
                widget.imageBytes!,
                fit: BoxFit.cover,
              ),
            ),
          );
    return GestureDetector(
      onTap: () => setState(() => _mode = mode),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 76,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? _amber : Colors.black12,
                width: selected ? 2.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
          const SizedBox(height: 4),
          Text(
            _modeLabel(mode),
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: selected ? const Color(0xFF92400E) : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final mode in EnhanceMode.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _previewThumb(mode),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Previews use the Adjust colour pipeline (the baked Enhance '
          'engine has one fixed strength). Apply runs the real Enhance.',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(
              width: 64,
              child: Text(
                'Amount',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _amount,
                min: 0,
                max: 100,
                activeColor: _amber,
                onChanged: (value) => setState(() => _amount = value),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${_amount.round()}%',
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
        FilledButton(
          onPressed: () => widget.onApplyEnhance(_mode, _amount),
          style: FilledButton.styleFrom(
            backgroundColor: _amber,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          child: Text(
            'Apply ${_modeLabel(_mode)} enhance',
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _lookNameController,
                decoration: InputDecoration(
                  hintText: 'Look name, e.g. Eid Glow',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () {
                final name = _lookNameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Type a name for the Look first'),
                    ),
                  );
                  return;
                }
                widget.onSaveLook(name);
              },
              icon: const Icon(Icons.star, size: 16),
              label: const Text(
                'Save as Look',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: FilledButton.styleFrom(backgroundColor: _amber),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: widget.onCopyEdits,
          icon: const Icon(Icons.copy, size: 16),
          label: const Text(
            'Copy edits',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Paste edits" button for the Projects multi-select bar. Pairs with
/// [EnhancePanel.onCopyEdits]: edits copied in the editor are pasted onto
/// the selected projects here.
class PasteEditsButton extends StatelessWidget {
  const PasteEditsButton({
    super.key,
    required this.onPasteEdits,
    this.enabled = true,
  });

  final VoidCallback onPasteEdits;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: enabled ? onPasteEdits : null,
      icon: const Icon(Icons.content_paste, size: 16),
      label: const Text(
        'Paste edits',
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontWeight: FontWeight.w800,
        ),
      ),
      style: TextButton.styleFrom(foregroundColor: _amber),
    );
  }
}
