/// Context toolbar (mockup fix #6, screen ㉔).
///
/// Two pure-UI widgets, both callbacks only — the coordinator owns the
/// actions and the positioning:
///
/// * [ContextToolbar]: a thin strip above the tool rail that swaps with the
///   selection — text selected: Font / Size / Colour / Bold; photo
///   selected: Crop / Filter / BG remove / Erase; nothing selected: hidden
///   (returns an empty box).
/// * [FloatingMiniToolbar]: the dark pill (duplicate / lock / delete) that
///   floats above the selected element on the canvas. The coordinator
///   positions it with a [Positioned] over the canvas; this widget only
///   draws the pill.
///
/// Actions are reported as plain strings via [onAction]:
/// text — `'font'`, `'size'`, `'colour'`, `'bold'`;
/// photo — `'crop'`, `'filter'`, `'bg_remove'`, `'erase'`;
/// floating pill — `'duplicate'`, `'lock'`, `'delete'`.
///
/// Wiring (coordinator, inside the editor above the rail):
/// ```dart
/// ContextToolbar(
///   selection: selectedLayer == null
///       ? ContextSelection.none
///       : selectedLayer!.type == LayerType.text
///           ? ContextSelection.text
///           : ContextSelection.photo,
///   onAction: (action) => handleContextAction(action),
/// )
/// // ...and over the canvas:
/// Positioned(
///   top: selectedTop - 44, left: selectedLeft,
///   child: FloatingMiniToolbar(onAction: handleContextAction),
/// )
/// ```
library;

import 'package:flutter/material.dart';

const Color _amber = Color(0xFFF59E0B);

/// What the canvas selection is, driving which strip shows.
enum ContextSelection { none, text, photo }

/// Thin context strip above the tool rail. Hidden when nothing is selected.
class ContextToolbar extends StatelessWidget {
  const ContextToolbar({
    super.key,
    required this.selection,
    required this.onAction,
  });

  final ContextSelection selection;

  /// `'font' | 'size' | 'colour' | 'bold'` for text;
  /// `'crop' | 'filter' | 'bg_remove' | 'erase'` for photos.
  final void Function(String action) onAction;

  @override
  Widget build(BuildContext context) {
    if (selection == ContextSelection.none) {
      return const SizedBox.shrink();
    }
    final actions = selection == ContextSelection.text
        ? const [
            ('Font', 'font', Icons.font_download),
            ('Size', 'size', Icons.format_size),
            ('Colour', 'colour', Icons.color_lens),
            ('Bold', 'bold', Icons.format_bold),
          ]
        : const [
            ('Crop', 'crop', Icons.crop),
            ('Filter', 'filter', Icons.filter),
            ('BG remove', 'bg_remove', Icons.person_remove),
            ('Erase', 'erase', Icons.auto_fix_high),
          ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          for (final (label, action, icon) in actions)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: Icon(icon, size: 16, color: const Color(0xFF92400E)),
                label: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                backgroundColor: _amber.withOpacity(0.12),
                onPressed: () => onAction(action),
              ),
            ),
        ],
      ),
    );
  }
}

/// Floating dark pill with duplicate / lock / delete. The coordinator
/// positions it above the selected element on the canvas.
class FloatingMiniToolbar extends StatelessWidget {
  const FloatingMiniToolbar({
    super.key,
    required this.onAction,
    this.isLocked = false,
  });

  /// `'duplicate' | 'lock' | 'delete'`.
  final void Function(String action) onAction;

  /// Shows the lock icon filled when the selected layer is locked.
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1917),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => onAction('duplicate'),
            tooltip: 'Duplicate',
            icon: const Icon(Icons.copy, size: 18),
            color: Colors.white,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          IconButton(
            onPressed: () => onAction('lock'),
            tooltip: isLocked ? 'Unlock' : 'Lock',
            icon: Icon(
              isLocked ? Icons.lock : Icons.lock_open,
              size: 18,
            ),
            color: Colors.white,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          IconButton(
            onPressed: () => onAction('delete'),
            tooltip: 'Delete',
            icon: const Icon(Icons.delete, size: 18),
            color: const Color(0xFFFCA5A5),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
        ],
      ),
    );
  }
}
