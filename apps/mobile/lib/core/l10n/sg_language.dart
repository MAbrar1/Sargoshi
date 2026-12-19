// @summary App language setting STL-01: System, English and Urdu, locale resolution and persisted Riverpod providers.
// SG:ENG-07 — English and Urdu locale resolution with a System default.
// SG:LOC-01 — RTL Urdu selection drives the app locale.
// SG:STL-01 — setting STL-01 "App language" options English, Urdu, default System, scope G.
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/sg_platform_bridge.dart';

enum SgAppLanguage { system, en, ur }

extension SgAppLanguageWire on SgAppLanguage {
  static SgAppLanguage fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgAppLanguage.system;
    for (final language in SgAppLanguage.values) {
      if (language.name == text) return language;
    }
    throw FormatException('Unknown app language: "$value"');
  }
}

/// STL-01 metadata from docs/spec-data/settings.csv. Labels live in the ARB files.
abstract final class SgAppLanguageSetting {
  static const String id = 'STL-01';
  static const String featureId = 'LOC-01';
  static const String groupKey = 'groupLanguageAndRegion';
  static const String labelKey = 'languageSettingLabel';
  static const List<SgAppLanguage> options = [
    SgAppLanguage.system,
    SgAppLanguage.en,
    SgAppLanguage.ur,
  ];
  static const SgAppLanguage defaultLanguage = SgAppLanguage.system;
  static const String scope = 'G';
}

/// Resolves the active locale. System uses Urdu when the phone language is Urdu, else English.
Locale resolveAppLocale(SgAppLanguage setting, Locale systemLocale) {
  return switch (setting) {
    SgAppLanguage.en => const Locale('en'),
    SgAppLanguage.ur => const Locale('ur'),
    SgAppLanguage.system =>
      systemLocale.languageCode == 'ur'
          ? const Locale('ur')
          : const Locale('en'),
  };
}

final sgSystemLocaleProvider = Provider<Locale>(
  (ref) => PlatformDispatcher.instance.locale,
);

class SgAppLanguageNotifier extends Notifier<SgAppLanguage> {
  @override
  SgAppLanguage build() => SgAppLanguageWire.fromWire(
    ref.watch(sgInitialSettingsProvider).appLanguage,
  );

  Future<void> setLanguage(SgAppLanguage language) async {
    if (state == language) return;
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.appLanguage, language.name);
    state = language;
  }
}

final sgAppLanguageProvider =
    NotifierProvider<SgAppLanguageNotifier, SgAppLanguage>(
      SgAppLanguageNotifier.new,
    );

final sgResolvedLocaleProvider = Provider<Locale>((ref) {
  final setting = ref.watch(sgAppLanguageProvider);
  final system = ref.watch(sgSystemLocaleProvider);
  return resolveAppLocale(setting, system);
});
