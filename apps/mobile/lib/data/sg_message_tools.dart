// @summary Message tool models for P07A-S04: rich text parsing and markup wrapping, quote context, contact cards, forward rule checks, search folding, query expansion, snippets and highlight ranges.
// SG:MSG-20 — rich text bold, italic, monospace, strikethrough, quote and spoiler with clean plain-text export. SG:STE-06 — Rich text setting metadata and persisted value.
// SG:MSG-14 — quote context keeps the original message link and survives forwarding.
// SG:MSG-19 — contact card payload with chosen fields and QR payload.
// SG:MSG-04 — forward rule checks, recipient limit and blocked chats.
// SG:MSG-10 — search folding across Arabic and Urdu letter variants and digits, cross-script romanised alternates, highlight ranges and snippets.
import 'dart:convert';

import '../platform/sg_platform_bridge.dart';

/// STE-06 chats rich text. SG:MSG-20
abstract final class SgRichTextSetting {
  static const String id = 'STE-06';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String scope = 'G';
  static const String featureId = 'MSG-20';
  static const String settingText = 'Rich text';
  static const String optionsText = 'On, Off';
  static const bool defaultValue = true;
}

Future<bool> sgReadRichTextEnabled(SgPlatformBridge? bridge) async {
  if (bridge == null) return SgRichTextSetting.defaultValue;
  try {
    final raw = await bridge.readSetting(SgSettingKeys.richText);
    if (raw == 'on') return true;
    if (raw == 'off') return false;
    return SgRichTextSetting.defaultValue;
  } on Object {
    return SgRichTextSetting.defaultValue;
  }
}

Future<void> sgWriteRichTextEnabled(
  SgPlatformBridge bridge,
  bool value,
) => bridge.writeSetting(SgSettingKeys.richText, value ? 'on' : 'off');

/// Inline styles produced by the rich text parser. SG:MSG-20
enum SgInlineStyle { bold, italic, monospace, strikethrough, spoiler }

/// One run of text with the same inline styles. SG:MSG-20
class SgRichSpan {
  const SgRichSpan({required this.text, required this.styles});

  final String text;
  final Set<SgInlineStyle> styles;
}

/// One paragraph or quote block of a rich message. SG:MSG-20
class SgRichBlock {
  const SgRichBlock({required this.quote, required this.spans});

  final bool quote;
  final List<SgRichSpan> spans;
}

void _addSpan(
  List<SgRichSpan> spans,
  String text,
  Set<SgInlineStyle> styles,
) {
  if (text.isEmpty) return;
  if (spans.isNotEmpty && setEquals(spans.last.styles, styles)) {
    final last = spans.removeLast();
    spans.add(SgRichSpan(text: last.text + text, styles: styles));
    return;
  }
  spans.add(SgRichSpan(text: text, styles: styles));
}

bool setEquals(Set<SgInlineStyle> a, Set<SgInlineStyle> b) =>
    a.length == b.length && a.every(b.contains);

const List<(String, SgInlineStyle)> _markers = <(String, SgInlineStyle)>[
  ('**', SgInlineStyle.bold),
  ('~~', SgInlineStyle.strikethrough),
  ('||', SgInlineStyle.spoiler),
  ('`', SgInlineStyle.monospace),
  ('*', SgInlineStyle.italic),
];

List<SgRichSpan> _parseInline(String input) {
  final spans = <SgRichSpan>[];
  var index = 0;
  final plain = StringBuffer();
  void flushPlain() {
    if (plain.isNotEmpty) {
      _addSpan(spans, plain.toString(), const <SgInlineStyle>{});
      plain.clear();
    }
  }

  while (index < input.length) {
    var matched = false;
    for (final marker in _markers) {
      final open = marker.$1;
      if (!input.startsWith(open, index)) continue;
      final closeAt = input.indexOf(open, index + open.length);
      if (closeAt < 0) continue;
      final inner = input.substring(index + open.length, closeAt);
      if (inner.isEmpty) continue;
      if (open == '*') {
        // Skip a closing double marker that belongs to bold.
        if (input.startsWith('**', index) ||
            closeAt + 1 < input.length && input[closeAt + 1] == '*') {
          continue;
        }
      }
      flushPlain();
      _addSpan(spans, inner, <SgInlineStyle>{marker.$2});
      index = closeAt + open.length;
      matched = true;
      break;
    }
    if (matched) continue;
    plain.write(input[index]);
    index++;
  }
  flushPlain();
  return spans;
}

/// Parses rich text into quote blocks and inline spans. With [enabled] false
/// the raw text is returned unchanged so markers stay literal. SG:MSG-20
List<SgRichBlock> sgParseRichText(String input, {bool enabled = true}) {
  if (!enabled) {
    return <SgRichBlock>[
      SgRichBlock(
        quote: false,
        spans: <SgRichSpan>[
          SgRichSpan(text: input, styles: const <SgInlineStyle>{}),
        ],
      ),
    ];
  }
  List<SgRichSpan> parseLine(String line) {
    final spans = _parseInline(line);
    return spans.isEmpty
        ? const <SgRichSpan>[SgRichSpan(text: '', styles: <SgInlineStyle>{})]
        : spans;
  }

  final blocks = <SgRichBlock>[];
  final lines = input.split('\n');
  var quoteLines = <String>[];
  void flushQuote() {
    if (quoteLines.isEmpty) return;
    final text = quoteLines.join('\n');
    blocks.add(SgRichBlock(quote: true, spans: parseLine(text)));
    quoteLines = <String>[];
  }

  for (final line in lines) {
    if (line.startsWith('> ')) {
      quoteLines.add(line.substring(2));
    } else if (line == '>') {
      quoteLines.add('');
    } else {
      flushQuote();
      blocks.add(SgRichBlock(quote: false, spans: parseLine(line)));
    }
  }
  flushQuote();
  return blocks;
}

/// Clean plain text without markup, for copy and search previews. SG:MSG-20
String sgPlainTextOf(String input, {bool enabled = true}) {
  final blocks = sgParseRichText(input, enabled: enabled);
  return blocks
      .map((block) => block.spans.map((span) => span.text).join())
      .join('\n');
}

/// Floating toolbar commands. SG:MSG-20
enum SgMarkupCommand { bold, italic, monospace, strikethrough, quote, spoiler }

String _markerFor(SgMarkupCommand command) => switch (command) {
  SgMarkupCommand.bold => '**',
  SgMarkupCommand.italic => '*',
  SgMarkupCommand.monospace => '`',
  SgMarkupCommand.strikethrough => '~~',
  SgMarkupCommand.quote => '> ',
  SgMarkupCommand.spoiler => '||',
};

class SgMarkupResult {
  const SgMarkupResult({
    required this.text,
    required this.selectionStart,
    required this.selectionEnd,
  });

  final String text;
  final int selectionStart;
  final int selectionEnd;
}

/// Wraps the selection with markers, or removes them when already wrapped.
/// Quote prefixes every selected line. SG:MSG-20
SgMarkupResult sgApplyMarkup(
  String text,
  int selectionStart,
  int selectionEnd,
  SgMarkupCommand command,
) {
  final length = text.length;
  var start = selectionStart.clamp(0, length);
  var end = selectionEnd.clamp(0, length);
  if (start > end) {
    final swap = start;
    start = end;
    end = swap;
  }
  if (command == SgMarkupCommand.quote) {
    final lineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
    var lineEnd = text.indexOf('\n', end);
    if (lineEnd < 0) lineEnd = length;
    final region = text.substring(lineStart, lineEnd);
    final lines = region.split('\n');
    final allQuoted = lines.every((line) => line.startsWith('> '));
    final updated = lines
        .map((line) => allQuoted ? line.substring(2) : '> $line')
        .join('\n');
    final next = text.replaceRange(lineStart, lineEnd, updated);
    final delta = updated.length - region.length;
    return SgMarkupResult(
      text: next,
      selectionStart: allQuoted ? lineStart : lineStart + 2,
      selectionEnd: (lineEnd + delta).clamp(0, next.length),
    );
  }
  final marker = _markerFor(command);
  final selected = text.substring(start, end);
  final before = text.substring(0, start);
  final after = text.substring(end);
  if (selected.isEmpty) {
    final next = '$before$marker$marker$after';
    final cursor = start + marker.length;
    return SgMarkupResult(
      text: next,
      selectionStart: cursor,
      selectionEnd: cursor,
    );
  }
  int trailingRun(String text, String char) {
    var count = 0;
    for (var i = text.length - 1; i >= 0 && text[i] == char; i--) {
      count++;
    }
    return count;
  }

  int leadingRun(String text, String char) {
    var count = 0;
    for (var i = 0; i < text.length && text[i] == char; i++) {
      count++;
    }
    return count;
  }

  // Asterisk markers share characters with bold: decide unwrap or wrap from
  // the full run of stars around the selection so italic inside bold works.
  int? unwrapCount;
  if (marker == '*') {
    final beforeRun = trailingRun(before, '*');
    final afterRun = leadingRun(after, '*');
    if (beforeRun == 1 && afterRun >= 1) {
      unwrapCount = 1;
    } else if (beforeRun == 3 && afterRun >= 3) {
      unwrapCount = 1;
    }
  } else if (marker == '**') {
    final beforeRun = trailingRun(before, '*');
    final afterRun = leadingRun(after, '*');
    if (beforeRun >= 2 && afterRun >= 2) unwrapCount = 2;
  } else if (before.endsWith(marker) && after.startsWith(marker)) {
    unwrapCount = marker.length;
  }
  if (unwrapCount != null) {
    final next =
        before.substring(0, before.length - unwrapCount) +
        selected +
        after.substring(unwrapCount);
    return SgMarkupResult(
      text: next,
      selectionStart: start - unwrapCount,
      selectionEnd: end - unwrapCount,
    );
  }
  final next = '$before$marker$selected$marker$after';
  return SgMarkupResult(
    text: next,
    selectionStart: start + marker.length,
    selectionEnd: end + marker.length,
  );
}

/// Quote context attached to a message: the quoted text and the original
/// message link. SG:MSG-14
class SgQuoteContext {
  const SgQuoteContext({
    required this.chatId,
    required this.messageId,
    required this.text,
  });

  final String chatId;
  final String messageId;
  final String text;

  Map<String, Object?> toJson() => <String, Object?>{
    'chat_id': chatId,
    'message_id': messageId,
    'text': text,
  };

  static SgQuoteContext? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final chatId = raw['chat_id'];
    final messageId = raw['message_id'];
    final text = raw['text'];
    if (chatId is! String || messageId is! String || text is! String) {
      return null;
    }
    final clean = text.trim();
    if (chatId.isEmpty || messageId.isEmpty || clean.isEmpty) return null;
    return SgQuoteContext(chatId: chatId, messageId: messageId, text: clean);
  }
}

/// Contact card sent in a chat with only the chosen fields. SG:MSG-19
class SgContactCard {
  const SgContactCard({
    required this.username,
    this.displayName,
    this.bio,
    this.showDisplayName = true,
    this.showUsername = true,
    this.showBio = false,
  });

  final String username;
  final String? displayName;
  final String? bio;
  final bool showDisplayName;
  final bool showUsername;
  final bool showBio;

  /// Only the chosen fields are serialized and sealed in the message. SG:MSG-19
  Map<String, Object?> toJson() => <String, Object?>{
    'username': username,
    if (showDisplayName && displayName != null && displayName!.isNotEmpty)
      'display_name': displayName,
    if (showUsername) 'show_username': true,
    if (showBio && bio != null && bio!.isNotEmpty) 'bio': bio,
  };

  String encode() => jsonEncode(toJson());

  /// Usernames shown on a card must be safe path segments. SG:MSG-19
  static final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_.-]{1,64}$');

  bool get isValid => _usernamePattern.hasMatch(username);

  static SgContactCard? decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final username = decoded['username'];
      if (username is! String || !_usernamePattern.hasMatch(username.trim())) {
        return null;
      }
      return SgContactCard(
        username: username.trim(),
        displayName: decoded['display_name'] as String?,
        bio: decoded['bio'] as String?,
        showDisplayName: decoded['display_name'] is String,
        showUsername: decoded['show_username'] == true,
        showBio: decoded['bio'] is String,
      );
    } on Object {
      return null;
    }
  }

  /// QR payload that opens the public profile. SG:MSG-19
  String get qrPayload =>
      'https://sargoshi.app/u/${Uri.encodeComponent(username)}';
}

/// Result of the forward rule checks done before sending. SG:MSG-04
class SgForwardDecision {
  const SgForwardDecision({
    required this.allowed,
    this.blockedTargets = const <String>[],
    this.reason,
  });

  final bool allowed;
  final List<String> blockedTargets;
  final SgForwardBlockReason? reason;
}

enum SgForwardBlockReason { noTargets, tooManyRecipients, blockedTarget }

/// Checks forward limits and blocked chats before a forward sends. Message
/// Rules (RSL-01 and RSL-02) replace the stored limit in P07B. SG:MSG-04
SgForwardDecision sgCheckForwardRules({
  required List<String> targetChatIds,
  required Set<String> blockedChatIds,
  required int maxRecipients,
}) {
  if (targetChatIds.isEmpty) {
    return const SgForwardDecision(
      allowed: false,
      reason: SgForwardBlockReason.noTargets,
    );
  }
  final unique = targetChatIds.toSet();
  final blocked = unique
      .where(blockedChatIds.contains)
      .toList(growable: false);
  if (blocked.isNotEmpty) {
    return SgForwardDecision(
      allowed: false,
      blockedTargets: blocked,
      reason: SgForwardBlockReason.blockedTarget,
    );
  }
  if (unique.length > maxRecipients) {
    return const SgForwardDecision(
      allowed: false,
      reason: SgForwardBlockReason.tooManyRecipients,
    );
  }
  return const SgForwardDecision(allowed: true);
}

/// Normalizes Arabic and Urdu letter variants, diacritics, digits and case for
/// search and highlight matching. SG:MSG-10
String sgFoldSearchText(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    var char = String.fromCharCode(rune);
    // Arabic and Urdu diacritics and tatweel.
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        rune == 0x0640) {
      continue;
    }
    // Arabic-Indic and Extended Arabic-Indic digits.
    if (rune >= 0x0660 && rune <= 0x0669) {
      char = String.fromCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      char = String.fromCharCode(0x30 + (rune - 0x06F0));
    }
    switch (char) {
      case 'ي':
      case 'ى':
      case 'ئ':
        char = 'ی';
      case 'ك':
        char = 'ک';
      case 'ة':
      case 'ۀ':
        char = 'ہ';
      case 'أ':
      case 'إ':
      case 'آ':
        char = 'ا';
      case 'ؤ':
        char = 'و';
    }
    out.write(char);
  }
  return out.toString().toLowerCase();
}

const String _arabicArticle = 'ال';

const Map<String, List<String>> _crossScriptAlternates = <String, List<String>>{
  'سلام': <String>['salam'],
  'شکریہ': <String>['shukriya'],
  'کیسے': <String>['kaise'],
  'ہاں': <String>['haan'],
  'نہیں': <String>['nahi'],
  'محبت': <String>['mohabbat'],
  'دل': <String>['dil'],
  'پانی': <String>['pani'],
  'چائے': <String>['chai'],
  'رات': <String>['raat'],
  'پھول': <String>['phool'],
  'کتاب': <String>['kitab'],
  'گھر': <String>['ghar'],
  'دوست': <String>['dost'],
  'خوش': <String>['khush'],
  'اچھا': <String>['acha'],
  'اللہ': <String>['allah'],
  'صبح': <String>['subah'],
  'خدا': <String>['khuda'],
  'میرا': <String>['mera'],
};

/// Returns query tokens plus cross-script alternates. With [prefixLast] the
/// last token gets a prefix wildcard for as-you-type search. SG:MSG-10
List<String> sgSearchQueryTerms(
  String query, {
  bool prefixLast = true,
  List<String> extraTerms = const <String>[],
}) {
  final folded = sgFoldSearchText(query).trim();
  if (folded.isEmpty) return const <String>[];
  final rawTokens = folded
      .split(RegExp(r'[^\p{L}\p{N}_]+', unicode: true))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
  final terms = <String>[];
  bool isArabic(String token) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(token);
  void add(String token, {required bool prefix}) {
    final clean = token.replaceAll('"', '');
    if (clean.isEmpty) return;
    final quoted = '"$clean"';
    final term = prefix ? '$quoted*' : quoted;
    if (!terms.contains(term)) terms.add(term);
  }

  for (var i = 0; i < rawTokens.length; i++) {
    final token = rawTokens[i];
    final isLast = i == rawTokens.length - 1;
    add(token, prefix: prefixLast && isLast);
    // Cross-script dictionary works with or without the Arabic definite article.
    final base = token.startsWith(_arabicArticle) && token.length > 3
        ? token.substring(2)
        : token;
    final alternates = <String>{...?_crossScriptAlternates[base]};
    for (final entry in _crossScriptAlternates.entries) {
      if (entry.value.contains(base)) alternates.add(entry.key);
    }
    for (final alternate in alternates) {
      add(alternate, prefix: true);
      if (isArabic(alternate)) add('$_arabicArticle$alternate', prefix: true);
    }
    if (isArabic(token)) {
      if (token.startsWith(_arabicArticle) && token.length > 3) {
        add(token.substring(2), prefix: true);
      } else {
        add('$_arabicArticle$token', prefix: true);
      }
    }
  }
  // Cross-script terms from the on-device transliteration index. SG:MSG-36
  for (final extra in extraTerms) {
    final folded = sgFoldSearchText(extra).trim();
    if (folded.isEmpty) continue;
    add(folded, prefix: true);
  }
  return terms;
}

/// Builds the FTS5 MATCH expression from query terms. SG:MSG-10
String? sgSearchMatchExpression(
  String query, {
  List<String> extraTerms = const <String>[],
}) {
  final terms = sgSearchQueryTerms(query, extraTerms: extraTerms);
  if (terms.isEmpty) return null;
  return terms.join(' OR ');
}

/// Merged highlight ranges for [body] and [query], in code unit offsets.
List<(int, int)> sgHighlightRanges(
  String body,
  String query, {
  List<String> extraTerms = const <String>[],
}) {
  final tokens = sgFoldSearchText(query)
      .split(RegExp(r'[^\p{L}\p{N}_]+', unicode: true))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
  if (tokens.isEmpty || body.isEmpty) return const <(int, int)>[];
  final expanded = <String>{};
  for (final token in tokens) {
    expanded.add(token);
    for (final alternate in _crossScriptAlternates[token] ?? const <String>[]) {
      expanded.add(alternate);
    }
    for (final entry in _crossScriptAlternates.entries) {
      if (entry.value.contains(token)) expanded.add(entry.key);
    }
  }
  for (final extra in extraTerms) {
    final folded = sgFoldSearchText(extra).trim();
    if (folded.isNotEmpty) expanded.add(folded);
  }
  // Fold per code unit while keeping the original offsets. Folding removes
  // diacritics, so build folded text with an offset map.
  final folded = StringBuffer();
  final offsets = <int>[];
  for (var i = 0; i < body.length; i++) {
    final foldedUnit = sgFoldSearchText(body[i]);
    if (foldedUnit.isEmpty) continue;
    folded.write(foldedUnit);
    for (var j = 0; j < foldedUnit.length; j++) {
      offsets.add(i);
    }
  }
  final foldedBody = folded.toString();
  if (foldedBody.isEmpty) return const <(int, int)>[];
  // For supplementary characters offsets map to the first code unit.
  final ranges = <(int, int)>[];
  for (final needle in expanded) {
    if (needle.isEmpty) continue;
    var start = 0;
    while (true) {
      final index = foldedBody.indexOf(needle, start);
      if (index < 0) break;
      final begin = offsets[index];
      final endIndex = index + needle.length - 1;
      final end = (offsets[endIndex] + 1).clamp(begin, body.length);
      ranges.add((begin, end));
      start = index + needle.length;
    }
  }
  if (ranges.isEmpty) return const <(int, int)>[];
  ranges.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final range in ranges) {
    if (merged.isNotEmpty && range.$1 <= merged.last.$2) {
      final last = merged.removeLast();
      merged.add((last.$1, range.$2 > last.$2 ? range.$2 : last.$2));
    } else {
      merged.add(range);
    }
  }
  return List<(int, int)>.unmodifiable(merged);
}

/// Short excerpt around the first highlight for a search result. SG:MSG-10
String sgSearchSnippet(
  String body,
  List<(int, int)> ranges, {
  int maxChars = 120,
}) {
  if (body.length <= maxChars) return body;
  if (ranges.isEmpty) return '${body.substring(0, maxChars)}…';
  final first = ranges.first.$1;
  var start = first - 30;
  if (start < 0) start = 0;
  var end = start + maxChars;
  if (end > body.length) {
    end = body.length;
    start = end - maxChars;
    if (start < 0) start = 0;
  }
  final prefix = start > 0 ? '…' : '';
  final suffix = end < body.length ? '…' : '';
  return '$prefix${body.substring(start, end)}$suffix';
}
