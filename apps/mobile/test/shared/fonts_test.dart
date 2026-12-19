// @summary Tests that required OFL fonts are bundled with the token weights, the Nastaliq pack is optional, and nothing loads fonts at runtime.
// SG:ENG-05
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('required font families are declared in pubspec and bundled as non-empty assets', () async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    const requiredAssets = {
      'PlusJakartaSans': [
        'assets/fonts/PlusJakartaSans-SemiBold.ttf',
        'assets/fonts/PlusJakartaSans-Bold.ttf',
        'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
      ],
      'Inter': [
        'assets/fonts/Inter-Regular.ttf',
        'assets/fonts/Inter-SemiBold.ttf',
      ],
      'JetBrainsMono': ['assets/fonts/JetBrainsMono-SemiBold.ttf'],
      'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic-Regular.ttf'],
    };
    for (final entry in requiredAssets.entries) {
      expect(pubspec, contains('family: ${entry.key}'));
      for (final asset in entry.value) {
        expect(pubspec, contains('asset: $asset'));
        final data = await rootBundle.load(asset);
        expect(data.lengthInBytes, greaterThan(1000), reason: asset);
      }
    }
    for (final asset in [
      'assets/fonts/phosphor/Phosphor-Regular.ttf',
      'assets/fonts/phosphor/Phosphor-Fill.ttf',
      'assets/fonts/phosphor/Phosphor-Duotone.ttf',
    ]) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(1000), reason: asset);
    }
    final licensed = Directory('assets/fonts/licenses').listSync().whereType<File>().map((f) => f.path).toList();
    expect(licensed.length, 6);
  });

  test('every type token family that is not the optional Nastaliq pack is bundled with its weights', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    const optionalFamilies = {'NotoNastaliqUrdu'};
    final declaredFamilies = RegExp(r'^\s*-\s*family:\s*(\w+)', multiLine: true)
        .allMatches(pubspec)
        .map((m) => m.group(1)!)
        .toSet();
    final requiredFamilies = SgTokens.type.values
        .map((t) => t.fontFamily)
        .where((family) => !optionalFamilies.contains(family))
        .toSet();
    expect(
      declaredFamilies,
      {...requiredFamilies, 'PhosphorRegular', 'PhosphorFill', 'PhosphorDuotone'},
    );
  });

  test('Nastaliq is staged as an optional pack and never bundled into the base app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('NotoNastaliqUrdu')));
    final pack = Directory('assets/fonts/optional/nastaliq');
    expect(pack.existsSync(), isTrue);
    final files = pack.listSync().whereType<File>().map((f) => f.uri.pathSegments.last).toSet();
    expect(files, containsAll(['NotoNastaliqUrdu-Regular.ttf', 'NotoNastaliqUrdu-Bold.ttf', 'OFL.txt', 'manifest.json']));
    expect(pubspec, isNot(contains('assets/fonts/optional/')));
  });

  test('production code never loads fonts at runtime', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (RegExp(r'\b(FontLoader|loadFontFromList)\b|fonts\.googleapis|fonts\.gstatic').hasMatch(source)) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('brand and icon code does no disk or crypto work on the UI isolate', () {
    final offenders = <String>[];
    for (final path in [
      'lib/shared/sg_icon.dart',
      'lib/shared/sg_logo.dart',
      'lib/shared/generated/sargoshi_icons.g.dart',
    ]) {
      final source = File(path).readAsStringSync();
      if (RegExp(r"import\s+'dart:(io|isolate)'|package:crypto/").hasMatch(source)) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });
}
