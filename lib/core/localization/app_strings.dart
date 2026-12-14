import 'package:flutter/material.dart';
import 'app_en.dart';

export 'app_en.dart';

/// Centralized English Localization Dictionary
/// Sourced directly from app_en.dart
class AppStrings {
  AppStrings._();

  static const List<Map<String, String>> supportedLanguages = [
    {'code': 'en', 'name': 'English', 'native': 'English'},
  ];

  /// Get English-only string from dictionary by key
  static String get(String key, [String? langCode]) {
    return appEn[key] ?? key;
  }

  /// English-only inline string resolver
  static String t(String? langCode, {required String en, String? gu, String? hi}) {
    return en;
  }

  /// Category name resolver translating Dhaga/Thread appropriately
  static String categoryName(String cat, [String? langCode]) {
    final lower = cat.trim().toLowerCase();
    if (lower == 'dhaga' || lower == 'daga' || lower == 'thread') {
      return t(langCode, en: 'Thread', gu: 'દોરા / ધાગા', hi: 'धागा');
    } else if (lower == 'beads') {
      return t(langCode, en: 'Beads', gu: 'મોતી (Beads)', hi: 'मोती');
    } else if (lower == 'sequence') {
      return t(langCode, en: 'Sequence', gu: 'સીક્વન્સ', hi: 'सीक्वेंस');
    }
    return cat;
  }
}

/// Extension for fast, type-safe access in any BuildContext
extension AppLocalizationExtension on BuildContext {
  String tr(String key, [String? langCode]) {
    return AppStrings.get(key, langCode ?? 'en');
  }
}
