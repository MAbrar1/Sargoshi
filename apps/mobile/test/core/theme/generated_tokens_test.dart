// @summary Verifies generated design tokens match docs/blueprint/design-tokens.json.
// SG:ENG-03
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

int _argb(String hex) => 0xFF000000 | int.parse(hex.substring(1), radix: 16);

void main() {
  late Map<String, dynamic> source;

  setUpAll(() {
    final file = File('../../docs/blueprint/design-tokens.json');
    expect(file.existsSync(), isTrue, reason: 'blueprint tokens must exist next to apps/mobile');
    source = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  });

  test('all 11 themes match design-tokens.json token for token', () {
    final themes = source['themes'] as Map<String, dynamic>;
    expect(SgTokens.themes.length, 11);
    expect(SgTokens.themes.keys.toSet(), themes.keys.toSet());
    for (final entry in themes.entries) {
      final generated = SgTokens.themes[entry.key]!;
      final expected = entry.value as Map<String, dynamic>;
      expect(generated.name, expected['name'], reason: '${entry.key}.name');
      expect(generated.scheme, expected['scheme'], reason: '${entry.key}.scheme');
      expect(generated.bg.toARGB32(), _argb(expected['bg'] as String), reason: '${entry.key}.bg');
      expect(generated.s1.toARGB32(), _argb(expected['s1'] as String), reason: '${entry.key}.s1');
      expect(generated.s2.toARGB32(), _argb(expected['s2'] as String), reason: '${entry.key}.s2');
      expect(generated.s3.toARGB32(), _argb(expected['s3'] as String), reason: '${entry.key}.s3');
      expect(generated.line.toARGB32(), _argb(expected['line'] as String), reason: '${entry.key}.line');
      expect(generated.outline.toARGB32(), _argb(expected['outline'] as String), reason: '${entry.key}.outline');
      expect(generated.text.toARGB32(), _argb(expected['text'] as String), reason: '${entry.key}.text');
      expect(generated.text2.toARGB32(), _argb(expected['text2'] as String), reason: '${entry.key}.text2');
      expect(generated.bubbleIn.toARGB32(), _argb(expected['bubbleIn'] as String), reason: '${entry.key}.bubbleIn');
      expect(generated.onBubbleIn.toARGB32(), _argb(expected['onBubbleIn'] as String), reason: '${entry.key}.onBubbleIn');
      expect(generated.scrim.toARGB32(), _argb(expected['scrim'] as String), reason: '${entry.key}.scrim');
      expect(generated.success.toARGB32(), _argb(expected['success'] as String), reason: '${entry.key}.success');
      expect(generated.warning.toARGB32(), _argb(expected['warning'] as String), reason: '${entry.key}.warning');
      expect(generated.danger.toARGB32(), _argb(expected['danger'] as String), reason: '${entry.key}.danger');
      expect(generated.info.toARGB32(), _argb(expected['info'] as String), reason: '${entry.key}.info');
      expect(generated.vault.toARGB32(), _argb(expected['vault'] as String), reason: '${entry.key}.vault');
      expect(generated.vaultInk.toARGB32(), _argb(expected['vaultInk'] as String), reason: '${entry.key}.vaultInk');
      expect(generated.onVault.toARGB32(), _argb(expected['onVault'] as String), reason: '${entry.key}.onVault');
    }
  });

  test('all 12 accents match design-tokens.json for every theme', () {
    final accents = source['accents'] as Map<String, dynamic>;
    expect(SgTokens.accents.length, 12);
    expect(SgTokens.accents.keys.toSet(), accents.keys.toSet());
    for (final entry in accents.entries) {
      final generated = SgTokens.accents[entry.key]!;
      final expected = entry.value as Map<String, dynamic>;
      expect(generated.name, expected['name'], reason: '${entry.key}.name');
      expect(generated.fill.toARGB32(), _argb(expected['fill'] as String), reason: '${entry.key}.fill');
      for (final themeId in SgTokens.themes.keys) {
        expect(
          generated.byTheme[themeId]!.toARGB32(),
          _argb(expected[themeId] as String),
          reason: '${entry.key}.$themeId',
        );
      }
    }
  });

  test('brand, spacing, radius, motion, type, window, target and scale tokens match', () {
    final brand = source['brand'] as Map<String, dynamic>;
    expect(SgTokens.brand.ember.toARGB32(), _argb(brand['ember'] as String));
    expect(SgTokens.brand.rose.toARGB32(), _argb(brand['rose'] as String));
    expect(SgTokens.brand.orchid.toARGB32(), _argb(brand['orchid'] as String));
    final gradients = brand['gradient'] as Map<String, dynamic>;
    expect(
      SgTokens.brand.dawnGradient.map((c) => c.toARGB32()).toList(),
      (gradients['dawn'] as List<dynamic>).map((h) => _argb(h as String)).toList(),
    );
    expect(
      SgTokens.brand.vaultGradient.map((c) => c.toARGB32()).toList(),
      (gradients['vault'] as List<dynamic>).map((h) => _argb(h as String)).toList(),
    );
    expect(SgTokens.space, (source['space'] as List<dynamic>).map((v) => (v as num).toDouble()).toList());
    final radius = source['radius'] as Map<String, dynamic>;
    expect(SgTokens.radius, radius.map((k, v) => MapEntry(k, (v as num).toDouble())));
    expect(SgTokens.elevation, Map<String, String>.from(source['elevation'] as Map<String, dynamic>));
    final motion = source['motion'] as Map<String, dynamic>;
    expect(SgTokens.motion.micro, Duration(milliseconds: motion['micro'] as int));
    expect(SgTokens.motion.standard, Duration(milliseconds: motion['standard'] as int));
    expect(SgTokens.motion.screen, Duration(milliseconds: motion['screen'] as int));
    expect(SgTokens.motion.emphasis, Duration(milliseconds: motion['emphasis'] as int));
    final spring = motion['springSheet'] as Map<String, dynamic>;
    expect(SgTokens.motion.springStiffness, (spring['stiffness'] as num).toDouble());
    expect(SgTokens.motion.springDamping, (spring['damping'] as num).toDouble());
    expect(SgTokens.motion.reduceGuidance, motion['reduce'] as String);
    final types = source['type'] as Map<String, dynamic>;
    expect(SgTokens.type.keys.toSet(), types.keys.toSet());
    for (final entry in types.entries) {
      final generated = SgTokens.type[entry.key]!;
      final expected = entry.value as List<dynamic>;
      expect(generated.fontFamily, expected[0] as String, reason: '${entry.key}.family');
      expect(generated.fontWeight, (expected[1] as num).toInt(), reason: '${entry.key}.weight');
      expect(generated.fontSize, (expected[2] as num).toDouble(), reason: '${entry.key}.size');
      expect(generated.lineHeight, (expected[3] as num).toDouble(), reason: '${entry.key}.lineHeight');
    }
    final windows = source['windowClasses'] as Map<String, dynamic>;
    expect(SgTokens.windowClasses, windows.map((k, v) => MapEntry(k, (v as num).toDouble())));
    final target = source['target'] as Map<String, dynamic>;
    expect(SgTokens.target.min, (target['min'] as num).toDouble());
    expect(SgTokens.target.comfortable, (target['comfortable'] as num).toDouble());
    final fontScale = source['fontScale'] as Map<String, dynamic>;
    expect(SgTokens.fontScale.min, (fontScale['min'] as num).toDouble());
    expect(SgTokens.fontScale.max, (fontScale['max'] as num).toDouble());
  });
}
