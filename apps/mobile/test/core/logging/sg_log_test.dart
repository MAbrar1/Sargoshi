// @summary Tests for the redacting structured logger and ring buffer, plus a source lint that forbids print calls in production code.
// SG:ENG-30 — structured redacting logger with a bounded ring buffer and no print calls.
// SG:PRF-02 — no raw content, secrets, tokens or addresses reach logs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/errors/sg_error.dart';
import 'package:sargoshi/core/logging/sg_log.dart';

void main() {
  setUp(SgLog.clear);
  tearDown(SgLog.clear);

  test('secrets, tokens, emails, phones and hex keys are redacted', () {
    const raw =
        'bearer at_abcdef123456 mail ali@example.com phone +92 300 1234567 '
        'key=supersecret 00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff rt_zzzz9999';
    final redacted = SgLog.redact(raw);
    for (final secret in <String>[
      'at_abcdef123456',
      'ali@example.com',
      '+92 300 1234567',
      'supersecret',
      '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff',
      'rt_zzzz9999',
    ]) {
      expect(redacted, isNot(contains(secret)));
    }
    expect(redacted, contains('<redacted-token>'));
    expect(redacted, contains('<redacted-email>'));
    expect(redacted, contains('<redacted-phone>'));
    expect(redacted, contains('<redacted-hex>'));
  });

  test('structured entries scrub sensitive fields and keep typed error codes only', () {
    SgLog.record(
      'transport.retry',
      level: SgLogLevel.warning,
      fields: const <String, Object?>{
        'token': 'at_live_token_value',
        'attempt': 3,
        'note': 'contact ali@example.com with key deadbeefdeadbeefdeadbeefdeadbeefdeadbeef',
        'payload': 'ciphertext bytes',
      },
      timestampMs: 1700000000000,
    );
    SgLog.error(
      'ui.build',
      const SgAppError(
        kind: SgErrorKind.ui,
        code: 'ui.build',
        summary: 'secret user text ali@example.com',
      ),
    );
    SgLog.report(
      'ui.report',
      const SgAppError(
        kind: SgErrorKind.ffi,
        code: 'ffi.5',
        summary: 'private material',
      ),
    );
    final entries = SgLog.recent();
    expect(entries, hasLength(3));
    final first = entries.first;
    expect(first.fields['token'], '<redacted>');
    expect(first.fields['attempt'], 3);
    expect(first.fields['payload'], '<redacted>');
    expect(first.fields['note'], isNot(contains('ali@example.com')));
    expect(first.fields['note'], isNot(contains('deadbeef')));
    expect(entries[1].code, 'ui.build');
    expect(entries[1].kind, 'ui');
    expect(entries[1].fields, isEmpty);
    expect(entries[2].level, SgLogLevel.warning);
    expect(entries[2].fields['report'], true);
    expect(entries[2].toJson().toString(), isNot(contains('private material')));
  });

  test('ring buffer is bounded and evicts oldest entries first', () {
    for (var i = 0; i < SgLog.ringCapacity + 40; i++) {
      SgLog.record('evt', fields: <String, Object?>{'i': i});
    }
    final entries = SgLog.recent(limit: SgLog.ringCapacity);
    expect(entries, hasLength(SgLog.ringCapacity));
    expect(entries.first.fields['i'], 40);
    expect(entries.last.fields['i'], SgLog.ringCapacity + 39);
    expect(SgLog.droppedCount, 40);
    expect(SgLog.recent(limit: 0), isEmpty);
    expect(SgLog.recent(limit: 5), hasLength(5));
  });

  test('production code has no print or debugPrint calls', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue);
    final offenders = <String>[];
    final pattern = RegExp(r'(^|[^\w.])(print|debugPrint)\s*\(');
    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('.g.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) offenders.add('${entity.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}
