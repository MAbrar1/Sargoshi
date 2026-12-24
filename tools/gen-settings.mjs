#!/usr/bin/env node
// Generate the Dart settings catalogue from docs/spec-data/settings.csv.
// Usage: node tools/gen-settings.mjs [--check]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const CSV_PATH = path.join(ROOT, 'docs', 'spec-data', 'settings.csv');
const OUTPUT = path.join(ROOT, 'apps', 'mobile', 'lib', 'data', 'generated', 'sg_settings_catalog.g.dart');
const HEADER = ['id', 'group_letter', 'group', 'setting', 'options', 'default', 'scope', 'feature', 'new_v5', 'new_v6', 'blueprint_ref'];
const SCOPE_LETTERS = ['G', 'C', 'P', 'D'];
const GROUP_NAMES = {
  A: 'Account and profile', B: 'Privacy', C: 'Security', D: 'Vault', E: 'Chats', F: 'Notifications',
  G: 'Media and storage', H: 'Calls and presenting', I: 'AI', J: 'Backup', K: 'Appearance',
  L: 'Language and region', M: 'Accessibility', N: 'Advanced and About',
};

function fail(message) { throw new Error(message); }

/** RFC 4180 CSV parser: quoted fields, commas, quotes and newlines inside quotes. */
export function parseCsv(text) {
  const rows = [];
  let row = [];
  let field = '';
  let quoted = false;
  let justClosedQuote = false;
  const pushField = () => { row.push(field); field = ''; justClosedQuote = false; };
  const pushRow = () => { pushField(); rows.push(row); row = []; };
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (quoted) {
      if (ch === '"') {
        if (text[i + 1] === '"') { field += '"'; i++; }
        else { quoted = false; justClosedQuote = true; }
      } else if (ch === '\uFEFF') {
        continue;
      } else {
        field += ch;
      }
      continue;
    }
    if (ch === '"') {
      if (field.length !== 0 || justClosedQuote) fail(`Unexpected quote at character ${i}`);
      quoted = true;
    } else if (ch === ',') {
      pushField();
    } else if (ch === '\n') {
      if (field.endsWith('\r')) field = field.slice(0, -1);
      pushRow();
    } else if (ch === '\r') {
      if (text[i + 1] === '\n') continue;
      pushRow();
    } else if (justClosedQuote) {
      fail(`Unexpected character after closing quote at character ${i}`);
    } else {
      field += ch;
    }
  }
  if (quoted) fail('Unclosed quoted field');
  if (field.length !== 0 || justClosedQuote || row.length !== 0) pushRow();
  return rows.filter((r) => !(r.length === 1 && r[0].trim() === ''));
}

/** Parses the settings CSV into objects and validates every row strictly. */
export function parseSettingsCsv(text) {
  const rows = parseCsv(text);
  if (rows.length === 0) fail('settings.csv is empty');
  const header = rows[0].map((h) => h.trim());
  if (header.length !== HEADER.length || header.some((h, i) => h !== HEADER[i])) {
    fail(`settings.csv header must be: ${HEADER.join(',')}`);
  }
  const seen = new Map();
  const groupByLetter = new Map();
  const items = [];
  for (let r = 1; r < rows.length; r++) {
    const cells = rows[r];
    if (cells.length !== HEADER.length) {
      fail(`settings.csv row ${r + 1} has ${cells.length} columns, expected ${HEADER.length}`);
    }
    const row = Object.fromEntries(HEADER.map((h, i) => [h, cells[i].trim()]));
    if (!/^ST[A-Z]-\d{2}$/.test(row.id)) fail(`settings.csv row ${r + 1}: bad id ${JSON.stringify(row.id)}`);
    if (seen.has(row.id)) fail(`settings.csv row ${r + 1}: duplicate id ${row.id} (first at row ${seen.get(row.id) + 1})`);
    seen.set(row.id, r);
    if (!GROUP_NAMES[row.group_letter]) fail(`settings.csv row ${r + 1}: unknown group letter ${JSON.stringify(row.group_letter)}`);
    if (!row.group) fail(`settings.csv row ${r + 1}: missing group name`);
    const knownGroup = groupByLetter.get(row.group_letter);
    if (knownGroup && knownGroup !== row.group) {
      fail(`settings.csv row ${r + 1}: group ${row.group_letter} is "${knownGroup}" and "${row.group}"`);
    }
    groupByLetter.set(row.group_letter, row.group);
    if (!row.setting) fail(`settings.csv row ${r + 1}: missing setting text`);
    if (!row.options) fail(`settings.csv row ${r + 1}: missing options`);
    if (!row.default) fail(`settings.csv row ${r + 1}: missing default`);
    if (!row.feature) fail(`settings.csv row ${r + 1}: missing feature`);
    if (!row.blueprint_ref) fail(`settings.csv row ${r + 1}: missing blueprint_ref`);
    const scopes = [];
    for (const part of row.scope.split(',')) {
      const token = part.trim().split(/\s+/)[0] || '';
      if (!SCOPE_LETTERS.includes(token)) fail(`settings.csv row ${r + 1}: bad scope ${JSON.stringify(row.scope)}`);
      if (!scopes.includes(token)) scopes.push(token);
    }
    if (scopes.length === 0) fail(`settings.csv row ${r + 1}: empty scope`);
    items.push({
      id: row.id,
      groupLetter: row.group_letter,
      group: row.group,
      setting: row.setting,
      optionsText: row.options,
      options: row.options.split(',').map((o) => o.trim()).filter(Boolean),
      defaultValue: row.default,
      scopeText: row.scope,
      scopes,
      feature: row.feature,
      newV5: row.new_v5 === '1' || row.new_v5.toLowerCase() === 'true',
      newV6: row.new_v6 === '1' || row.new_v6.toLowerCase() === 'true',
      blueprintRef: row.blueprint_ref,
    });
  }
  if (items.length === 0) fail('settings.csv has a header but no rows');
  return items;
}

function dartString(value) {
  return `'${value.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\$/g, '\\$').replace(/\r?\n/g, '\\n')}'`;
}
const scopeExpr = (letter) => ({
  G: 'SgSettingScope.global', C: 'SgSettingScope.chat', P: 'SgSettingScope.contact', D: 'SgSettingScope.device',
}[letter]);

/** Renders the deterministic Dart catalogue with defaults, scopes, override resolution and search. */
export function renderCatalog(items) {
  const defs = items.map((s) => `  SgSettingDefinition(
    id: ${dartString(s.id)},
    groupLetter: ${dartString(s.groupLetter)},
    group: ${dartString(s.group)},
    setting: ${dartString(s.setting)},
    optionsText: ${dartString(s.optionsText)},
    options: <String>[${s.options.map(dartString).join(', ')}],
    defaultValue: ${dartString(s.defaultValue)},
    scopeText: ${dartString(s.scopeText)},
    scopes: <SgSettingScope>[${s.scopes.map(scopeExpr).join(', ')}],
    feature: ${dartString(s.feature)},
    newV5: ${s.newV5},
    newV6: ${s.newV6},
    blueprintRef: ${dartString(s.blueprintRef)},
  ),`).join('\n');
  return `// @summary Generated settings catalogue from settings.csv (${items.length} settings): defaults, scopes, override resolution, changed-settings review and search index.
// GENERATED FILE - DO NOT EDIT. Source: docs/spec-data/settings.csv. Run: node tools/gen-settings.mjs
// SG:ENG-29 — the settings engine is generated from settings.csv so no setting can be forgotten; every row has defaults, scope, override resolution and search indexing.
// ignore_for_file: type=lint

/// Where a setting can apply. Wire letters come from settings.csv: G, C, P, D.
enum SgSettingScope { global, chat, contact, device }

/// One setting from docs/spec-data/settings.csv.
class SgSettingDefinition {
  const SgSettingDefinition({
    required this.id,
    required this.groupLetter,
    required this.group,
    required this.setting,
    required this.optionsText,
    required this.options,
    required this.defaultValue,
    required this.scopeText,
    required this.scopes,
    required this.feature,
    required this.newV5,
    required this.newV6,
    required this.blueprintRef,
  });

  final String id;
  final String groupLetter;
  final String group;
  final String setting;
  final String optionsText;
  final List<String> options;
  final String defaultValue;
  final String scopeText;
  final List<SgSettingScope> scopes;
  final String feature;
  final bool newV5;
  final bool newV6;
  final String blueprintRef;

  /// Actions such as "Restart in Safe mode" have default \`n/a\` and store no value.
  bool get isAction => defaultValue == 'n/a';

  /// True when this setting accepts overrides for [scope].
  bool supports(SgSettingScope scope) => scopes.contains(scope);
}

/// All settings in CSV order. Generated; never edit by hand.
const List<SgSettingDefinition> sgSettingDefinitions = <SgSettingDefinition>[
${defs}
];

/// Lookup by setting id.
final Map<String, SgSettingDefinition> sgSettingsById = <String, SgSettingDefinition>{
  for (final definition in sgSettingDefinitions) definition.id: definition,
};

/// Where a resolved setting value comes from.
enum SgSettingValueSource { defaultValue, global, chat, contact, device }

/// One resolved value with its source.
class SgSettingResolution {
  const SgSettingResolution({
    required this.settingId,
    required this.value,
    required this.source,
  });

  final String settingId;
  final String value;
  final SgSettingValueSource source;

  /// True when an override supplies this value.
  bool get isOverridden => source != SgSettingValueSource.defaultValue;
}

/// Stored overrides by scope. Per-contact beats per-chat, which beats
/// per-device, which beats global; otherwise the CSV default applies.
class SgSettingOverrides {
  SgSettingOverrides({
    Map<String, String>? global,
    Map<String, Map<String, String>>? chats,
    Map<String, Map<String, String>>? contacts,
    Map<String, Map<String, String>>? devices,
  }) : _global = <String, String>{...?global},
       _chats = <String, Map<String, String>>{
         for (final e in (chats ?? const {}).entries) e.key: <String, String>{...e.value},
       },
       _contacts = <String, Map<String, String>>{
         for (final e in (contacts ?? const {}).entries) e.key: <String, String>{...e.value},
       },
       _devices = <String, Map<String, String>>{
         for (final e in (devices ?? const {}).entries) e.key: <String, String>{...e.value},
       };

  final Map<String, String> _global;
  final Map<String, Map<String, String>> _chats;
  final Map<String, Map<String, String>> _contacts;
  final Map<String, Map<String, String>> _devices;

  SgSettingDefinition _require(String id) {
    final definition = sgSettingsById[id];
    if (definition == null) throw ArgumentError.value(id, 'id', 'Unknown setting');
    return definition;
  }

  void _validate(SgSettingDefinition definition, SgSettingScope scope, String value) {
    if (definition.isAction) {
      throw ArgumentError.value(definition.id, 'id', 'Actions store no value');
    }
    if (!definition.supports(scope)) {
      throw ArgumentError.value(scope, 'scope', 'Setting \${definition.id} does not support this scope');
    }
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'Override value must not be empty');
    }
  }

  void setGlobal(String id, String value) {
    final definition = _require(id);
    _validate(definition, SgSettingScope.global, value);
    _global[id] = value;
  }

  void setChat(String chatId, String id, String value) {
    final definition = _require(id);
    _validate(definition, SgSettingScope.chat, value);
    (_chats[chatId] ??= <String, String>{})[id] = value;
  }

  void setContact(String contactId, String id, String value) {
    final definition = _require(id);
    _validate(definition, SgSettingScope.contact, value);
    (_contacts[contactId] ??= <String, String>{})[id] = value;
  }

  void setDevice(String deviceId, String id, String value) {
    final definition = _require(id);
    _validate(definition, SgSettingScope.device, value);
    (_devices[deviceId] ??= <String, String>{})[id] = value;
  }

  /// Resolves a setting for an optional chat, contact and device target.
  SgSettingResolution resolve(
    String id, {
    String? chatId,
    String? contactId,
    String? deviceId,
  }) {
    final definition = _require(id);
    if (definition.isAction) {
      return SgSettingResolution(
        settingId: id,
        value: definition.defaultValue,
        source: SgSettingValueSource.defaultValue,
      );
    }
    if (contactId != null && definition.supports(SgSettingScope.contact)) {
      final value = _contacts[contactId]?[id];
      if (value != null) return SgSettingResolution(settingId: id, value: value, source: SgSettingValueSource.contact);
    }
    if (chatId != null && definition.supports(SgSettingScope.chat)) {
      final value = _chats[chatId]?[id];
      if (value != null) return SgSettingResolution(settingId: id, value: value, source: SgSettingValueSource.chat);
    }
    if (deviceId != null && definition.supports(SgSettingScope.device)) {
      final value = _devices[deviceId]?[id];
      if (value != null) return SgSettingResolution(settingId: id, value: value, source: SgSettingValueSource.device);
    }
    if (definition.supports(SgSettingScope.global)) {
      final value = _global[id];
      if (value != null) return SgSettingResolution(settingId: id, value: value, source: SgSettingValueSource.global);
    }
    return SgSettingResolution(
      settingId: id,
      value: definition.defaultValue,
      source: SgSettingValueSource.defaultValue,
    );
  }

  /// Removes overrides; with no scope, removes every scope for [id].
  void reset(String id, {SgSettingScope? scope, String? targetId}) {
    _require(id);
    if (scope == null) {
      _global.remove(id);
      for (final map in <Map<String, Map<String, String>>>[_chats, _contacts, _devices]) {
        for (final values in map.values) {
          values.remove(id);
        }
      }
      return;
    }
    if (scope == SgSettingScope.global) {
      _global.remove(id);
      return;
    }
    if (targetId == null || targetId.isEmpty) {
      throw ArgumentError('A target id is required for \$scope overrides');
    }
    final map = switch (scope) {
      SgSettingScope.chat => _chats,
      SgSettingScope.contact => _contacts,
      SgSettingScope.device => _devices,
      SgSettingScope.global => null,
    };
    map?[targetId]?.remove(id);
  }

  /// Ids with at least one override that differs from the CSV default.
  Set<String> changedIds() {
    final changed = <String>{};
    void collect(Map<String, String> values, SgSettingScope scope) {
      for (final entry in values.entries) {
        final definition = sgSettingsById[entry.key];
        if (definition != null && definition.supports(scope) && entry.value != definition.defaultValue) {
          changed.add(entry.key);
        }
      }
    }
    collect(_global, SgSettingScope.global);
    for (final values in _chats.values) collect(values, SgSettingScope.chat);
    for (final values in _contacts.values) collect(values, SgSettingScope.contact);
    for (final values in _devices.values) collect(values, SgSettingScope.device);
    return changed;
  }
}

/// Searchable view of the generated settings catalogue.
abstract final class SgSettingsCatalog {
  /// Number of settings in the catalogue.
  static int get length => sgSettingDefinitions.length;

  static SgSettingDefinition? findById(String id) => sgSettingsById[id];

  static List<SgSettingDefinition> byGroup(String groupLetter) =>
      sgSettingDefinitions.where((d) => d.groupLetter == groupLetter).toList(growable: false);

  /// Token search over id, setting name, group, options and feature. Every
  /// token must match; results are ordered by match strength then id.
  static List<SgSettingDefinition> search(String query, {int limit = 30}) {
    final tokens = query.toLowerCase().split(RegExp(r'\\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const <SgSettingDefinition>[];
    final scored = <(SgSettingDefinition, int)>[];
    for (final definition in sgSettingDefinitions) {
      final id = definition.id.toLowerCase();
      final title = definition.setting.toLowerCase();
      final group = definition.group.toLowerCase();
      final options = definition.optionsText.toLowerCase();
      final feature = definition.feature.toLowerCase();
      var total = 0;
      var matchesAll = true;
      for (final token in tokens) {
        var score = 0;
        if (id == token) score = 100;
        else if (id.startsWith(token)) score = 30;
        else if (title == token) score = 25;
        else if (title.startsWith(token)) score = 18;
        else if (title.contains(token)) score = 12;
        else if (options.contains(token)) score = 6;
        else if (group.contains(token)) score = 5;
        else if (feature.contains(token)) score = 3;
        if (score == 0) {
          matchesAll = false;
          break;
        }
        total += score;
      }
      if (matchesAll) scored.add((definition, total));
    }
    scored.sort((a, b) {
      final byScore = b.\$2.compareTo(a.\$2);
      return byScore != 0 ? byScore : a.\$1.id.compareTo(b.\$1.id);
    });
    return scored.take(limit).map((entry) => entry.\$1).toList(growable: false);
  }
}
`;
}

export function generate(csvText = fs.readFileSync(CSV_PATH, 'utf8')) {
  return renderCatalog(parseSettingsCsv(csvText));
}

function main() {
  const check = process.argv.includes('--check');
  const generated = generate();
  if (check) {
    const current = fs.existsSync(OUTPUT) ? fs.readFileSync(OUTPUT, 'utf8') : '';
    if (current !== generated) {
      console.error('gen-settings: stale generated settings catalogue. Run: node tools/gen-settings.mjs');
      process.exit(1);
    }
    console.log('gen-settings: OK');
  } else {
    fs.mkdirSync(path.dirname(OUTPUT), { recursive: true });
    fs.writeFileSync(OUTPUT, generated);
    console.log(`gen-settings: wrote ${path.relative(ROOT, OUTPUT)} (${parseSettingsCsv(fs.readFileSync(CSV_PATH, 'utf8')).length} settings)`);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    main();
  } catch (err) {
    console.error(`gen-settings: ${err.message}`);
    process.exit(1);
  }
}
