import 'package:flutter/material.dart';

import 'flag_store.dart';

const _amber = Color(0xFFF59E0B);
const _amberDark = Color(0xFFB45309);

/// One size in the multi-size export section.
class MultiSizeOption {
  const MultiSizeOption({
    required this.id,
    required this.label,
    required this.aspectRatio,
    required this.base,
    required this.accent,
  });

  /// '9:16' | '4:5' | '1:1'
  final String id;
  final String label;

  /// width / height, used for the auto-reframe preview swatch.
  final double aspectRatio;
  final Color base;
  final Color accent;

  static const List<MultiSizeOption> options = <MultiSizeOption>[
    MultiSizeOption(
      id: '9:16',
      label: '9:16 Story',
      aspectRatio: 9 / 16,
      base: Color(0xFFF59E0B),
      accent: Color(0xFFB45309),
    ),
    MultiSizeOption(
      id: '4:5',
      label: '4:5 Post',
      aspectRatio: 4 / 5,
      base: Color(0xFF0F766E),
      accent: Color(0xFF134E4A),
    ),
    MultiSizeOption(
      id: '1:1',
      label: '1:1 Square',
      aspectRatio: 1,
      base: Color(0xFF2563EB),
      accent: Color(0xFF1E3A8A),
    ),
  ];
}

/// A saved size preset: a name and the sizes it exports.
class SavedSizePreset {
  const SavedSizePreset({required this.name, required this.sizeIds});

  final String name;
  final List<String> sizeIds;

  /// Stored as one line: `Name:9:16,1:1`
  String encode() => '$name:${sizeIds.join(',')}';

  static SavedSizePreset? decode(String line) {
    final split = line.split(':');
    if (split.length != 2 || split[0].trim().isEmpty) return null;
    final ids = split[1]
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (ids.isEmpty) return null;
    return SavedSizePreset(name: split[0].trim(), sizeIds: ids);
  }
}

/// Multi-size export section — mockup screen ⑲ ("Export in More Sizes",
/// Round 3 fix #8). Sits inside/under the export sheet.
///
/// "Export in more sizes" checkboxes (9:16 / 4:5 / 1:1) with auto-reframe
/// preview swatches, an "Export all (n)" amber button, "Saved sizes" chips
/// and "+ Save current as preset" (presets persist with the same flag-file
/// mechanism as `qalamix_true_black.txt`:
/// `qalamix_size_presets.txt`, one `Name:9:16,1:1` line per preset).
///
/// Free = 1 size, Pro = batch. If more than 1 size is checked and the user
/// is not Pro, tapping "Export all" calls [onNeedsPro] instead of
/// exporting — the coordinator wires that to the paywall.
///
/// The actual reframe + file writing stays with the coordinator: [onExportAll]
/// reports the checked size ids in [MultiSizeOption.options] order.
///
/// Wiring — the section is shown in the export sheet's footer slot, so
/// one sheet offers both the single export and the multi-size export:
///
/// ```dart
/// ExportSheet.show(
///   context,
///   canvasWidth: _page.width,
///   canvasHeight: _page.height,
///   onExport: (request) {
///     // Run the existing export with request.format / request.scale /
///     // request.jpgQuality, reframed to request.preset.
///   },
///   footer: MultiSizeExportSection(
///     isPro: isProUser, // coordinator's Pro flag
///     initialSelected: const ['9:16'],
///     onExportAll: (sizeIds) {
///       // Run the existing export once per size id, reframed.
///     },
///     onNeedsPro: () => PaywallTriggers.showIfLockedFeature(
///       context,
///       onChoosePlan: _onChoosePlan,
///     ),
///   ),
/// );
/// ```
/// It also works standalone in any scrollable sheet — the constructor
/// takes only plain values and callbacks, with no hidden dependencies.
class MultiSizeExportSection extends StatefulWidget {
  const MultiSizeExportSection({
    super.key,
    required this.isPro,
    this.initialSelected = const <String>['9:16'],
    required this.onExportAll,
    required this.onNeedsPro,
  });

  final bool isPro;
  final List<String> initialSelected;
  final ValueChanged<List<String>> onExportAll;
  final VoidCallback onNeedsPro;

  static const String _presetsFile = 'qalamix_size_presets.txt';

  @override
  State<MultiSizeExportSection> createState() =>
      _MultiSizeExportSectionState();
}

class _MultiSizeExportSectionState extends State<MultiSizeExportSection> {
  late Set<String> _selected;
  List<SavedSizePreset> _saved = <SavedSizePreset>[];

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelected.toSet();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final raw = await QalamixFlagStore.read(
        MultiSizeExportSection._presetsFile);
    if (!mounted || raw == null) return;
    setState(() {
      _saved = raw
          .split('\n')
          .map((line) => SavedSizePreset.decode(line.trim()))
          .whereType<SavedSizePreset>()
          .toList();
    });
  }

  Future<void> _saveCurrentAsPreset(String name) async {
    final preset = SavedSizePreset(
      name: name.trim(),
      sizeIds: MultiSizeOption.options
          .where((o) => _selected.contains(o.id))
          .map((o) => o.id)
          .toList(),
    );
    if (preset.name.isEmpty || preset.sizeIds.isEmpty) return;
    final next = <SavedSizePreset>[
      ..._saved.where((p) => p.name != preset.name),
      preset,
    ];
    setState(() => _saved = next);
    await QalamixFlagStore.write(
      MultiSizeExportSection._presetsFile,
      next.map((p) => p.encode()).join('\n'),
    );
  }

  Future<void> _askPresetName() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Save current as preset',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Preset name, e.g. Status + Post',
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            style: FilledButton.styleFrom(
              backgroundColor: _amber,
              foregroundColor: const Color(0xFF1C1917),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await _saveCurrentAsPreset(name);
    }
  }

  void _exportAll() {
    final ids = MultiSizeOption.options
        .where((o) => _selected.contains(o.id))
        .map((o) => o.id)
        .toList();
    if (ids.isEmpty) return;
    if (ids.length > 1 && !widget.isPro) {
      widget.onNeedsPro();
      return;
    }
    widget.onExportAll(ids);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final count = _selected.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text(
              'Export in More Sizes',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 6),
            Text(
              widget.isPro ? '• Pro: all at once' : '• Pro = all at once',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _amberDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final option in MultiSizeOption.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: () => setState(() {
                if (_selected.contains(option.id)) {
                  _selected.remove(option.id);
                } else {
                  _selected.add(option.id);
                }
              }),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outline),
                  color: colorScheme.surface,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: _selected.contains(option.id)
                            ? _amber
                            : Colors.transparent,
                        border: Border.all(
                          color: _selected.contains(option.id)
                              ? _amber
                              : colorScheme.outline,
                          width: 1.5,
                        ),
                      ),
                      child: _selected.contains(option.id)
                          ? const Icon(Icons.check_rounded,
                              size: 15, color: Color(0xFF1C1917))
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        option.label,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      width: (28 * option.aspectRatio).clamp(14.0, 28.0),
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[option.base, option.accent],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'auto-reframed',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: count == 0 ? null : _exportAll,
            style: FilledButton.styleFrom(
              backgroundColor: _amber,
              foregroundColor: const Color(0xFF1C1917),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Export all ($count)',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (!widget.isPro && count > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Batch export is a PRO feature — free exports 1 size at a time.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Saved sizes:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
            for (final preset in _saved)
              ActionChip(
                label: Text(preset.name),
                onPressed: () => setState(
                    () => _selected = preset.sizeIds.toSet()),
                backgroundColor: colorScheme.surface,
                side: BorderSide(color: colorScheme.outline),
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ActionChip(
              label: const Text('+ Save current as preset'),
              onPressed: _askPresetName,
              backgroundColor: colorScheme.surface,
              side: const BorderSide(color: _amber),
              labelStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: _amberDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
