/// Context toolbar (mockup fix #6, screen ㉔).
///
/// One pure-UI widget, callbacks only — the coordinator owns the actions
/// and the positioning:
///
/// * [ContextToolbar]: a thin strip above the tool rail that swaps with the
///   selection — text selected: Font / Size / Colour / Bold; photo
///   selected: Crop / Filter / BG remove; nothing selected: hidden
///   (returns an empty box). At most 4 actions; Erase was removed on
///   28 Nov 2026 — the Object Eraser stays hidden until its MI-GAN model
///   lands (3 Dec), so no chip may offer it.
///
/// The floating duplicate / lock / delete pill is GONE (Phase 2, M7):
/// layer actions live only in the selected-layer action bar
/// (`_buildSelectedLayerActionBar` in `studio_screen.dart`), so this
/// file no longer draws it.
///
/// Actions are reported as plain strings via [onAction]:
/// text — `'font'`, `'size'`, `'colour'`, `'bold'`;
/// photo — `'crop'`, `'filter'`, `'bg_remove'`.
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
  /// `'crop' | 'filter' | 'bg_remove'` for photos.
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
