// @summary Data tests for P07A-S03 conversation signals: receipt precedence and glyph, timeline, typing throttle, activity parsing, shared local time and quiet hours, link parsing and safety, HTML previews.
// SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37 SG:STB-06 SG:STB-07 SG:STB-08 SG:STB-25 SG:STE-42
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

void main() {
  test('MSG-06 receipt settings use chat override, then contact default, then global switch', () {
    const base = SgSignalSettings();
    expect(base.showDelivered, isTrue);
    expect(base.showRead, isTrue);
    expect(
      base.copyWith(contactShowDelivered: false).showDelivered,
      isFalse,
    );
    final chatOverride = base.copyWith(
      contactShowDelivered: false,
      contactShowRead: false,
      chatShowDelivered: true,
      chatShowRead: true,
    );
    expect(chatOverride.showDelivered, isTrue);
    expect(chatOverride.showRead, isTrue);
    final globalOff = chatOverride.copyWith(globalReadReceipts: false);
    expect(globalOff.showDelivered, isFalse);
    expect(globalOff.showRead, isFalse);
    final cleared = chatOverride
        .copyWith(clearChatShowDelivered: true)
        .copyWith(clearChatShowRead: true);
    expect(cleared.chatShowDelivered, isNull);
    expect(cleared.chatShowRead, isNull);
  });

  test('MSG-06 receipt glyph folds read and delivered when switches are off', () {
    expect(
      sgReceiptGlyphFor('read', showDelivered: true, showRead: true),
      SgReceiptGlyph.read,
    );
    expect(
      sgReceiptGlyphFor('read', showDelivered: true, showRead: false),
      SgReceiptGlyph.delivered,
    );
    expect(
      sgReceiptGlyphFor('read', showDelivered: false, showRead: false),
      SgReceiptGlyph.sent,
    );
    expect(
      sgReceiptGlyphFor('delivered', showDelivered: false, showRead: true),
      SgReceiptGlyph.sent,
    );
    expect(
      sgReceiptGlyphFor('pending', showDelivered: true, showRead: true),
      SgReceiptGlyph.pending,
    );
    expect(
      sgReceiptGlyphFor('failed', showDelivered: true, showRead: true),
      SgReceiptGlyph.failed,
    );
    expect(
      sgReceiptGlyphFor('unknown', showDelivered: true, showRead: true),
      SgReceiptGlyph.pending,
    );
  });

  test('MSG-06 receipt timeline skips missing steps and ignores dates before send', () {
    final full = sgReceiptTimeline(
      sentAtMs: 100,
      deliveredAtMs: 200,
      readAtMs: 300,
    );
    expect(full.map((event) => event.label), <SgReceiptLabel>[
      SgReceiptLabel.sent,
      SgReceiptLabel.delivered,
      SgReceiptLabel.read,
    ]);
    final partial = sgReceiptTimeline(sentAtMs: 100, readAtMs: 90);
    expect(partial.map((event) => event.label), <SgReceiptLabel>[
      SgReceiptLabel.sent,
    ]);
    final onlySend = sgReceiptTimeline(sentAtMs: 100);
    expect(onlySend, hasLength(1));
    expect(onlySend.single.atMs, 100);
  });

  test('MSG-07 typing throttle allows one start per 3 seconds and one matching stop', () {
    final throttle = SgTypingThrottle();
    expect(throttle.tryStart(SgActivityKind.typing, 1000), isTrue);
    expect(throttle.tryStart(SgActivityKind.typing, 2000), isFalse);
    expect(throttle.tryStart(SgActivityKind.typing, 3999), isFalse);
    expect(throttle.tryStart(SgActivityKind.typing, 4000), isTrue);
    expect(throttle.isActive(SgActivityKind.typing), isTrue);
    expect(throttle.needStop(SgActivityKind.typing), isTrue);
    expect(throttle.needStop(SgActivityKind.typing), isFalse);
    expect(throttle.tryStart(SgActivityKind.recording, 4100), isTrue);
    expect(throttle.needStop(SgActivityKind.recording), isTrue);
  });

  test('MSG-07 MSG-33 activity indicators follow start and stop controls inside the window', () {
    final controls = <Map<String, Object?>>[
      <String, Object?>{
        'id': 'a',
        'actor': 'sara_k',
        'kind': 'typing',
        'body': 'start',
        'createdAtMs': 9000,
      },
      <String, Object?>{
        'id': 'b',
        'actor': 'sara_k',
        'kind': 'activity',
        'body': 'recording:start',
        'createdAtMs': 9001,
      },
      <String, Object?>{
        'id': 'c',
        'actor': 'salman',
        'kind': 'activity',
        'body': 'media:start',
        'createdAtMs': 5000,
      },
      <String, Object?>{
        'id': 'd',
        'actor': 'salman',
        'kind': 'activity',
        'body': 'media:stop',
        'createdAtMs': 5001,
      },
      <String, Object?>{
        'id': 'e',
        'actor': '',
        'kind': 'typing',
        'body': 'start',
        'createdAtMs': 9500,
      },
      <String, Object?>{
        'id': 'f',
        'actor': 'ali',
        'kind': 'activity',
        'body': 'unknown:start',
        'createdAtMs': 9500,
      },
    ];
    final active = sgActiveActivitiesFrom(controls, nowMs: 10000, windowMs: 5000);
    expect(active, hasLength(2));
    expect(active.any((item) => item.actor == 'sara_k' && item.kind == SgActivityKind.typing), isTrue);
    expect(active.any((item) => item.actor == 'sara_k' && item.kind == SgActivityKind.recording), isTrue);
    expect(sgActiveActivitiesFrom(controls, nowMs: 40000, windowMs: 5000), isEmpty);

    final stopped = sgActiveActivitiesFrom(<Map<String, Object?>>[
      <String, Object?>{
        'id': '1',
        'actor': 'sara_k',
        'kind': 'typing',
        'body': 'stop',
        'createdAtMs': 1000,
      },
      <String, Object?>{
        'id': '2',
        'actor': 'sara_k',
        'kind': 'typing',
        'body': 'start',
        'createdAtMs': 1200,
      },
    ], nowMs: 1300);
    expect(stopped.single.kind, SgActivityKind.typing);
    expect(SgActivityPrefs.decode(SgActivityPrefs(typing: false).encode()).typing, isFalse);
    expect(SgActivityPrefs.decode('bad'), isNotNull);
  });

  test('MSG-37 shared time encodes, decodes, validates and computes quiet hours', () {
    final share = sgTimeShareFor(
      utcOffset: const Duration(hours: 5, minutes: 30),
      quietStartMin: 22 * 60,
      quietEndMin: 7 * 60,
    );
    final decoded = SgTimeShare.decode(share.encode())!;
    expect(decoded.utcOffsetMin, 330);
    expect(decoded.quietStartMin, 1320);
    expect(decoded.quietEndMin, 420);
    expect(SgTimeShare.decode('not json'), isNull);
    expect(SgTimeShare.decode('{"utc_offset_min":9999}'), isNull);
    // 18:00 UTC is 23:30 in UTC+5:30, inside shared quiet hours.
    final quietMs = DateTime.utc(2026, 1, 1, 18).millisecondsSinceEpoch;
    expect(sgContactLocalMinuteOfDay(quietMs, 330), 23 * 60 + 30);
    expect(sgIsQuietHours(quietMs, decoded), isTrue);
    final dayMs = DateTime.utc(2026, 1, 1, 6).millisecondsSinceEpoch;
    expect(sgIsQuietHours(dayMs, decoded), isFalse);
    expect(
      sgIsQuietHours(
        DateTime.utc(2026, 1, 1, 12).millisecondsSinceEpoch,
        const SgTimeShare(utcOffsetMin: 0, quietStartMin: 60, quietEndMin: 120),
      ),
      isFalse,
    );
    expect(
      sgIsQuietHours(
        DateTime.utc(2026, 1, 1, 1, 30).millisecondsSinceEpoch,
        const SgTimeShare(utcOffsetMin: 0, quietStartMin: 60, quietEndMin: 120),
      ),
      isTrue,
    );
  });

  test('MSG-08 URL extraction, tracking strip and unsafe link rules', () {
    expect(
      sgFirstLinkUrl('Read https://example.com/a?utm_source=x.'),
      'https://example.com/a?utm_source=x',
    );
    expect(sgFirstLinkUrl('no link here'), isNull);
    expect(
      sgStripTrackingParams(
        'https://example.com/a?b=1&utm_source=x&fbclid=y#frag',
      ),
      'https://example.com/a?b=1',
    );
    expect(
      sgStripTrackingParams('https://example.com/a?utm_medium=z#top'),
      'https://example.com/a',
    );
    expect(sgIsUnsafeLink('http://example.com'), isTrue);
    expect(sgIsUnsafeLink('https://localhost/x'), isTrue);
    expect(sgIsUnsafeLink('https://127.0.0.1/x'), isTrue);
    expect(sgIsUnsafeLink('https://[::1]/x'), isTrue);
    expect(sgIsUnsafeLink('https://user:pass@example.com'), isTrue);
    expect(sgIsUnsafeLink('https://example.com:8443/x'), isTrue);
    expect(sgIsUnsafeLink('https://xn--bcher-kva.example'), isTrue);
    expect(sgIsUnsafeLink('https://example.com/${'a' * 2050}'), isTrue);
    expect(sgIsUnsafeLink('https://example.com:443/path'), isFalse);
    expect(sgIsUnsafeLink('https://example.org/path'), isFalse);
  });

  test('MSG-08 preview parser reads meta tags, falls back to title and cleans text', () async {
    const html = '<html><head><title>Fallback &amp; Title</title>'
        '<meta property="og:title" content="OG &amp; Title">'
        '<meta name="description" content="  A   long &quot;description&quot; ">'
        '<meta property="og:site_name" content="Example">'
        '</head><body></body></html>';
    final preview = sgParseLinkPreviewHtml(
      html,
      url: 'https://example.org/a',
      nowMs: 55,
    );
    expect(preview.title, 'OG & Title');
    expect(preview.description, 'A long "description"');
    expect(preview.site, 'Example');
    expect(preview.unsafe, isFalse);
    expect(preview.fetchedAtMs, 55);
    final fallback = sgParseLinkPreviewHtml(
      '<title>Only &lt;Title&gt;</title>',
      url: 'https://example.org/a',
      nowMs: 1,
    );
    expect(fallback.title, 'Only <Title>');
    expect(fallback.site, 'example.org');
    final unsafe = sgUnsafeLinkPreview('http://x.test', nowMs: 2);
    expect(unsafe.unsafe, isTrue);
    expect(unsafe.title, isEmpty);
    final fetcher = HttpLinkPreviewFetcher(clockMs: () => 10);
    final refused = await fetcher.fetch('http://127.0.0.1/admin');
    expect(refused, isNotNull);
    expect(refused!.unsafe, isTrue);
  });

  test('STB-06 STB-07 STB-08 STB-25 STE-42 setting keys read and write through the bridge', () async {
    final bridge = RecordingPlatformBridge();
    await sgWriteReadReceiptsGlobal(bridge, false);
    expect(await sgReadReadReceiptsGlobal(bridge), isFalse);
    await sgWriteTypingEnabled(bridge, false);
    expect(await sgReadTypingEnabled(bridge), isFalse);
    await sgWriteLinkPreviewsEnabled(bridge, false);
    expect(await sgReadLinkPreviewsEnabled(bridge), isFalse);
    await sgWriteTheirTimeVisible(bridge, false);
    expect(await sgReadTheirTimeVisible(bridge), isFalse);
    await sgWriteActivityPrefs(
      bridge,
      const SgActivityPrefs(typing: false, recording: true, choosingMedia: false),
    );
    final prefs = await sgReadActivityPrefs(bridge);
    expect(prefs.typing, isFalse);
    expect(prefs.recording, isTrue);
    expect(prefs.choosingMedia, isFalse);
    await bridge.writeSetting(SgSettingKeys.forwardMaxRecipients, '3');
    expect(await sgReadForwardMaxRecipients(bridge), 3);
    await bridge.writeSetting(SgSettingKeys.forwardMaxRecipients, '99');
    expect(await sgReadForwardMaxRecipients(bridge), 5);
    expect(await sgReadActivityPrefs(null), isNotNull);
  });
}
