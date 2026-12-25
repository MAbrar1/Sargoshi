// @summary Unit tests for profile, status and share card models: visibility rules, field validation, links, username skeleton warnings, cooldown, status expiry and card styles.
// SG:ACC-06 SG:ACC-10 SG:ACC-22 SG:EXP-06 SG:STA-01 SG:STA-02 SG:STA-03 SG:STA-10 SG:STA-11 SG:STA-12
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_profile_models.dart';

void main() {
  group('visibility rules', () {
    test('everyone, contacts and nobody resolve per audience', () {
      expect(
        sgFieldVisible(SgVisibility.everyone, SgShareAudience.everyone),
        isTrue,
      );
      expect(
        sgFieldVisible(SgVisibility.everyone, SgShareAudience.contacts),
        isTrue,
      );
      expect(
        sgFieldVisible(SgVisibility.contacts, SgShareAudience.everyone),
        isFalse,
      );
      expect(
        sgFieldVisible(SgVisibility.contacts, SgShareAudience.contacts),
        isTrue,
      );
      expect(
        sgFieldVisible(SgVisibility.nobody, SgShareAudience.everyone),
        isFalse,
      );
      expect(
        sgFieldVisible(SgVisibility.nobody, SgShareAudience.contacts),
        isFalse,
      );
    });

    test('wire values round trip and reject unknown values', () {
      for (final value in SgVisibility.values) {
        expect(SgVisibility.fromWire(value.wire), value);
      }
      expect(() => SgVisibility.fromWire('friends'), throwsFormatException);
      for (final value in SgStatusAudience.values) {
        expect(SgStatusAudience.fromWire(value.wire), value);
      }
      for (final value in SgStatusSource.values) {
        expect(SgStatusSource.fromWire(value.wire), value);
      }
    });
  });

  group('profile validation and links', () {
    test('display name and bio rules', () {
      expect(sgValidateProfileName('Ali Khan'), isNull);
      expect(sgValidateProfileName('   '), SgProfileFieldError.name);
      expect(sgValidateProfileName('a' * 65), SgProfileFieldError.name);
      expect(sgValidateProfileName('bad\nname'), SgProfileFieldError.name);
      expect(sgValidateProfileBio('Line one\nLine two'), isNull);
      expect(sgValidateProfileBio('a' * 161), SgProfileFieldError.bio);
      expect(sgValidateProfileBio('tab\there'), SgProfileFieldError.bio);
    });

    test('links validate scheme, length and count and round trip JSON', () {
      const ok = SgProfileLink(
        label: 'Site',
        url: 'https://example.test/ali',
        visibility: SgVisibility.everyone,
      );
      expect(sgValidateProfileLinks(const <SgProfileLink>[ok]), isNull);
      expect(
        sgValidateProfileLinks(const <SgProfileLink>[
          SgProfileLink(label: 'Bad', url: 'ftp://example.test'),
        ]),
        SgProfileFieldError.links,
      );
      expect(
        sgValidateProfileLinks(const <SgProfileLink>[
          SgProfileLink(label: 'Bad', url: 'https://example.test/has space'),
        ]),
        SgProfileFieldError.links,
      );
      expect(
        sgValidateProfileLinks(const <SgProfileLink>[
          SgProfileLink(label: '', url: 'https://example.test'),
        ]),
        SgProfileFieldError.links,
      );
      expect(
        sgValidateProfileLinks(<SgProfileLink>[
          SgProfileLink(label: 'x' * 25, url: 'https://example.test'),
        ]),
        SgProfileFieldError.links,
      );
      final tooMany = List<SgProfileLink>.filled(sgMaxProfileLinks + 1, ok);
      expect(sgValidateProfileLinks(tooMany), SgProfileFieldError.links);
      final encoded = sgEncodeProfileLinks(const <SgProfileLink>[ok]);
      final decoded = sgDecodeProfileLinks(encoded);
      expect(decoded.single.label, 'Site');
      expect(decoded.single.url, 'https://example.test/ali');
      expect(decoded.single.visibility, SgVisibility.everyone);
      expect(sgDecodeProfileLinks('not json'), isEmpty);
      expect(sgDecodeProfileLinks('{"a":1}'), isEmpty);
    });

    test('profile copyWith clears nullable photo and audio', () {
      final base = SgProfile.defaults(username: 'ali', displayName: 'Ali');
      final withAudio = base.copyWith(
        photo: testBytes,
        audioPath: '/tmp/name.m4a',
        audioDurationMs: 500,
      );
      expect(withAudio.photo, isNotNull);
      expect(withAudio.audioPath, '/tmp/name.m4a');
      final cleared = withAudio.copyWith(
        photo: null,
        audioPath: null,
        audioDurationMs: null,
      );
      expect(cleared.photo, isNull);
      expect(cleared.audioPath, isNull);
      expect(cleared.audioDurationMs, isNull);
      final kept = withAudio.copyWith(bio: 'New bio');
      expect(kept.photo, same(testBytes));
      expect(kept.audioPath, '/tmp/name.m4a');
    });
  });

  group('username skeleton and cooldown', () {
    test('look-alike characters map to plain letters', () {
      expect(sgUsernameSkeleton('4l1_ce'), 'allce');
      expect(sgUsernameSkeleton('a11ce'), 'allce');
      expect(sgUsernameSkeleton('b0b'), 'bob');
      expect(sgUsernameSkeleton('5am@n'), 'saman');
      expect(sgUsernameSkeleton('A_B.C'), 'abc');
      expect(sgUsernameSkeleton('a1i'), 'ali');
      expect(sgUsernameSkeleton('z3r0'), 'zero');
      expect(sgUsernameSkeleton('7om'), 'tom');
      expect(sgUsernameSkeleton(r'$hah'), 'shah');
    });

    test(
      'look-alike warnings compare current, reserved and display name only',
      () {
        final warnings = sgUsernameLookalikes(
          candidate: '4l1_ce',
          currentUsername: '4l1ce',
          reservedUsername: 'a11ce',
          displayName: 'Al1ce',
        );
        expect(warnings.map((w) => w.kind), contains('current'));
        expect(warnings.map((w) => w.kind), contains('reserved'));
        expect(warnings.map((w) => w.kind), contains('displayName'));
        expect(warnings.length, 3);
        expect(
          sgUsernameLookalikes(
            candidate: 'alice',
            currentUsername: 'alice',
            displayName: 'Alice',
          ),
          isEmpty,
        );
        expect(
          sgUsernameLookalikes(
            candidate: 'bob',
            currentUsername: 'alice',
            displayName: 'Alice',
          ),
          isEmpty,
        );
        expect(
          sgUsernameLookalikes(
            candidate: '___',
            currentUsername: 'alice',
            displayName: 'Alice',
          ),
          isEmpty,
        );
      },
    );

    test('cooldown remaining is thirty days and then clears', () {
      const changedAt = 1700000000000;
      expect(
        sgUsernameCooldownRemainingMs(changedAt, changedAt),
        sgUsernameCooldownMs,
      );
      expect(
        sgUsernameCooldownRemainingMs(
          changedAt,
          changedAt + sgUsernameCooldownMs - 1,
        ),
        1,
      );
      expect(
        sgUsernameCooldownRemainingMs(
          changedAt,
          changedAt + sgUsernameCooldownMs,
        ),
        isNull,
      );
    });
  });

  group('status model', () {
    test('active status respects expiry and content', () {
      const status = SgStatus(
        text: 'In a meeting',
        emoji: '💼',
        endAtMs: 2000,
        setAtMs: 1000,
        updatedAtMs: 1000,
      );
      expect(status.hasContent, isTrue);
      expect(status.isActiveAt(999), isTrue);
      expect(status.isActiveAt(1999), isTrue);
      expect(status.isActiveAt(2000), isFalse);
      expect(status.remainingFraction(1000), 1);
      expect(status.remainingFraction(1500), 0.5);
      expect(status.remainingFraction(2000), 0);
      const empty = SgStatus(
        text: '  ',
        emoji: '',
        setAtMs: 1000,
        updatedAtMs: 1000,
      );
      expect(empty.hasContent, isFalse);
      expect(empty.isActiveAt(1000), isFalse);
      expect(empty.remainingFraction(1000), isNull);
      const open = SgStatus(
        text: 'Available',
        emoji: '😊',
        setAtMs: 1000,
        updatedAtMs: 1000,
      );
      expect(open.isActiveAt(999999), isTrue);
      expect(open.remainingFraction(999999), isNull);
    });

    test('durations, presets and URLs', () {
      expect(sgStatusEndAtMs(1000, 30), 1000 + 30 * 60 * 1000);
      expect(sgStatusEndAtMs(1000, 0), isNull);
      expect(SgStatusPreset.fromId('work'), SgStatusPreset.work);
      expect(SgStatusPreset.fromId('nope'), isNull);
      expect(SgStatusPreset.values.map((p) => p.id).toSet(), <String>{
        'work',
        'praying',
        'driving',
        'away',
      });
      expect(sgShareCardUrl('ali_123'), 'https://sargoshi.app/u/ali_123');
      expect(SgShareCardStyle.light.themeId, 'parchment');
      expect(SgShareCardStyle.dark.themeId, 'dusk');
      expect(SgShareCardStyle.print.themeId, 'hc-light');
      expect(SgProfileBanner.fromId('vault'), SgProfileBanner.vault);
      expect(SgProfileBanner.fromId('unknown'), SgProfileBanner.dawn);
    });
  });
}

final testBytes = Uint8List.fromList(<int>[1, 2, 3]);
