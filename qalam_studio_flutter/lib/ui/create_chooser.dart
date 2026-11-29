/// Create chooser bottom sheet (mockup fix #5, screen ㉓).
///
/// Opens from the + Create button on Home instead of jumping blindly into
/// the editor. Five tiles (Photo / Template / Collage / Blank colour
/// background / Scan), a size row (9:16 / 1:1 / 4:5 / A4), and a My Projects
/// recents row for continuing old work.
///
/// The sheet reports choices only — it does NOT implement the flows behind
/// the options. The coordinator owns them (photo picker, template browser,
/// [CollageScreen], blank canvas, document scanner).
///
/// Wiring (coordinator):
/// ```dart
/// showCreateChooser(
///   context,
///   recents: recentProjects, // List<RecentProject>
///   onChoose: (choice, size) => startCreateFlow(choice, size),
///   onOpenRecent: (project) => openProject(project.id),
/// )
/// ```
library;

import 'package:flutter/material.dart';

const Color _amber = Color(0xFFF59E0B);

/// The six creation entry points on the sheet.
enum CreateChoice { photo, template, collage, blankColour, scan, paper }

String _choiceTitle(CreateChoice choice) {
  switch (choice) {
    case CreateChoice.photo:
      return 'Photo';
    case CreateChoice.template:
      return 'Template';
    case CreateChoice.collage:
      return 'Collage';
    case CreateChoice.blankColour:
      return 'Blank colour';
    case CreateChoice.scan:
      return 'Scan';
    case CreateChoice.paper:
      return 'Paper';
  }
}

String _choiceSubtitle(CreateChoice choice) {
  switch (choice) {
    case CreateChoice.photo:
      return 'Edit a photo';
    case CreateChoice.template:
      return '500+ ready designs';
    case CreateChoice.collage:
      return '2–4 photos, one frame';
    case CreateChoice.blankColour:
      return 'Start from a colour';
    case CreateChoice.scan:
      return 'Document → PDF (Docs Tools)';
    case CreateChoice.paper:
      return 'Make an exam paper';
  }
}

IconData _choiceIcon(CreateChoice choice) {
  switch (choice) {
    case CreateChoice.photo:
      return Icons.image;
    case CreateChoice.template:
      return Icons.dashboard;
    case CreateChoice.collage:
      return Icons.grid_view;
    case CreateChoice.blankColour:
      return Icons.format_paint;
    case CreateChoice.scan:
      return Icons.document_scanner;
    case CreateChoice.paper:
      return Icons.quiz_outlined;
  }
}

/// One row in the My Projects recents strip. The coordinator maps real
/// projects onto this (colour is a placeholder swatch until thumbnails land).
class RecentProject {
  const RecentProject({
    required this.id,
    required this.name,
    this.color = _amber,
  });

  final String id;
  final String name;
  final Color color;
}

/// Shows the Create chooser as a modal bottom sheet.
Future<void> showCreateChooser(
  BuildContext context, {
  List<RecentProject> recents = const [],
  required void Function(CreateChoice choice, String size) onChoose,
  void Function(RecentProject project)? onOpenRecent,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return CreateChooserSheet(
        recents: recents,
        onChoose: (choice, size) {
          Navigator.of(context).pop();
          onChoose(choice, size);
        },
        onOpenRecent: onOpenRecent == null
            ? null
            : (project) {
                Navigator.of(context).pop();
                onOpenRecent(project);
              },
      );
    },
  );
}

class CreateChooserSheet extends StatefulWidget {
  const CreateChooserSheet({
    super.key,
    this.recents = const [],
    this.sizes = const ['9:16', '1:1', '4:5', 'A4'],
    this.initialSize = '9:16',
    required this.onChoose,
    this.onOpenRecent,
  });

  final List<RecentProject> recents;

  final List<String> sizes;

  final String initialSize;

  /// Fires when a tile is tapped, with the size selected at that moment.
  final void Function(CreateChoice choice, String size) onChoose;

  /// Fires when a recent project is tapped.
  final void Function(RecentProject project)? onOpenRecent;

  @override
  State<CreateChooserSheet> createState() => _CreateChooserSheetState();
}

class _CreateChooserSheetState extends State<CreateChooserSheet> {
  late String _size;

  @override
  void initState() {
    super.initState();
    _size = widget.initialSize;
  }

  Widget _tile(CreateChoice choice, {bool wide = false}) {
    return InkWell(
      onTap: () => widget.onChoose(choice, _size),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.04),
          borderRadius: BorderRadius.circular(12),
        ),
        child: wide
            ? Row(
                children: [
                  Icon(_choiceIcon(choice), size: 22, color: _amber),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _choiceTitle(choice),
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _choiceSubtitle(choice),
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_choiceIcon(choice), size: 22, color: _amber),
                  const SizedBox(height: 8),
                  Text(
                    _choiceTitle(choice),
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _choiceSubtitle(choice),
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 11,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Create new',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                _tile(CreateChoice.photo),
                _tile(CreateChoice.template),
                _tile(CreateChoice.collage),
                _tile(CreateChoice.blankColour),
              ],
            ),
            const SizedBox(height: 8),
            _tile(CreateChoice.scan, wide: true),
            const SizedBox(height: 16),
            const Text(
              'Size',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final size in widget.sizes)
                  ChoiceChip(
                    label: Text(size),
                    selected: _size == size,
                    onSelected: (_) => setState(() => _size = size),
                    selectedColor: _amber.withOpacity(0.18),
                    labelStyle: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _size == size ? const Color(0xFF92400E) : null,
                    ),
                  ),
              ],
            ),
            if (widget.recents.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'My Projects — Continue',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.recents.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final project = widget.recents[index];
                    return GestureDetector(
                      onTap: () => widget.onOpenRecent?.call(project),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: project.color.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.design_services,
                              color: project.color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: 64,
                            child: Text(
                              project.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
