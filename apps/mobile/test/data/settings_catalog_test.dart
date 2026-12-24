// @summary Tests for ENG-29 generated settings catalogue: every CSV row exists with exact fields, search index works and overrides resolve by scope.
// SG:ENG-29 — settings engine generated from settings.csv with defaults, scopes, override resolution and search index.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/generated/sg_settings_catalog.g.dart';
import 'package:sargoshi/data/sg_safe_mode_setting.dart';

List<String> _parseCsvLine(String line) {
  final cells = <String>[];
  final buffer = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        buffer.write(ch);
      }
    } else if (ch == '"') {
      quoted = true;
    } else if (ch == ',') {
      cells.add(buffer.toString().trim());
      buffer.clear();
    } else {
      buffer.write(ch);
    }
  }
  cells.add(buffer.toString().trim());
  return cells;
}

void main() {
  test('ENG-29 every settings.csv row exists in the generated catalogue with exact fields', () {
    final lines = File('../../docs/spec-data/settings.csv')
        .readAsLinesSync()
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final header = _parseCsvLine(lines.first);
    expect(header, <String>[
      'id', 'group_letter', 'group', 'setting', 'options', 'default', 'scope',
      'feature', 'new_v5', 'new_v6', 'blueprint_ref',
    ]);
    final rows = lines.skip(1).map(_parseCsvLine).toList();
    expect(rows.length, 276);
    expect(SgSettingsCatalog.length, rows.length);
    expect(sgSettingDefinitions.map((d) => d.id).toSet().length, rows.length);
    for (final cells in rows) {
      final id = cells[0];
      final def = SgSettingsCatalog.findById(id);
      expect(def, isNotNull, reason: 'missing $id');
      expect(def!.groupLetter, cells[1], reason: '$id group letter');
      expect(def.group, cells[2], reason: '$id group');
      expect(def.setting, cells[3], reason: '$id setting');
      expect(def.optionsText, cells[4], reason: '$id options');
      expect(def.defaultValue, cells[5], reason: '$id default');
      expect(def.scopeText, cells[6], reason: '$id scope');
      expect(def.feature, cells[7], reason: '$id feature');
      expect(def.newV5, cells[8] == '1', reason: '$id new_v5');
      expect(def.newV6, cells[9] == '1', reason: '$id new_v6');
      expect(def.blueprintRef, cells[10], reason: '$id blueprint_ref');
      final expectedScopes = <SgSettingScope>[];
      for (final part in cells[6].split(',')) {
        final letter = part.trim().split(RegExp(r'\s+')).first;
        final scope = switch (letter) {
          'G' => SgSettingScope.global,
          'C' => SgSettingScope.chat,
          'P' => SgSettingScope.contact,
          'D' => SgSettingScope.device,
          _ => throw StateError('bad scope $letter in $id'),
        };
        if (!expectedScopes.contains(scope)) expectedScopes.add(scope);
      }
      expect(def.scopes, expectedScopes, reason: '$id parsed scopes');
      if (cells[5] == 'n/a') expect(def.isAction, isTrue, reason: '$id action');
    }
  });

  test('ENG-29 STN-14 action metadata matches STN-14 engine constants', () {
    final def = SgSettingsCatalog.findById(SgSafeModeSetting.id)!;
    expect(def.groupLetter, SgSafeModeSetting.groupLetter);
    expect(def.setting, SgSafeModeSetting.settingText);
    expect(def.optionsText, SgSafeModeSetting.optionsText);
    expect(def.defaultValue, SgSafeModeSetting.defaultValue);
    expect(def.scopeText, SgSafeModeSetting.scope);
    expect(def.feature, SgSafeModeSetting.featureId);
    expect(def.isAction, isTrue);
  });

  test('ENG-29 search index finds settings by id, title, group, options and feature', () {
    expect(SgSettingsCatalog.search('STN-14').first.id, 'STN-14');
    final safe = SgSettingsCatalog.search('safe mode');
    expect(safe.map((d) => d.id), contains('STN-14'));
    expect(SgSettingsCatalog.search('STN-15').first.id, 'STN-15');
    expect(
      SgSettingsCatalog.search('Vault').any((d) => d.groupLetter == 'D'),
      isTrue,
    );
    expect(SgSettingsCatalog.search('daily').map((d) => d.optionsText), isNotEmpty);
    expect(SgSettingsCatalog.search('PRV-02').first.feature, 'PRV-02');
    expect(SgSettingsCatalog.search('   '), isEmpty);
    expect(SgSettingsCatalog.search('zzzz-no-setting'), isEmpty);
    expect(SgSettingsCatalog.byGroup('N').map((d) => d.id), contains('STN-14'));
  });

  test('ENG-29 overrides resolve per contact, chat, device then global and reset to default', () {
    final overrides = SgSettingOverrides();
    final chatSetting = SgSettingsCatalog.findById('STB-06')!;
    expect(chatSetting.supports(SgSettingScope.chat), isTrue);
    expect(overrides.resolve('STB-06', chatId: 'c1').value, chatSetting.defaultValue);
    expect(overrides.resolve('STB-06', chatId: 'c1').isOverridden, isFalse);

    overrides.setGlobal('STB-06', 'Off');
    expect(overrides.resolve('STB-06').value, 'Off');
    expect(overrides.resolve('STB-06').source, SgSettingValueSource.global);
    overrides.setChat('c1', 'STB-06', 'On');
    expect(overrides.resolve('STB-06', chatId: 'c1').value, 'On');
    expect(overrides.resolve('STB-06', chatId: 'c1').source, SgSettingValueSource.chat);
    expect(overrides.resolve('STB-06', chatId: 'c2').value, 'Off');
    expect(overrides.changedIds(), contains('STB-06'));

    overrides.setContact('p1', 'STB-01', 'Nobody');
    expect(overrides.resolve('STB-01', contactId: 'p1', chatId: 'c1').source, SgSettingValueSource.contact);
    expect(overrides.resolve('STB-01', contactId: 'p1', chatId: 'c1').value, 'Nobody');

    final deviceSetting = sgSettingDefinitions.firstWhere(
      (d) => d.supports(SgSettingScope.device) && !d.isAction,
    );
    overrides.setDevice('d1', deviceSetting.id, 'Device override');
    expect(overrides.resolve(deviceSetting.id, deviceId: 'd1').source, SgSettingValueSource.device);
    expect(overrides.resolve(deviceSetting.id, deviceId: 'd2').source, SgSettingValueSource.defaultValue);

    final noGlobal = sgSettingDefinitions.firstWhere(
      (d) => !d.supports(SgSettingScope.global) && !d.isAction,
    );
    expect(() => overrides.setGlobal(noGlobal.id, 'x'), throwsArgumentError);
    expect(() => overrides.setChat('c1', 'STN-14', 'on'), throwsArgumentError);
    expect(() => overrides.setGlobal('NOPE-01', 'x'), throwsArgumentError);
    expect(() => overrides.setChat('c1', 'STB-06', '  '), throwsArgumentError);

    overrides.reset('STB-06', scope: SgSettingScope.chat, targetId: 'c1');
    expect(overrides.resolve('STB-06', chatId: 'c1').value, 'Off');
    overrides.reset('STB-06');
    expect(overrides.resolve('STB-06').value, chatSetting.defaultValue);
    expect(overrides.changedIds(), isNot(contains('STB-06')));
    expect(overrides.resolve('STN-14').value, 'n/a');
    expect(overrides.resolve('STN-14').source, SgSettingValueSource.defaultValue);
  });
}
