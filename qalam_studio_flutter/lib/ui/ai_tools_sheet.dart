import 'package:flutter/material.dart';

/// Grade 1 editor rail "AI Tools" sheet: the two on-device AI tools
/// (ML Kit background remover / one-tap Enhance), run on the currently
/// selected photo layer by the caller. The sheet itself creates nothing.
Future<void> showAiToolsSheet(
  BuildContext context, {
  required VoidCallback onRemoveBackground,
  required VoidCallback onEnhance,
}) async {
  final colorScheme = Theme.of(context).colorScheme;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: colorScheme.onSurfaceVariant.withOpacity(0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'AI Tools',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.person_remove_outlined),
            title: const Text('Remove Background'),
            subtitle: const Text('Erase the background in one tap'),
            onTap: () {
              Navigator.pop(ctx);
              onRemoveBackground();
            },
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Enhance'),
            subtitle: const Text('Sharpen and brighten your photo'),
            onTap: () {
              Navigator.pop(ctx);
              onEnhance();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
