// @summary Advanced search depth for P07B-S03: filters, natural phrase parsing, saved searches, approximate last-Eid dates and the on-device Urdu/Roman/English transliteration index.
// SG:MSG-22 — advanced search filters (person, chat, date range, type, has link, has file), natural phrases, saved searches pinned to Today and date jump helpers.
// SG:MSG-36 — cross-script search: deterministic Urdu romanization plus a transliteration index built on the phone so Urdu, Roman Urdu and English spellings find each other.
import 'dart:convert';

import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_message_tools.dart';

/// Message type filter for advanced search. SG:MSG-22
enum SgSearchType { any, text, voice, photo, file }

extension SgSearchTypeWire on SgSearchType {
  String get wireValue => name;
  static SgSearchType fromWire(String? value) {
    for (final item in SgSearchType.values) {
      if (item.name == value) return item;
    }
    return SgSearchType.any;
  }
}

/// Filters used by the advanced search overlay (SCR-046). SG:MSG-22
class SgSearchFilters {
  const SgSearchFilters({
    this.person,
    this.chatId,
    this.fromMs,
    this.toMs,
    this.type = SgSearchType.any,
    this.hasLink = false,
    this.hasFile = false,
  });

  final String? person;
  final String? chatId;
  final int? fromMs;
  final int? toMs;
  final SgSearchType type;
  final bool hasLink;
  final bool hasFile;

  bool get isEmpty =>
      (person == null || person!.trim().isEmpty) &&
      (chatId == null || chatId!.trim().isEmpty) &&
      fromMs == null &&
      toMs == null &&
      type == SgSearchType.any &&
      !hasLink &&
      !hasFile;

  SgSearchFilters copyWith({
    String? person,
    bool clearPerson = false,
    String? chatId,
    bool clearChatId = false,
    int? fromMs,
    bool clearFromMs = false,
    int? toMs,
    bool clearToMs = false,
    SgSearchType? type,
    bool? hasLink,
    bool? hasFile,
  }) => SgSearchFilters(
    person: clearPerson ? null : (person ?? this.person),
    chatId: clearChatId ? null : (chatId ?? this.chatId),
    fromMs: clearFromMs ? null : (fromMs ?? this.fromMs),
    toMs: clearToMs ? null : (toMs ?? this.toMs),
    type: type ?? this.type,
    hasLink: hasLink ?? this.hasLink,
    hasFile: hasFile ?? this.hasFile,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'person': person,
    'chat_id': chatId,
    'from_ms': fromMs,
    'to_ms': toMs,
    'type': type.wireValue,
    'has_link': hasLink,
    'has_file': hasFile,
  };

  static SgSearchFilters fromJson(Object? raw) {
    if (raw is! Map) return const SgSearchFilters();
    final from = raw['from_ms'];
    final to = raw['to_ms'];
    return SgSearchFilters(
      person: raw['person'] as String?,
      chatId: raw['chat_id'] as String?,
      fromMs: from is int ? from : null,
      toMs: to is int ? to : null,
      type: SgSearchTypeWire.fromWire(raw['type'] as String?),
      hasLink: raw['has_link'] == true,
      hasFile: raw['has_file'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SgSearchFilters &&
      other.person == person &&
      other.chatId == chatId &&
      other.fromMs == fromMs &&
      other.toMs == toMs &&
      other.type == type &&
      other.hasLink == hasLink &&
      other.hasFile == hasFile;

  @override
  int get hashCode =>
      Object.hash(person, chatId, fromMs, toMs, type, hasLink, hasFile);
}

/// One saved advanced search. `pinnedToToday` shows it in the Today section.
/// SG:MSG-22
class SgSavedSearch {
  const SgSavedSearch({
    required this.id,
    required this.name,
    required this.query,
    required this.filters,
    this.pinnedToToday = false,
    required this.createdAtMs,
  });

  final String id;
  final String name;
  final String query;
  final SgSearchFilters filters;
  final bool pinnedToToday;
  final int createdAtMs;

  SgSavedSearch copyWith({bool? pinnedToToday}) => SgSavedSearch(
    id: id,
    name: name,
    query: query,
    filters: filters,
    pinnedToToday: pinnedToToday ?? this.pinnedToToday,
    createdAtMs: createdAtMs,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'query': query,
    'filters': filters.toJson(),
    'pinned_to_today': pinnedToToday,
    'created_at_ms': createdAtMs,
  };

  static SgSavedSearch fromJson(Map<String, Object?> raw) => SgSavedSearch(
    id: raw['id'] as String? ?? '',
    name: raw['name'] as String? ?? '',
    query: raw['query'] as String? ?? '',
    filters: SgSearchFilters.fromJson(raw['filters']),
    pinnedToToday: raw['pinned_to_today'] == true,
    createdAtMs: (raw['created_at_ms'] as int?) ?? 0,
  );

  String encodeFilters() => jsonEncode(filters.toJson());
}

/// Chat option shown in the picker of the advanced search overlay. SG:MSG-22
class SgChatOption {
  const SgChatOption({required this.id, required this.title});

  final String id;
  final String title;
}

/// Result of parsing a natural search phrase. SG:MSG-22
class SgNaturalSearchResult {
  const SgNaturalSearchResult({
    required this.query,
    required this.filters,
    required this.understood,
  });

  final String query;
  final SgSearchFilters filters;

  /// Human-readable keys of what the parser understood, for the UI preview.
  final List<String> understood;
}

/// Calendar date range for a local day. SG:MSG-22
(int, int) sgLocalDayRange(DateTime day) {
  final local = day.toLocal();
  final start = DateTime(local.year, local.month, local.day);
  final end = start.add(const Duration(days: 1)).subtract(
    const Duration(milliseconds: 1),
  );
  return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
}

int _hijriToJdn(int year, int month, int day) {
  final monthDays = (29.5 * (month - 1)).ceil();
  return day +
      monthDays +
      (year - 1) * 354 +
      ((3 + 11 * year) ~/ 30) +
      1948439 -
      1;
}

DateTime _jdnToDate(int jdn) {
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + m ~/ 10;
  return DateTime(year, month, day);
}

DateTime _hijriDate(int year, int month, int day) =>
    _jdnToDate(_hijriToJdn(year, month, day));

/// Approximate last Eid day before [now] using the tabular Islamic calendar.
/// Moon sighting can move the real date by one or two days; recorded in
/// DECISIONS D-102. SG:MSG-22
(int, int) sgLastEidRange(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  // Hijri year from the Gregorian year (approximate, then search around it).
  final approxHijri = ((now.year - 622) * 33 / 32).floor();
  final candidates = <DateTime>[];
  for (var y = approxHijri - 1; y <= approxHijri + 2; y++) {
    candidates.add(_hijriDate(y, 10, 1)); // Eid al-Fitr, 1 Shawwal
    candidates.add(_hijriDate(y, 12, 10)); // Eid al-Adha, 10 Dhu al-Hijjah
  }
  candidates.sort();
  DateTime? latest;
  for (final candidate in candidates) {
    if (!candidate.isAfter(today)) latest = candidate;
  }
  latest ??= candidates.first;
  return sgLocalDayRange(latest);
}

const Set<String> _photoWords = <String>{
  'photo',
  'photos',
  'picture',
  'pictures',
  'pic',
  'pics',
  'image',
  'images',
  'tasveer',
  'tasveerein',
  'تصویر',
  'تصاویر',
};

const Set<String> _voiceWords = <String>{
  'voice',
  'audio',
  'awaaz',
  'awaz',
  'آواز',
  'وائس',
};

const Set<String> _fileWords = <String>{
  'file',
  'files',
  'document',
  'documents',
  'doc',
  'docs',
  'pdf',
  'فائل',
  'فائلیں',
  'دستاویز',
};

const Set<String> _linkWords = <String>{'link', 'links', 'لنک'};

String _cleanWord(String word) => word
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}@_-]+', unicode: true), '');

bool _isKeyword(String word) =>
    _photoWords.contains(word) ||
    _voiceWords.contains(word) ||
    _fileWords.contains(word) ||
    _linkWords.contains(word) ||
    word == 'from' ||
    word == 'by' ||
    word == 'with' ||
    word == 'today' ||
    word == 'aaj' ||
    word == 'آج' ||
    word == 'yesterday' ||
    word == 'kal' ||
    word == 'کل' ||
    word == 'last' ||
    word == 'pichla' ||
    word == 'پچھلا';

/// Parses a natural language phrase into filters and a leftover text query.
/// Unknown words stay in the query. SG:MSG-22
SgNaturalSearchResult sgParseNaturalSearch(
  String text, {
  required int nowMs,
}) {
  final rawWords = text
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
  final lower = rawWords.map(_cleanWord).toList(growable: false);
  final consumed = List<bool>.filled(rawWords.length, false);
  final understood = <String>[];
  var type = SgSearchType.any;
  var hasLink = false;
  String? person;
  int? fromMs;
  int? toMs;
  final now = DateTime.fromMillisecondsSinceEpoch(nowMs);

  void consume(int index) {
    if (index >= 0 && index < consumed.length) consumed[index] = true;
  }

  for (var i = 0; i < lower.length; i++) {
    if (consumed[i]) continue;
    final word = lower[i];
    final next = i + 1 < lower.length && !consumed[i + 1]
        ? lower[i + 1]
        : '';
    if (word == 'voice' && next == 'note') {
      type = SgSearchType.voice;
      consume(i);
      consume(i + 1);
      understood.add('voice');
      continue;
    }
    if (word == 'voice' && next == 'notes') {
      type = SgSearchType.voice;
      consume(i);
      consume(i + 1);
      understood.add('voice');
      continue;
    }
    if (_photoWords.contains(word)) {
      type = SgSearchType.photo;
      consume(i);
      understood.add('photo');
      continue;
    }
    if (_voiceWords.contains(word)) {
      type = SgSearchType.voice;
      consume(i);
      understood.add('voice');
      continue;
    }
    if (_fileWords.contains(word)) {
      type = SgSearchType.file;
      consume(i);
      understood.add('file');
      continue;
    }
    if (_linkWords.contains(word)) {
      hasLink = true;
      consume(i);
      understood.add('link');
      continue;
    }
    if (word == 'last' && next == 'eid') {
      final range = sgLastEidRange(now);
      fromMs = range.$1;
      toMs = range.$2;
      consume(i);
      consume(i + 1);
      understood.add('lastEid');
      continue;
    }
    if (word == 'last' && next == 'week') {
      final today = DateTime(now.year, now.month, now.day);
      final start = today.subtract(const Duration(days: 6));
      fromMs = start.millisecondsSinceEpoch;
      toMs = sgLocalDayRange(today).$2;
      consume(i);
      consume(i + 1);
      understood.add('lastWeek');
      continue;
    }
    if (word == 'last' && next == 'month') {
      final firstThisMonth = DateTime(now.year, now.month, 1);
      final start = DateTime(now.year, now.month - 1, 1);
      final end = firstThisMonth.subtract(const Duration(milliseconds: 1));
      fromMs = start.millisecondsSinceEpoch;
      toMs = end.millisecondsSinceEpoch;
      consume(i);
      consume(i + 1);
      understood.add('lastMonth');
      continue;
    }
    if (word == 'today' || word == 'aaj' || word == 'آج') {
      final range = sgLocalDayRange(now);
      fromMs = range.$1;
      toMs = range.$2;
      consume(i);
      understood.add('today');
      continue;
    }
    if (word == 'yesterday' || word == 'kal' || word == 'کل') {
      final range = sgLocalDayRange(
        DateTime(now.year, now.month, now.day - 1),
      );
      fromMs = range.$1;
      toMs = range.$2;
      consume(i);
      understood.add('yesterday');
      continue;
    }
    if ((word == 'from' || word == 'by' || word == 'with') && person == null) {
      final start = i + 1;
      final names = <String>[];
      var j = start;
      while (j < lower.length && !consumed[j]) {
        if (_isKeyword(lower[j])) break;
        names.add(rawWords[j]);
        consume(j);
        j++;
        if (names.length >= 3) break;
      }
      if (names.isNotEmpty) {
        consume(i);
        person = names.join(' ').replaceFirst(RegExp(r'^@'), '');
        understood.add('person');
      }
    }
  }

  final leftover = <String>[];
  for (var i = 0; i < rawWords.length; i++) {
    if (!consumed[i]) leftover.add(rawWords[i]);
  }
  return SgNaturalSearchResult(
    query: leftover.join(' ').trim(),
    filters: SgSearchFilters(
      person: person,
      fromMs: fromMs,
      toMs: toMs,
      type: type,
      hasLink: hasLink,
    ),
    understood: List<String>.unmodifiable(understood),
  );
}

/// Deterministic Urdu to Roman transliteration. Returns the primary spelling
/// plus common vowel-length variants. SG:MSG-36
Set<String> sgTransliterateUrduWord(String word) {
  final runes = word.runes.where((rune) {
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        rune == 0x0640) {
      return false;
    }
    return true;
  }).toList(growable: false);
  const aspirated = <String, String>{
    'ک': 'kh',
    'گ': 'gh',
    'چ': 'chh',
    'ب': 'bh',
    'پ': 'ph',
    'ت': 'th',
    'ٹ': 'th',
    'ج': 'jh',
    'د': 'dh',
    'ڈ': 'dh',
    'ڑ': 'rh',
    'ل': 'lh',
    'م': 'mh',
    'ن': 'nh',
    'و': 'wh',
    'ی': 'yh',
    'ہ': 'h',
  };
  const single = <String, String>{
    'ا': 'a',
    'آ': 'a',
    'ب': 'b',
    'پ': 'p',
    'ت': 't',
    'ٹ': 't',
    'ث': 's',
    'ج': 'j',
    'چ': 'ch',
    'ح': 'h',
    'خ': 'kh',
    'د': 'd',
    'ڈ': 'd',
    'ذ': 'z',
    'ر': 'r',
    'ڑ': 'r',
    'ز': 'z',
    'ژ': 'zh',
    'س': 's',
    'ش': 'sh',
    'ص': 's',
    'ض': 'z',
    'ط': 't',
    'ظ': 'z',
    'ع': 'a',
    'غ': 'gh',
    'ف': 'f',
    'ق': 'q',
    'ک': 'k',
    'گ': 'g',
    'ل': 'l',
    'م': 'm',
    'ن': 'n',
    'ں': 'n',
    'و': 'o',
    'ہ': 'h',
    'ی': 'i',
    'ے': 'e',
    'ء': '',
    'ئ': 'y',
    'ؤ': 'o',
    'ة': 'h',
    'ھ': 'h',
  };
  final buffer = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    final char = String.fromCharCode(runes[i]);
    if (i + 1 < runes.length && runes[i + 1] == 0x06BE) {
      final combo = aspirated[char];
      buffer.write(combo ?? '${single[char] ?? char}h');
      i++;
      continue;
    }
    buffer.write(single[char] ?? char);
  }
  final primary = buffer.toString().toLowerCase();
  if (primary.isEmpty) return const <String>{};
  final variants = <String>{primary};
  final firstA = primary.indexOf('a');
  if (firstA >= 0) {
    variants.add(
      '${primary.substring(0, firstA)}aa${primary.substring(firstA + 1)}',
    );
  }
  if (primary.endsWith('a')) {
    variants.add('${primary.substring(0, primary.length - 1)}aa');
  }
  variants.add(primary.replaceAll('i', 'ee'));
  variants.add(primary.replaceAll('o', 'oo'));
  variants.add(primary.replaceAll('chh', 'ch'));
  return Set<String>.unmodifiable(variants);
}

/// Normalizes a Roman or English token for index lookups. SG:MSG-36
String sgNormalizeRoman(String input) {
  var value = input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
  value = value.replaceAll('ph', 'f').replaceAll('q', 'k');
  // Collapse repeated letters so khana, khaana and khanaa match.
  final buffer = StringBuffer();
  String? previous;
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    if (char != previous) buffer.write(char);
    previous = char;
  }
  return buffer.toString();
}

class SgTransliterationGroup {
  const SgTransliterationGroup({
    required this.key,
    required this.urdu,
    required this.english,
    this.roman = const <String>[],
  });

  final String key;
  final String urdu;
  final List<String> english;
  final List<String> roman;
}

/// Built-in seed meanings. Deterministic transliteration expands the Urdu
/// entries on the phone; English glosses let a word in one language find the
/// same meaning in another. SG:MSG-36
const List<SgTransliterationGroup> sgTransliterationSeed =
    <SgTransliterationGroup>[
      SgTransliterationGroup(
        key: 'food',
        urdu: 'کھانا',
        english: <String>['food', 'meal'],
        roman: <String>['khana', 'khane', 'khaya', 'khaya'],
      ),
      SgTransliterationGroup(
        key: 'water',
        urdu: 'پانی',
        english: <String>['water'],
        roman: <String>['pani', 'paani'],
      ),
      SgTransliterationGroup(
        key: 'home',
        urdu: 'گھر',
        english: <String>['home', 'house'],
        roman: <String>['ghar'],
      ),
      SgTransliterationGroup(
        key: 'tea',
        urdu: 'چائے',
        english: <String>['tea', 'chai'],
        roman: <String>['chai', 'chaye'],
      ),
      SgTransliterationGroup(
        key: 'book',
        urdu: 'کتاب',
        english: <String>['book'],
        roman: <String>['kitab'],
      ),
      SgTransliterationGroup(
        key: 'friend',
        urdu: 'دوست',
        english: <String>['friend'],
        roman: <String>['dost'],
      ),
      SgTransliterationGroup(
        key: 'love',
        urdu: 'محبت',
        english: <String>['love'],
        roman: <String>['mohabbat', 'muhabbat', 'pyar'],
      ),
      SgTransliterationGroup(
        key: 'heart',
        urdu: 'دل',
        english: <String>['heart'],
        roman: <String>['dil'],
      ),
      SgTransliterationGroup(
        key: 'flower',
        urdu: 'پھول',
        english: <String>['flower'],
        roman: <String>['phool', 'ful'],
      ),
      SgTransliterationGroup(
        key: 'night',
        urdu: 'رات',
        english: <String>['night'],
        roman: <String>['raat', 'rat'],
      ),
      SgTransliterationGroup(
        key: 'morning',
        urdu: 'صبح',
        english: <String>['morning'],
        roman: <String>['subah', 'sobah'],
      ),
      SgTransliterationGroup(
        key: 'thanks',
        urdu: 'شکریہ',
        english: <String>['thanks', 'thank'],
        roman: <String>['shukriya', 'shukria'],
      ),
      SgTransliterationGroup(
        key: 'hello',
        urdu: 'سلام',
        english: <String>['hello', 'greeting'],
        roman: <String>['salam', 'salaam'],
      ),
      SgTransliterationGroup(
        key: 'yes',
        urdu: 'ہاں',
        english: <String>['yes'],
        roman: <String>['haan', 'han'],
      ),
      SgTransliterationGroup(
        key: 'no',
        urdu: 'نہیں',
        english: <String>['no'],
        roman: <String>['nahi', 'nahin'],
      ),
      SgTransliterationGroup(
        key: 'happy',
        urdu: 'خوش',
        english: <String>['happy', 'glad'],
        roman: <String>['khush'],
      ),
      SgTransliterationGroup(
        key: 'sad',
        urdu: 'غم',
        english: <String>['sad', 'sorrow'],
        roman: <String>['gham', 'ghum'],
      ),
      SgTransliterationGroup(
        key: 'money',
        urdu: 'پیسے',
        english: <String>['money'],
        roman: <String>['paise', 'paisay'],
      ),
      SgTransliterationGroup(
        key: 'car',
        urdu: 'گاڑی',
        english: <String>['car'],
        roman: <String>['gari', 'gaari'],
      ),
      SgTransliterationGroup(
        key: 'time',
        urdu: 'وقت',
        english: <String>['time'],
        roman: <String>['waqt', 'wakt'],
      ),
      SgTransliterationGroup(
        key: 'work',
        urdu: 'کام',
        english: <String>['work'],
        roman: <String>['kaam', 'kam'],
      ),
      SgTransliterationGroup(
        key: 'tomorrow',
        urdu: 'کل',
        english: <String>['tomorrow'],
        roman: <String>['kal'],
      ),
      SgTransliterationGroup(
        key: 'today',
        urdu: 'آج',
        english: <String>['today'],
        roman: <String>['aaj', 'aj'],
      ),
      SgTransliterationGroup(
        key: 'school',
        urdu: 'اسکول',
        english: <String>['school'],
        roman: <String>['school', 'iskool'],
      ),
      SgTransliterationGroup(
        key: 'mother',
        urdu: 'امی',
        english: <String>['mother', 'mum'],
        roman: <String>['ami', 'ammi'],
      ),
      SgTransliterationGroup(
        key: 'father',
        urdu: 'ابو',
        english: <String>['father', 'dad'],
        roman: <String>['abu', 'abbu'],
      ),
    ];

/// Builds the transliteration index in the encrypted database once. The rows
/// stay on the phone and never leave it. SG:MSG-36
Future<void> sgEnsureTransliterationIndex(SgDatabase db) async {
  final countRow = await db
      .customSelect('SELECT COUNT(*) AS c FROM transliteration_index')
      .getSingle();
  final count = countRow.data['c'];
  if (count is int && count > 0) return;
  final statements = <String>[];
  final args = <List<Object?>>[];
  void addRow(String term, String normalized, String source, String lang, String group) {
    if (term.trim().isEmpty) return;
    statements.add(
      'INSERT OR IGNORE INTO transliteration_index '
      '(term, normalized, source, lang, group_key) VALUES (?, ?, ?, ?, ?)',
    );
    args.add(<Object?>[term, normalized, source, lang, group]);
  }

  for (final group in sgTransliterationSeed) {
    final urdu = group.urdu;
    final normalizedUrdu = sgFoldSearchText(urdu);
    addRow(urdu, normalizedUrdu, urdu, 'ur', group.key);
    final roman = <String>{...group.roman, ...sgTransliterateUrduWord(urdu)};
    for (final word in roman) {
      addRow(word, sgNormalizeRoman(word), urdu, 'roman', group.key);
    }
    for (final word in group.english) {
      addRow(word, sgNormalizeRoman(word), urdu, 'en', group.key);
    }
  }
  if (statements.isEmpty) return;
  await db.batch((batch) {
    for (var i = 0; i < statements.length; i++) {
      batch.customStatement(statements[i], args[i]);
    }
  });
}

/// Returns cross-script alternates for the query tokens from the on-device
/// index. SG:MSG-36
Future<List<String>> sgTransliterationAlternates(
  SgDatabase db,
  String query,
) async {
  await sgEnsureTransliterationIndex(db);
  final folded = sgFoldSearchText(query).trim();
  if (folded.isEmpty) return const <String>[];
  final tokens = folded
      .split(RegExp(r'[^\p{L}\p{N}_]+', unicode: true))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
  final found = <String>[];
  final arabic = RegExp(r'[\u0600-\u06FF]');
  for (final token in tokens) {
    final isArabic = arabic.hasMatch(token);
    final key = isArabic ? token : sgNormalizeRoman(token);
    if (key.isEmpty) continue;
    final matches = await db
        .customSelect(
          'SELECT DISTINCT group_key FROM transliteration_index '
          'WHERE normalized = ? OR normalized LIKE ? LIMIT 24',
          variables: <Variable<Object>>[
            Variable<String>(key),
            Variable<String>('$key%'),
          ],
        )
        .get();
    for (final match in matches) {
      final group = match.data['group_key'] as String? ?? '';
      if (group.isEmpty) continue;
      final rows = await db
          .customSelect(
            'SELECT DISTINCT source, term FROM transliteration_index '
            'WHERE group_key = ? LIMIT 64',
            variables: <Variable<Object>>[Variable<String>(group)],
          )
          .get();
      for (final row in rows) {
        final source = row.data['source'] as String? ?? '';
        final term = row.data['term'] as String? ?? '';
        for (final candidate in <String>[source, term]) {
          if (candidate.isEmpty || candidate == token) continue;
          if (!found.contains(candidate)) found.add(candidate);
        }
        if (found.length >= 48) break;
      }
      if (found.length >= 48) break;
    }
  }
  return List<String>.unmodifiable(found);
}
