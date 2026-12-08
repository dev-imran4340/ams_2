import 'package:flutter/material.dart';

/// Represents a 4-color brand palette for AMS 2.
/// Only the 4 core brand tokens (`primary`, `litePrimary`, `secondary`, `liteSecondary`)
/// are customized while neutrals, semantic status colors, and dark/light surfaces remain intact.
class AppColorTheme {
  final String id;
  final String name;
  final String subtitle;
  final Color primary;
  final Color litePrimary;
  final Color secondary;
  final Color liteSecondary;

  const AppColorTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.primary,
    required this.litePrimary,
    required this.secondary,
    required this.liteSecondary,
  });

  static const String customId = 'custom';

  static const List<AppColorTheme> presets = [
    AppColorTheme(
      id: 'crimson',
      name: 'Crimson Corporate',
      subtitle: 'Deep crimson & ruby accent',
      primary: Color(0xFF4C0404),
      litePrimary: Color(0xFFFFAEAE),
      secondary: Color(0xFFAF1E1E),
      liteSecondary: Color(0xFFF67F7F),
    ),
    AppColorTheme(
      id: 'navy_teal',
      name: 'Corporate Navy & Teal',
      subtitle: 'Classic executive navy & teal',
      primary: Color(0xFF012B43),
      litePrimary: Color(0xFF99BBD6),
      secondary: Color(0xFF0DA6A3),
      liteSecondary: Color(0xFFB4E3E4),
    ),
    AppColorTheme(
      id: 'emerald',
      name: 'Forest Emerald',
      subtitle: 'Deep forest & fresh mint',
      primary: Color(0xFF064E3B),
      litePrimary: Color(0xFFA7F3D0),
      secondary: Color(0xFF059669),
      liteSecondary: Color(0xFF6EE7B7),
    ),
    AppColorTheme(
      id: 'indigo',
      name: 'Royal Indigo',
      subtitle: 'Midnight indigo & violet glow',
      primary: Color(0xFF1E1B4B),
      litePrimary: Color(0xFFC7D2FE),
      secondary: Color(0xFF4F46E5),
      liteSecondary: Color(0xFFA5B4FC),
    ),
  ];

  static AppColorTheme get defaultTheme => presets.first;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'primary': primary.toARGB32(),
        'litePrimary': litePrimary.toARGB32(),
        'secondary': secondary.toARGB32(),
        'liteSecondary': liteSecondary.toARGB32(),
      };

  factory AppColorTheme.fromJson(Map<String, dynamic> json) {
    return AppColorTheme(
      id: json['id']?.toString() ?? customId,
      name: json['name']?.toString() ?? 'Custom Theme',
      subtitle: json['subtitle']?.toString() ?? 'User-defined 4-color palette',
      primary: Color((json['primary'] as num?)?.toInt() ?? defaultTheme.primary.toARGB32()),
      litePrimary: Color((json['litePrimary'] as num?)?.toInt() ?? defaultTheme.litePrimary.toARGB32()),
      secondary: Color((json['secondary'] as num?)?.toInt() ?? defaultTheme.secondary.toARGB32()),
      liteSecondary: Color((json['liteSecondary'] as num?)?.toInt() ?? defaultTheme.liteSecondary.toARGB32()),
    );
  }
}
