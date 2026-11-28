/// Enhance previews + Save as Look (mockup fix #10, screens ⑩⑪㉗).
///
/// Three live preview thumbnails (Auto / Vivid / Soft) + an Amount slider
/// 0–100 + "Save as Look" + a "Saved looks" list.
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
/// Save as Look is REAL, not a write-only file: the coordinator writes
/// one `qalamix_look_<name>.json` file per saved Look (the layer's current
/// [FilterSettings] as JSON) into the app documents directory, and this
/// panel lists those files via [SavedLooksStore], lets the user apply one
/// (through [onApplyLook] — the coordinator sets the layer's filters and
/// saves) or delete it. A Look is the Adjust grade, not the Enhance
/// mode/amount — applying it sets the layer's filters, exactly what was
/// saved. There is no copy/paste-edits path any more: Batch Edit
/// (`batch_edit.dart`) is the one batch mechanism.
///
/// Wiring (coordinator):
/// ```dart
/// EnhancePanel(
///   imageBytes: photoBytes,
///   onApplyEnhance: (mode, amount) => runEnhance(mode, amount),
///   onSaveLook: (name) => saveLook(name), // writes qalamix_look_<safe>.json
///   onApplyLook: (filters) {
///     layer.filters = filters.copy();
///     saveProject();
///   },
/// )
/// ```
library;

import 'dart:convert';
import 'dart:io';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

/// One saved Look: a name and the [FilterSettings] grade saved under it.
class SavedLook {
  const SavedLook({required this.name, required this.filters});

  /// Display name — the safe file-name form (`qalamix_look_<name>.json`
  /// with the prefix/suffix stripped). Non-alphanumeric characters were
  /// replaced with `_` when the Look was saved, so this is approximate.
  final String name;

  final FilterSettings filters;
}

/// Reads/writes the saved-Looks files in the app documents directory.
///
/// File layout (shared with the coordinator's save path — the coordinator
/// writes via `QalamixFlagStore.write`, this store only reads/lists):
/// one `qalamix_look_<safe>.json` file per Look, where `<safe>` is the
/// name with `[^A-Za-z0-9_-]` replaced by `_`, containing the
/// [FilterSettings] JSON. Every call is best-effort and never throws.
class SavedLooksStore {
  const SavedLooksStore._();

  static const String _prefix = 'qalamix_look_';
  static const String _suffix = '.json';

  /// The file name for a Look name — the same rule the coordinator uses
  /// when saving, so list/save/delete always agree.
  static String fileNameFor(String name) {
    final safe = name.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return '$_prefix$safe$_suffix';
  }

  /// All saved Looks, newest file first. Files that fail to decode are
  /// skipped (a half-written Look never breaks the list).
  static Future<List<SavedLook>> list() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final dir = Directory(docsDir.path);
      if (!dir.existsSync()) return <SavedLook>[];
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) {
            final base = p.basename(f.path);
            return base.startsWith(_prefix) && base.endsWith(_suffix);
          })
          .toList()
        ..sort((a, b) => b
            .lastModifiedSync()
            .compareTo(a.lastModifiedSync()));
      final looks = <SavedLook>[];
      for (final file in files) {
        try {
          final raw = file.readAsStringSync();
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final base = p.basename(file.path);
          final name =
              base.substring(_prefix.length, base.length - _suffix.length);
          if (name.isEmpty) continue;
          looks.add(
            SavedLook(name: name, filters: FilterSettings.fromJson(map)),
          );
        } catch (_) {
          // Skip a single bad file; the rest of the list still shows.
        }
      }
      return looks;
    } catch (_) {
      return <SavedLook>[];
    }
  }

  /// Deletes one saved Look file. Returns true when a file was removed.
  static Future<bool> delete(SavedLook look) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, fileNameFor(look.name)));
      if (!file.existsSync()) return false;
      await file.delete();
      return true;
    } catch (_) {
      return false;
    }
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
    this.onApplyLook,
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

  /// "Save as Look" with the name the user typed. The coordinator writes
  /// `qalamix_look_<safe>.json` (the layer's current filters as JSON);
  /// the panel awaits it and then refreshes the saved-Looks list below.
  final Future<void> Function(String name) onSaveLook;

  /// Applies a saved Look's filters to the current layer. When null the
  /// saved-Looks list still shows, but Apply is disabled — the
  /// coordinator must pass this for the loader to be usable.
  final ValueChanged<FilterSettings>? onApplyLook;

  @override
  State<EnhancePanel> createState() => _EnhancePanelState();
}

class _EnhancePanelState extends State<EnhancePanel> {
  late EnhanceMode _mode;
  late double _amount;
  final TextEditingController _lookNameController = TextEditingController();
  List<SavedLook> _savedLooks = <SavedLook>[];
  bool _savingLook = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _amount = widget.initialAmount;
    _refreshLooks();
  }

  @override
  void dispose() {
    _lookNameController.dispose();
    super.dispose();
  }

  Future<void> _refreshLooks() async {
    final looks = await SavedLooksStore.list();
    if (!mounted) return;
    setState(() => _savedLooks = looks);
  }

  Future<void> _saveLook() async {
    final name = _lookNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Type a name for the Look first'),
        ),
      );
      return;
    }
    setState(() => _savingLook = true);
    await widget.onSaveLook(name);
    if (!mounted) return;
    _lookNameController.clear();
    setState(() => _savingLook = false);
    await _refreshLooks();
  }

  Future<void> _deleteLook(SavedLook look) async {
    await SavedLooksStore.delete(look);
    await _refreshLooks();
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
              onPressed: _savingLook ? null : _saveLook,
              icon: const Icon(Icons.star, size: 16),
              label: Text(
                _savingLook ? 'Saving…' : 'Save as Look',
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: FilledButton.styleFrom(backgroundColor: _amber),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text(
              'Saved looks',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _savedLooks.isEmpty
                  ? 'none yet — save one above'
                  : '${_savedLooks.length} saved',
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF92400E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_savedLooks.isEmpty)
          const Text(
            'A saved Look stores this photo\'s current Adjust grade. '
            'Apply it to any photo from here.',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 11,
              color: Colors.black54,
            ),
          )
        else
          for (final look in _savedLooks)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: _amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        look.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onApplyLook == null
                          ? null
                          : () => widget.onApplyLook!(look.filters),
                      child: const Text(
                        'Apply',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _deleteLook(look),
                      tooltip: 'Delete look',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      color: Colors.red,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
