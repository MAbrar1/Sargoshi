// @summary Tests for English and Urdu ARB files, ICU plurals, placeholders and the STL-01 app language setting with RTL locale switching.
// SG:ENG-07 SG:LOC-01 SG:STL-01
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/app/sg_shell.dart';
import 'package:sargoshi/core/adaptive/sg_lite_ui.dart';
import 'package:sargoshi/core/l10n/sg_contrast_messages.dart';
import 'package:sargoshi/core/l10n/sg_language.dart';
import 'package:sargoshi/core/l10n/sg_numbers.dart';
import 'package:sargoshi/core/theme/sg_contrast.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../../support/sg_test_support.dart';

Map<String, dynamic> _arb(String path) {
  return jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
}

Set<String> _messageKeys(Map<String, dynamic> arb) {
  return arb.keys.where((key) => !key.startsWith('@')).toSet();
}

void main() {
  test('English and Urdu ARB files have the same keys, placeholders and no empty strings', () {
    final en = _arb('lib/l10n/app_en.arb');
    final ur = _arb('lib/l10n/app_ur.arb');
    expect(en['@@locale'], 'en');
    expect(ur['@@locale'], 'ur');
    expect(_messageKeys(ur), _messageKeys(en));

    for (final key in _messageKeys(en)) {
      final enText = en[key];
      final urText = ur[key];
      expect(enText, isA<String>(), reason: '$key must be a string in English');
      expect(urText, isA<String>(), reason: '$key must be a string in Urdu');
      expect(
        (enText as String).trim(),
        isNotEmpty,
        reason: '$key is empty in English',
      );
      expect(
        (urText as String).trim(),
        isNotEmpty,
        reason: '$key is empty in Urdu',
      );
      expect(
        urText.runes.any((rune) => rune >= 0x0600 && rune <= 0x06FF),
        isTrue,
        reason: '$key has no Urdu script text',
      );
    }

    final plural = en['messageCount'] as String;
    expect(plural, contains('plural'));
    expect((ur['messageCount'] as String), contains('plural'));
    final accentMeta =
        en['@contrastGuardAccentWhiteUnreachable'] as Map<String, dynamic>;
    expect(
      (accentMeta['placeholders'] as Map<String, dynamic>).containsKey(
        'accentId',
      ),
      isTrue,
    );
    expect(
      (en['contrastGuardAccentWhiteUnreachable'] as String),
      contains('{accentId}'),
    );
    expect(
      (ur['contrastGuardAccentWhiteUnreachable'] as String),
      contains('{accentId}'),
    );
    expect((en['@summary'] as String).trim(), isNotEmpty);
    expect((ur['@summary'] as String).trim(), isNotEmpty);
  });

  test('generated localisations render ICU plurals and placeholders in both languages', () async {
    final en = await SgLocalizations.delegate.load(const Locale('en'));
    final ur = await SgLocalizations.delegate.load(const Locale('ur'));
    expect(SgLocalizations.delegate.isSupported(const Locale('ur')), isTrue);
    expect(en.appTitle, 'Sargoshi');
    expect(ur.appTitle, 'سرگوشی');
    expect(en.messageCount(0), 'No messages');
    expect(en.messageCount(1), '1 message');
    expect(en.messageCount(3), '3 messages');
    expect(ur.messageCount(0), 'کوئی پیغام نہیں');
    expect(ur.messageCount(1), '1 پیغام');
    expect(ur.messageCount(3), '3 پیغامات');
    expect(en.contrastGuardAccentWhiteUnreachable('rose'), contains('rose'));
    expect(ur.contrastGuardAccentWhiteUnreachable('rose'), contains('rose'));
    expect(en.languageSettingLabel, 'App language');
    expect(ur.languageSettingLabel, 'ایپ کی زبان');
  });

  test('setting metadata keys exist in both ARB files', () {
    final en = _arb('lib/l10n/app_en.arb');
    final ur = _arb('lib/l10n/app_ur.arb');
    for (final key in [
      SgAppLanguageSetting.labelKey,
      SgAppLanguageSetting.groupKey,
      SgNumberSetting.labelKey,
      SgNumberSetting.groupKey,
      SgLiteUiSetting.labelKey,
      SgLiteUiSetting.groupKey,
    ]) {
      expect(_messageKeys(en), contains(key));
      expect(_messageKeys(ur), contains(key));
    }
  });

  test(
    'contrast guard failures resolve to English or Urdu copy from ARB',
    () async {
      final en = await SgLocalizations.delegate.load(const Locale('en'));
      final ur = await SgLocalizations.delegate.load(const Locale('ur'));
      SgContrastException pairRefused() {
        try {
          SgContrastGuard.requirePass(
            foreground: const Color(0xFF666666),
            background: const Color(0xFF000000),
            label: 'Input outline',
          );
        } on SgContrastException catch (error) {
          return error;
        }
        fail('requirePass must throw for a low contrast pair');
      }

      final pair = pairRefused();
      expect(SgContrastMessages.of(en, pair), contains('4.5:1'));
      expect(SgContrastMessages.of(en, pair), contains('refused'));
      final urPair = SgContrastMessages.of(ur, pair);
      expect(urPair, contains('4.5:1'));
      expect(urPair, contains('مسترد'));
      expect(urPair, isNot(contains('refused')));

      const whiteFail = SgContrastException(
        kind: SgContrastFailure.accentWhiteUnreachable,
        accentId: 'rose',
      );
      expect(
        SgContrastMessages.of(en, whiteFail),
        'The selected accent rose cannot reach 4.5:1 with white text.',
      );
      expect(SgContrastMessages.of(ur, whiteFail), contains('rose'));

      const inkFail = SgContrastException(
        kind: SgContrastFailure.accentUnreachable,
      );
      expect(
        SgContrastMessages.of(en, inkFail),
        contains('Choose another accent'),
      );
      expect(SgContrastMessages.of(ur, inkFail), contains('دوسرا رنگ'));

      const themeFail = SgContrastException(
        kind: SgContrastFailure.themeFails,
        themeId: 'dusk',
        accentId: 'rose',
      );
      expect(SgContrastMessages.of(en, themeFail), contains('dusk'));
      expect(SgContrastMessages.of(en, themeFail), contains('rose'));
      expect(SgContrastMessages.of(ur, themeFail), contains('dusk'));
    },
  );

  test('STL-01 metadata and locale resolution follow the setting and the system language', () {
    expect(SgAppLanguageSetting.id, 'STL-01');
    expect(SgAppLanguageSetting.featureId, 'LOC-01');
    expect(SgAppLanguageSetting.options, [
      SgAppLanguage.system,
      SgAppLanguage.en,
      SgAppLanguage.ur,
    ]);
    expect(SgAppLanguageSetting.defaultLanguage, SgAppLanguage.system);
    expect(SgAppLanguageSetting.scope, 'G');
    expect(SgAppLanguageWire.fromWire(null), SgAppLanguage.system);
    expect(SgAppLanguageWire.fromWire(''), SgAppLanguage.system);
    expect(() => SgAppLanguageWire.fromWire('fr'), throwsFormatException);

    expect(
      resolveAppLocale(SgAppLanguage.system, const Locale('ur')),
      const Locale('ur'),
    );
    expect(
      resolveAppLocale(SgAppLanguage.system, const Locale('ur', 'PK')),
      const Locale('ur'),
    );
    expect(
      resolveAppLocale(SgAppLanguage.system, const Locale('en')),
      const Locale('en'),
    );
    expect(
      resolveAppLocale(SgAppLanguage.system, const Locale('fr')),
      const Locale('en'),
    );
    expect(
      resolveAppLocale(SgAppLanguage.en, const Locale('ur')),
      const Locale('en'),
    );
    expect(
      resolveAppLocale(SgAppLanguage.ur, const Locale('en')),
      const Locale('ur'),
    );
  });

  test(
    'changing STL-01 persists the language and rejects invalid stored values',
    () async {
      final bridge = RecordingPlatformBridge();
      final container = ProviderContainer.test(
        overrides: [
          sgPlatformBridgeProvider.overrideWithValue(bridge),
          sgDeviceFactsProvider.overrideWithValue(testT2Facts),
          sgInitialSettingsProvider.overrideWithValue(
            const SgInitialSettings(),
          ),
          sgSystemLocaleProvider.overrideWithValue(const Locale('ur')),
        ],
      );
      expect(container.read(sgAppLanguageProvider), SgAppLanguage.system);
      expect(container.read(sgResolvedLocaleProvider), const Locale('ur'));
      await container
          .read(sgAppLanguageProvider.notifier)
          .setLanguage(SgAppLanguage.en);
      expect(container.read(sgAppLanguageProvider), SgAppLanguage.en);
      expect(container.read(sgResolvedLocaleProvider), const Locale('en'));
      expect(bridge.writes[SgSettingKeys.appLanguage], 'en');
      await container
          .read(sgAppLanguageProvider.notifier)
          .setLanguage(SgAppLanguage.ur);
      expect(container.read(sgResolvedLocaleProvider), const Locale('ur'));
      expect(bridge.writes[SgSettingKeys.appLanguage], 'ur');
    },
  );

  test('a failed platform write leaves the app language unchanged', () async {
    final container = ProviderContainer.test(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(
          RecordingPlatformBridge(failWrites: true),
        ),
        sgDeviceFactsProvider.overrideWithValue(testT2Facts),
        sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
      ],
    );
    await expectLater(
      container
          .read(sgAppLanguageProvider.notifier)
          .setLanguage(SgAppLanguage.ur),
      throwsStateError,
    );
    expect(container.read(sgAppLanguageProvider), SgAppLanguage.system);
  });

  testWidgets(
    'app language Urdu switches the app to right-to-left and English back to left-to-right',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(appLanguage: 'ur', child: const SargoshiApp()),
      );
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
        const Locale('ur'),
      );
      expect(
        Directionality.of(tester.element(find.byType(SgShell))),
        TextDirection.rtl,
      );
      final urContext = tester.element(find.byType(SgShell));
      expect(SgLocalizations.of(urContext).appTitle, 'سرگوشی');

      await tester.pumpWidget(
        sgTestScope(appLanguage: 'en', child: const SargoshiApp()),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
        const Locale('en'),
      );
      expect(
        Directionality.of(tester.element(find.byType(SgShell))),
        TextDirection.ltr,
      );
      final enContext = tester.element(find.byType(SgShell));
      expect(SgLocalizations.of(enContext).appTitle, 'Sargoshi');
    },
  );
}
