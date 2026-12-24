// @summary Redacting structured Sargoshi logger with a bounded in-memory ring buffer; records typed events and error codes without message content or secrets.
// SG:PRF-08 — error boundaries log a typed error code and kind for diagnosis without user content.
// SG:ENG-30 — structured redacting logger with a ring buffer; no print or debugPrint calls in production code.
// SG:PRF-02 — logging is cheap enough for the UI isolate: formatting, redaction and a fixed-size queue only.
import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../errors/sg_error.dart';

/// Severity of a structured log entry.
enum SgLogLevel { debug, info, notice, warning, error }

/// One structured, already-redacted log record in the ring buffer.
class SgLogEntry {
  const SgLogEntry({
    required this.level,
    required this.event,
    required this.timestampMs,
    this.code,
    this.kind,
    this.fields = const <String, Object?>{},
  });

  final SgLogLevel level;
  final String event;
  final int timestampMs;
  final String? code;
  final String? kind;
  final Map<String, Object?> fields;

  Map<String, Object?> toJson() => <String, Object?>{
    't': timestampMs,
    'level': level.name,
    'event': event,
    if (code != null) 'code': code,
    if (kind != null) 'kind': kind,
    if (fields.isNotEmpty) 'fields': fields,
  };
}

/// Redacting structured logger. Entry names and codes are compile-time
/// constants; every string value is scrubbed before it enters the ring buffer
/// or the developer log.
abstract final class SgLog {
  /// Maximum number of entries kept in memory.
  static const int ringCapacity = 256;

  static final ListQueue<SgLogEntry> _ring = ListQueue<SgLogEntry>();
  static int _dropped = 0;

  static final RegExp _tokenPattern = RegExp(
    r'\b(?:at|rf|rt|cl)_[A-Za-z0-9_-]{4,}',
  );
  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _secretAssignment = RegExp(
    r'\b(bearer|token|secret|key|password|passcode|pin)\s*[:=]\s*\S+',
    caseSensitive: false,
  );
  static final RegExp _hexKeyPattern = RegExp(r'\b[0-9a-fA-F]{32,}\b');
  static final RegExp _phonePattern = RegExp(r'\+?\d[\d\s-]{7,}\d');
  static final RegExp _sensitiveKey = RegExp(
    r'(token|secret|key|password|passcode|pin|email|phone|payload|body|message|content|text|title|name)',
    caseSensitive: false,
  );

  /// Records a structured event. [fields] values are scrubbed before storage.
  static void record(
    String event, {
    SgLogLevel level = SgLogLevel.info,
    String? code,
    String? kind,
    Map<String, Object?> fields = const <String, Object?>{},
    int? timestampMs,
  }) {
    final entry = SgLogEntry(
      level: level,
      event: event,
      timestampMs: timestampMs ?? DateTime.now().millisecondsSinceEpoch,
      code: code == null ? null : redact(code),
      kind: kind == null ? null : redact(kind),
      fields: _sanitizeFields(fields),
    );
    if (_ring.length >= ringCapacity) {
      _ring.removeFirst();
      _dropped++;
    }
    _ring.addLast(entry);
    final encoded = redact(jsonEncode(entry.toJson()));
    developer.log(
      encoded,
      name: 'sargoshi.log',
      level: switch (level) {
        SgLogLevel.debug => 500,
        SgLogLevel.info => 800,
        SgLogLevel.notice => 900,
        SgLogLevel.warning => 950,
        SgLogLevel.error => 1000,
      },
    );
  }

  /// Logs a typed error without its summary text.
  static void error(String event, SgAppError error) {
    record(
      event,
      level: SgLogLevel.error,
      code: error.code,
      kind: error.kind.name,
    );
  }

  /// Logs a reported typed error without its summary text.
  static void report(String event, SgAppError error) {
    record(
      event,
      level: SgLogLevel.warning,
      code: error.code,
      kind: error.kind.name,
      fields: const <String, Object?>{'report': true},
    );
  }

  /// Snapshot of the newest entries, oldest first, at most [limit] entries.
  static List<SgLogEntry> recent({int limit = 50}) {
    if (limit <= 0) return const <SgLogEntry>[];
    final skip = _ring.length > limit ? _ring.length - limit : 0;
    return _ring.skip(skip).toList(growable: false);
  }

  /// Number of entries evicted from the ring buffer since start.
  static int get droppedCount => _dropped;

  /// Clears the ring buffer; intended for tests.
  @visibleForTesting
  static void clear() {
    _ring.clear();
    _dropped = 0;
  }

  /// Scrubs tokens, email addresses, phone-like numbers, long hex keys and
  /// secret assignments from a string.
  static String redact(String value) {
    var out = value.replaceAll(_tokenPattern, '<redacted-token>');
    out = out.replaceAll(_emailPattern, '<redacted-email>');
    out = out.replaceAll(_hexKeyPattern, '<redacted-hex>');
    out = out.replaceAll(_phonePattern, '<redacted-phone>');
    out = out.replaceAllMapped(
      _secretAssignment,
      (match) => '${match.group(1)}=<redacted>',
    );
    return out;
  }

  static Map<String, Object?> _sanitizeFields(Map<String, Object?> fields) {
    if (fields.isEmpty) return const <String, Object?>{};
    final clean = <String, Object?>{};
    for (final entry in fields.entries) {
      final key = redact(entry.key);
      final value = entry.value;
      if (_sensitiveKey.hasMatch(entry.key)) {
        clean[key] = '<redacted>';
      } else if (value is String) {
        clean[key] = redact(value);
      } else if (value is num || value is bool || value == null) {
        clean[key] = value;
      } else if (value is Iterable<Object?>) {
        clean[key] = value.length;
      } else if (value is Map<Object?, Object?>) {
        clean[key] = value.length;
      } else {
        clean[key] = '<redacted>';
      }
    }
    return Map<String, Object?>.unmodifiable(clean);
  }
}
