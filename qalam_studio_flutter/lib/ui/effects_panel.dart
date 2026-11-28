import 'package:flutter/material.dart';

import '../engine/filter_matrix.dart';
import '../models/design_project.dart';

const _amber = Color(0xFFF59E0B);
const _amberDark = Color(0xFFB45309);

/// One effect preset: a name, a category chip, the [FilterSettings] the
/// existing pipeline already applies, and a gradient swatch used when no
/// photo is available for a live thumbnail.
class EffectPreset {
  const EffectPreset({
    required this.name,
    required this.category,
    required this.settings,
    required this.swatch,
  });

  final String name;

  /// 'Warm' | 'Cool' | 'B&W' | 'Vintage' | 'Film'
  final String category;
  final FilterSettings settings;

  /// Two colours for the fallback swatch tile (no photo available).
  final (Color, Color) swatch;

  /// The preset values are copied from the effect presets already defined
  /// in the Adjust/Effects inspector in `studio_screen.dart`, so applying
  /// one here looks identical to applying it there.
  static final List<EffectPreset> presets = <EffectPreset>[
    EffectPreset(
      name: 'Original',
      category: 'All',
      settings: FilterSettings(),
      swatch: (Color(0xFFE7E5E4), Color(0xFFA8A29E)),
    ),
    EffectPreset(
      name: 'Warm Glow',
      category: 'Warm',
      settings: FilterSettings(
        brightness: 1.04,
        contrast: 1.08,
        saturate: 1.18,
        sepia: 0.22,
      ),
      swatch: (Color(0xFFFDE68A), Color(0xFFF97316)),
    ),
    EffectPreset(
      name: 'Golden Hour',
      category: 'Warm',
      settings: FilterSettings(
        brightness: 1.07,
        contrast: 1.11,
        saturate: 1.26,
        sepia: 0.24,
        softGlow: 42,
        portraitBlur: 26,
      ),
      swatch: (Color(0xFFF59E0B), Color(0xFFB45309)),
    ),
    EffectPreset(
      name: 'Vivid Pop',
      category: 'Warm',
      settings: FilterSettings(
        brightness: 1.04,
        contrast: 1.16,
        saturate: 1.35,
      ),
      swatch: (Color(0xFFF97316), Color(0xFFBE123C)),
    ),
    EffectPreset(
      name: 'Warm Silk',
      category: 'Warm',
      settings: FilterSettings(
        brightness: 1.06,
        contrast: 1.14,
        saturate: 1.38,
        sepia: 0.12,
        softGlow: 36,
        rosyTint: 50,
        skinSmooth: 18,
      ),
      swatch: (Color(0xFFFDE68A), Color(0xFFF59E0B)),
    ),
    EffectPreset(
      name: 'Cool Blue',
      category: 'Cool',
      settings: FilterSettings(
        brightness: 1.03,
        contrast: 1.12,
        saturate: 1.10,
      ),
      swatch: (Color(0xFFBAE6FD), Color(0xFF2563EB)),
    ),
    EffectPreset(
      name: 'Editorial Teal',
      category: 'Cool',
      settings: FilterSettings(
        brightness: 1.01,
        contrast: 1.20,
        saturate: 1.18,
        sepia: 0.14,
        portraitBlur: 24,
      ),
      swatch: (Color(0xFF2DD4BF), Color(0xFF0F766E)),
    ),
    EffectPreset(
      name: 'Black & White',
      category: 'B&W',
      settings: FilterSettings(
        brightness: 1.04,
        contrast: 1.22,
        saturate: 0.0,
        blackAndWhite: true,
        grayscale: 1.0,
      ),
      swatch: (Color(0xFFE7E5E4), Color(0xFF44403C)),
    ),
    EffectPreset(
      name: 'Studio Noir',
      category: 'B&W',
      settings: FilterSettings(
        brightness: 1.05,
        contrast: 1.32,
        saturate: 0.0,
        blackAndWhite: true,
        grayscale: 1.0,
        portraitBlur: 36,
      ),
      swatch: (Color(0xFF78716C), Color(0xFF1C1917)),
    ),
    EffectPreset(
      name: 'Vintage',
      category: 'Vintage',
      settings: FilterSettings(
        brightness: 0.98,
        contrast: 1.08,
        saturate: 0.84,
        sepia: 0.38,
      ),
      swatch: (Color(0xFFFEF3C7), Color(0xFF92400E)),
    ),
    EffectPreset(
      name: 'Matte Soft',
      category: 'Vintage',
      settings: FilterSettings(
        brightness: 1.08,
        contrast: 0.90,
        saturate: 0.84,
      ),
      swatch: (Color(0xFFF5F5F4), Color(0xFFD6D3D1)),
    ),
    EffectPreset(
      name: 'Rosy Haze',
      category: 'Film',
      settings: FilterSettings(
        brightness: 1.08,
        contrast: 1.02,
        saturate: 1.14,
        sepia: 0.06,
        softGlow: 30,
        rosyTint: 66,
        skinSmooth: 64,
      ),
      swatch: (Color(0xFFFBCFE8), Color(0xFFBE123C)),
    ),
    EffectPreset(
      name: 'Soft Glow',
      category: 'Film',
      settings: FilterSettings(
        brightness: 1.09,
        contrast: 1.11,
        saturate: 1.24,
        sepia: 0.06,
        softGlow: 68,
        rosyTint: 40,
        skinSmooth: 56,
      ),
      swatch: (Color(0xFFFEF3C7), Color(0xFFF59E0B)),
    ),
    EffectPreset(
      name: 'Soft Peach',
      category: 'Film',
      settings: FilterSettings(
        brightness: 1.10,
        contrast: 0.98,
        saturate: 1.12,
        sepia: 0.14,
        softGlow: 38,
        rosyTint: 34,
        skinSmooth: 48,
      ),
      swatch: (Color(0xFFFED7AA), Color(0xFFF97316)),
    ),
    EffectPreset(
      name: 'Crisp Clarity',
      category: 'Film',
      settings: FilterSettings(
        brightness: 1.03,
        contrast: 1.28,
        saturate: 1.08,
      ),
      swatch: (Color(0xFFE0F2FE), Color(0xFF0369A1)),
    ),
  ];
}

/// What the panel reports when the user picks an effect or moves the
/// Intensity slider: the preset's [FilterSettings] already scaled by the
/// intensity (0…1), plus the raw intensity for the coordinator's own state.
class EffectSelection {
  const EffectSelection({
    required this.preset,
    required this.intensity,
    required this.settings,
  });

  final EffectPreset preset;

  /// 0…100, as shown on the slider.
  final double intensity;

  /// [preset.settings] lerped toward neutral by [intensity].
  final FilterSettings settings;
}

/// Effects panel — mockup screen ⑪.
///
/// Category chips (All / Warm / Cool / B&W / Vintage / Film), a horizontal
/// strip of thumbnails, an Intensity slider, and a "+ Import LUT (.cube)"
/// tile at the end of the strip.
///
/// **Live thumbnails are real:** when [photo] is given, every thumbnail
/// renders the user's photo through the existing pipeline
/// ([buildOpticalFilteredImageWidget] with the preset's [FilterSettings],
/// scaled by the Intensity slider). When [photo] is null (no image layer
/// selected), the tile falls back to a labelled colour swatch.
///
/// **LUT import is UI only.** Tapping the tile shows a SnackBar —
/// "LUT import is coming on 3 Dec". Real .cube parsing is 3 Dec work.
///
/// The "Guilloche Blend" preset is deliberately NOT in this list: it needs
/// per-image processed bytes (`processedGuillocheBytes`) that a thumbnail
/// cannot produce. It stays in the existing inspector.
///
/// Wiring — the coordinator passes the selected image layer's photo and
/// applies the reported settings, mirroring how the inspector applies a
/// preset chip today:
///
/// ```dart
/// EffectsPanel(
///   photo: MemoryImage(targetImgBytes), // or FileImage / null
///   initialEffectName: 'Warm Glow',
///   initialIntensity: 70,
///   onEffectChanged: (selection) {
///     _pushUndoSnapshot();
///     setState(() => targetImg.filters = selection.settings);
///     _scheduleAutosave();
///   },
/// )
/// ```
class EffectsPanel extends StatefulWidget {
  const EffectsPanel({
    super.key,
    this.photo,
    this.initialEffectName = 'Original',
    this.initialIntensity = 70,
    required this.onEffectChanged,
  });

  /// The photo to render inside every thumbnail. Null → swatch tiles.
  final ImageProvider? photo;

  final String initialEffectName;

  /// 0…100. Mockup default is 70.
  final double initialIntensity;

  final ValueChanged<EffectSelection> onEffectChanged;

  /// Scales a preset's [FilterSettings] toward neutral by [intensity]
  /// (0…1). 1.0 = the preset exactly as defined; 0 = no effect at all.
  static FilterSettings scaleByIntensity(FilterSettings f, double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    double lerp1(double v) => 1.0 + (v - 1.0) * t;
    return FilterSettings(
      brightness: lerp1(f.brightness),
      contrast: lerp1(f.contrast),
      saturate: lerp1(f.saturate),
      sepia: f.sepia * t,
      grayscale: f.grayscale * t,
      removeWhite: f.removeWhite,
      blackAndWhite: f.blackAndWhite && t > 0.5,
      guilloche: false,
      softGlow: f.softGlow * t,
      rosyTint: f.rosyTint * t,
      skinSmooth: f.skinSmooth * t,
      portraitBlur: f.portraitBlur * t,
    );
  }

  @override
  State<EffectsPanel> createState() => _EffectsPanelState();
}

class _EffectsPanelState extends State<EffectsPanel> {
  static const List<String> _categories = <String>[
    'All',
    'Warm',
    'Cool',
    'B&W',
    'Vintage',
    'Film',
  ];

  late String _category;
  late EffectPreset _selected;
  late double _intensity;

  @override
  void initState() {
    super.initState();
    _category = 'All';
    _selected = EffectPreset.presets.firstWhere(
      (p) => p.name == widget.initialEffectName,
      orElse: () => EffectPreset.presets.first,
    );
    _intensity = widget.initialIntensity.clamp(0.0, 100.0);
  }

  List<EffectPreset> get _visible => _category == 'All'
      ? EffectPreset.presets
      : EffectPreset.presets
          .where((p) => p.category == _category || p.name == 'Original')
          .toList();

  void _emit() {
    widget.onEffectChanged(EffectSelection(
      preset: _selected,
      intensity: _intensity,
      settings: EffectsPanel.scaleByIntensity(
        _selected.settings,
        _intensity / 100.0,
      ),
    ));
  }

  void _pick(EffectPreset preset) {
    setState(() => _selected = preset);
    _emit();
  }

  void _showLutComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('LUT import is coming on 3 Dec'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _thumbnail(EffectPreset preset) {
    final lerped = EffectsPanel.scaleByIntensity(
      preset.settings,
      _intensity / 100.0,
    );
    final Widget image;
    if (widget.photo != null) {
      image = buildOpticalFilteredImageWidget(
        filters: lerped,
        childBuilder: () => Image(
          image: widget.photo!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    } else {
      image = Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[preset.swatch.$1, preset.swatch.$2],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(height: 52, child: image),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text(
              'Effects',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            Text(
              'Live preview — tap to try',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _amberDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final selected = category == _category;
              return ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) => setState(() => _category = category),
                selectedColor: _amber.withOpacity(0.2),
                backgroundColor: colorScheme.surface,
                side: BorderSide(
                  color: selected ? _amber : colorScheme.outline,
                ),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _visible.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == _visible.length) {
                // "+ Import LUT (.cube)" tile — UI only, 3 Dec for real work.
                return InkWell(
                  onTap: _showLutComingSoon,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _amber,
                        style: BorderStyle.solid,
                        width: 1.5,
                      ),
                      color: _amber.withOpacity(0.08),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(Icons.add_rounded, color: _amberDark, size: 20),
                        SizedBox(height: 2),
                        Text(
                          'Import\nLUT (.cube)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _amberDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final preset = _visible[index];
              final selected = preset.name == _selected.name;
              return InkWell(
                onTap: () => _pick(preset),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 72,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? _amber : colorScheme.outline,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(child: _thumbnail(preset)),
                      const SizedBox(height: 3),
                      Text(
                        preset.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(
                'Intensity',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _intensity,
                min: 0,
                max: 100,
                divisions: 100,
                activeColor: _amber,
                onChanged: (v) {
                  setState(() => _intensity = v);
                  _emit();
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _amber.withOpacity(0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_intensity.round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _amberDark,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
