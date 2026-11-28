import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/design_project.dart';
import 'home_polish.dart';
import 'motion.dart';

const _amber = Color(0xFFF59E0B);
const _amberDark = Color(0xFFD97706);

/// Grade 1 home screen (mockup screen ① + polish screen ⑳): app top bar,
/// greeting, search, bento grid, recent projects and a Docs Tools entry.
/// Pure UI — every action is a callback.
///
/// [onObjectEraser] and [onFontPicker] are TODO-wired by the coordinator
/// (see the empty handlers passed in `studio_screen.dart`): the
/// ObjectEraserScreen / FontPickerSheet already exist, they just need
/// their photo / layer context wired up before the tiles can open them.
class QalamixHomeScreen extends StatelessWidget {
  const QalamixHomeScreen({
    super.key,
    required this.projects,
    required this.thumbnailFor,
    required this.onCreate,
    required this.onRemoveBackground,
    required this.onEnhance,
    required this.onOpenTemplates,
    required this.onUseTemplate,
    required this.onOpenProject,
    required this.onSeeAllProjects,
    required this.onOpenDocsTools,
    required this.onObjectEraser,
    required this.onFontPicker,
    required this.onNotificationsTap,
    this.formatRelativeDay,
    this.onLearnTap,
    this.onSeeSample,
    this.onRenameProject,
    this.onDuplicateProject,
    this.onExportProject,
    this.onDeleteProject,
  });

  final List<DesignProject> projects;
  final Uint8List? Function(DesignProject) thumbnailFor;
  final VoidCallback onCreate;
  final VoidCallback onRemoveBackground;
  final VoidCallback onEnhance;
  final VoidCallback onOpenTemplates;
  final ValueChanged<String> onUseTemplate; // template id (unused on Home)
  final ValueChanged<DesignProject> onOpenProject;
  final VoidCallback onSeeAllProjects;
  final VoidCallback onOpenDocsTools;
  final VoidCallback onObjectEraser;
  final VoidCallback onFontPicker;
  final VoidCallback onNotificationsTap;

  /// Formats a project updatedAt (ms) as 'Today' / 'Yesterday' /
  /// '12 Nov'. Falls back to a local formatter when null.
  final String Function(int updatedAtMs)? formatRelativeDay;

  /// "Learn in 30 seconds" strip tap — receives the video title.
  /// Null hides the strip.
  final ValueChanged<String>? onLearnTap;

  /// Ghost empty state "See a sample design →". Null falls back to
  /// [onCreate].
  final VoidCallback? onSeeSample;

  /// Long-press menu on a recent project card.
  final ValueChanged<DesignProject>? onRenameProject;
  final ValueChanged<DesignProject>? onDuplicateProject;
  final ValueChanged<DesignProject>? onExportProject;
  final ValueChanged<DesignProject>? onDeleteProject;

  /// Local relative-day fallback ('Today' / 'Yesterday' / '12 Nov').
  String _relativeDay(int ms) {
    final format = formatRelativeDay;
    if (format != null) return format(ms);
    final now = DateTime.now();
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff <= 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final recent = projects.take(4).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(context),
          const SizedBox(height: 10),
          Text(
            'Welcome,',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'What will you design today?',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.42,
              height: 1.15,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _buildSearchBar(context),
          const SizedBox(height: 12),
          _buildBentoGrid(context),
          const SizedBox(height: 14),
          _buildSectionHeader(
            context,
            'Recent Projects',
            onSeeAll: onSeeAllProjects,
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            HomeGhostEmptyState(
              onSeeSample: onSeeSample ?? onCreate,
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: recent.length,
              itemBuilder: (context, index) {
                final proj = recent[index];
                return RecentProjectCardV3(
                  thumbnailBytes: thumbnailFor(proj),
                  name: proj.name,
                  relativeDate: _relativeDay(proj.updatedAt),
                  onOpen: () => onOpenProject(proj),
                  onRename: () => onRenameProject?.call(proj),
                  onDuplicate: () => onDuplicateProject?.call(proj),
                  onExport: () => onExportProject?.call(proj),
                  onDelete: () => onDeleteProject?.call(proj),
                );
              },
            ),
          if (recent.isNotEmpty && onLearnTap != null) ...[
            const SizedBox(height: 14),
            LearnStrip(onLearnTap: onLearnTap!),
          ],
          if (projects.length < 2) ...[
            const SizedBox(height: 10),
            TemplateTeaserCard(
              projectCount: projects.length,
              onTap: onOpenTemplates,
            ),
          ],
          const SizedBox(height: 24),
          Material(
            color: colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpenDocsTools,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Docs Tools',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Fill, Sign & Seal, Scanner',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// Mockup app top bar: "Q Qalamix" left; bell (36px circle) + avatar
  /// "H" (34px circle, amber gradient) right. No theme pill, no ⋮ menu —
  /// theme switching lives in More > App > Theme.
  Widget _buildTopBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _amber,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: const Text(
            'Q',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          'Qalamix',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.34,
            color: colorScheme.onSurface,
          ),
        ),
        const Spacer(),
        InkWell(
          onTap: onNotificationsTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF78716C).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.notifications_outlined,
              size: 18,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onOpenDocsTools,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF59E0B), Color(0xFF92400E)],
              ),
            ),
            alignment: Alignment.center,
            child: const Text(
              'H',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Mockup search bar: 42px, radius 14, white bg, 1px #FDE68A border.
  /// Search itself lives on the Templates tab, so tapping goes there.
  Widget _buildSearchBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenTemplates,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1C1917) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF44403C) : const Color(0xFFFDE68A),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.search_rounded,
                size: 16,
                color: isDark ? const Color(0xFFA8A29E) : const Color(0xFF78716C),
              ),
              const SizedBox(width: 8),
              Text(
                'Search templates or tools…',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color:
                      isDark ? const Color(0xFFA8A29E) : const Color(0xFF78716C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mockup bento grid: 2 columns, gap 10. Hero spans both columns.
  /// Tiles are wrapped in [SpringScale] (Grade 2 press feedback).
  Widget _buildBentoGrid(BuildContext context) {
    return Column(
      children: [
        SpringScale(child: _HeroTile(onTap: onRemoveBackground)),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SpringScale(
                child: _BentoTile(
                  glyph: '✨',
                  title: 'AI Enhance',
                  subtitle: 'Sharpen your photos',
                  tinted: true,
                  onTap: onEnhance,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SpringScale(
                child: _BentoTile(
                  glyph: '＋',
                  title: 'New Project',
                  subtitle: 'Start from a blank canvas',
                  onTap: onCreate,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SpringScale(child: _ReadyTemplatesTile(onTap: onOpenTemplates)),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SpringScale(
                child: _BentoTile(
                  glyph: '🧹',
                  title: 'Object Eraser',
                  comingSoon: true,
                  onTap: onObjectEraser,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SpringScale(
                child: _BentoTile(
                  glyph: 'Ｔ',
                  title: 'Urdu Fonts',
                  subtitle: 'Nastaliq + 40 fonts',
                  onTap: onFontPicker,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    VoidCallback? onSeeAll,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        if (onSeeAll != null)
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                'See all →',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _amberDark,
                ),
              ),
            ),
          ),
      ],
    );
  }

}

/// Mockup hero tile: wide, 135deg amber→orange gradient, white text,
/// min-height 118, radius 22, padding 13.
class _HeroTile extends StatelessWidget {
  const _HeroTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 118),
          padding: const EdgeInsets.all(13),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF59E0B), Color(0xFFF97316)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'AI • POPULAR',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '✦',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'AI Background Remover',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'One tap — background removed',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mockup bento tile: radius 22, padding 13, min-height 92. Tinted tiles
/// use #FEF3C7 (light) / #292524 (dark); plain tiles are white (light) /
/// #1C1917 (dark) with a #FDE68A (light) / #292524 (dark) border.
class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.glyph,
    required this.title,
    this.subtitle,
    this.tinted = false,
    this.comingSoon = false,
    required this.onTap,
  });

  final String glyph;
  final String title;
  final String? subtitle;
  final bool tinted;
  final bool comingSoon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = tinted
        ? (isDark ? const Color(0xFF292524) : const Color(0xFFFEF3C7))
        : (isDark ? const Color(0xFF1C1917) : Colors.white);
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: tinted
                ? null
                : Border.all(
                    color: isDark
                        ? const Color(0xFF292524)
                        : const Color(0xFFFDE68A),
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                child: Text(
                  glyph,
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              if (comingSoon)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1917),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'COMING SOON',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFDE68A),
                    ),
                  ),
                )
              else if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface.withOpacity(0.85),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mockup "Ready Templates" wide tile: white + border, subtitle, and a
/// row of 4 colour bars (teal / amber / rose / blue).
class _ReadyTemplatesTile extends StatelessWidget {
  const _ReadyTemplatesTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1C1917) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color:
                  isDark ? const Color(0xFF292524) : const Color(0xFFFDE68A),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ready Templates',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Eid card • YouTube thumbnail • Poster • Sale post',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface.withOpacity(0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '▦',
                    style: TextStyle(
                      fontSize: 20,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  _ColourBar(Color(0xFF0F766E)),
                  SizedBox(width: 6),
                  _ColourBar(Color(0xFFF59E0B)),
                  SizedBox(width: 6),
                  _ColourBar(Color(0xFFBE123C)),
                  SizedBox(width: 6),
                  _ColourBar(Color(0xFF2563EB)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColourBar extends StatelessWidget {
  const _ColourBar(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 26,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
