import 'package:flutter/material.dart';

/// Single shared source of truth for the 12 placeholder templates.
///
/// Both the Templates tab and the Home "Ready Templates" entry use these
/// colours, so a template never shows one colour on Home and another on
/// the Templates screen. The artwork is still placeholder (real designs
/// land 3 Dec); [urduWord] is a real Urdu sample word shown inside the
/// card art for Urdu templates, rendered in the bundled Nastaliq face.
class QalamixTemplate {
  const QalamixTemplate({
    required this.id,
    required this.name,
    required this.size,
    required this.category,
    required this.base,
    required this.accent,
    this.urduWord,
  });

  final String id;
  final String name;
  final String size;
  final String category;
  final Color base;
  final Color accent;

  /// Real Urdu sample word for the card art, or null for non-Urdu cards.
  final String? urduWord;
}

/// The 12 placeholder templates, in the Templates tab's category order.
const qalamixTemplates = <QalamixTemplate>[
  QalamixTemplate(
    id: 'eid-post',
    name: 'Eid Post',
    size: '9:16 · Story',
    category: 'Eid & Ramadan',
    base: Color(0xFFB45309),
    accent: Color(0xFFF59E0B),
    urduWord: 'عید مبارک',
  ),
  QalamixTemplate(
    id: 'ramadan-kareem',
    name: 'Ramadan Kareem',
    size: '1:1 · Post',
    category: 'Eid & Ramadan',
    base: Color(0xFF065F46),
    accent: Color(0xFF10B981),
    urduWord: 'رمضان کریم',
  ),
  QalamixTemplate(
    id: 'shaadi-card',
    name: 'Shaadi Card',
    size: 'A4 · Print',
    category: 'Shaadi',
    base: Color(0xFF7C2D12),
    accent: Color(0xFFEA580C),
    urduWord: 'شادی مبارک',
  ),
  QalamixTemplate(
    id: 'mehndi-night',
    name: 'Mehndi Night',
    size: '9:16 · Story',
    category: 'Shaadi',
    base: Color(0xFF9D174D),
    accent: Color(0xFFF472B6),
    urduWord: 'مہندی',
  ),
  QalamixTemplate(
    id: 'sale-poster',
    name: 'Sale Poster',
    size: '1:1 · Post',
    category: 'Social',
    base: Color(0xFF1E3A5F),
    accent: Color(0xFF38BDF8),
  ),
  QalamixTemplate(
    id: 'business-card',
    name: 'Business Card',
    size: '3.5 × 2 in · Print',
    category: 'Business',
    base: Color(0xFF44403C),
    accent: Color(0xFFF59E0B),
  ),
  QalamixTemplate(
    id: 'urdu-quote',
    name: 'Urdu Quote',
    size: '1:1 · Post',
    category: 'Quotes',
    base: Color(0xFF78350F),
    accent: Color(0xFFFBBF24),
    urduWord: 'اقوالِ زریں',
  ),
  QalamixTemplate(
    id: 'motivational-quote',
    name: 'Motivational Quote',
    size: '9:16 · Story',
    category: 'Social',
    base: Color(0xFF0F766E),
    accent: Color(0xFF2DD4BF),
  ),
  QalamixTemplate(
    id: 'birthday-card',
    name: 'Birthday Card',
    size: '9:16 · Story',
    category: 'Birthday',
    base: Color(0xFF9D174D),
    accent: Color(0xFFF9A8D4),
  ),
  QalamixTemplate(
    id: 'birthday-invite',
    name: 'Birthday Invite',
    size: 'A4 · Print',
    category: 'Birthday',
    base: Color(0xFF92400E),
    accent: Color(0xFFF59E0B),
  ),
  QalamixTemplate(
    id: 'cv-modern',
    name: 'Modern CV',
    size: 'A4 · Print',
    category: 'CV',
    base: Color(0xFF1E3A5F),
    accent: Color(0xFF60A5FA),
  ),
  QalamixTemplate(
    id: 'cv-simple',
    name: 'Simple CV',
    size: 'A4 · Print',
    category: 'CV',
    base: Color(0xFF44403C),
    accent: Color(0xFFA8A29E),
  ),
];

/// Template by id, or null for an unknown id.
QalamixTemplate? qalamixTemplateById(String id) {
  for (final template in qalamixTemplates) {
    if (template.id == id) return template;
  }
  return null;
}
