// @summary Widget tests for profile and share card editor SCR-202: live card preview, QR, Light/Dark/Print styles, banner, accent, audience, links, audio, save, share, save image, print, states, RTL Urdu at 200 percent text, semantics and tap response under 100 ms.
// SG:SCR-202 — profile card and share card editor.
// SG:ACC-22 — banner, accent, links, audio pronunciation and per-field visibility.
// SG:EXP-07 — save image, share sheet and print actions.
// SG:STA-11 — profile card options.
// SG:STA-12 — share card style.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/features/profile/presentation/card_screen.dart';
import 'package:sargoshi/features/profile/presentation/sg_share_card.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_profile_test_support.dart';

const int _now = 1700000000000;
int _fixedNow() => _now;

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Future<void> _tapCardAction(WidgetTester tester, Finder finder) async {
  await _tapVisible(tester, finder);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 120)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  final page = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(Scrollable),
  );
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 14 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 14 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, 280));
    await tester.pumpAndSettle();
  }
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-202 card screen', () {
    testWidgets('preview reacts to style, audience, banner, accent and links', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile(
        links: const <SgProfileLink>[
          SgProfileLink(
            label: 'Site',
            url: 'https://example.test/ali',
            visibility: SgVisibility.contacts,
          ),
        ],
        audioPath: '/data/name.m4a',
        audioDurationMs: 900,
      );
      final store = FakeIdentityStore(account: account, profile: profile);
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          profile: profile,
          store: store,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sg-share-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-share-card-qr')), findsOneWidget);
      expect(find.text('Ali Khan'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('sg-share-card')),
          matching: find.text('Site'),
        ),
        findsOneWidget,
      );

      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-card-audience')),
          matching: find.text('Everyone'),
        ),
      );
      expect(
        tester
            .widget<SgBidiText>(
              find.byKey(const ValueKey('sg-share-card-name')),
            )
            .text,
        '@ali_123',
      );
      expect(find.byKey(const ValueKey('sg-share-card-bio')), findsNothing);

      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-card-style')),
          matching: find.text('Dark'),
        ),
      );
      expect(
        tester.widget<SgShareCard>(find.byType(SgShareCard)).style,
        SgShareCardStyle.dark,
      );
      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-card-style')),
          matching: find.text('Print'),
        ),
      );
      expect(
        tester.widget<SgShareCard>(find.byType(SgShareCard)).style,
        SgShareCardStyle.print,
      );
      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-card-style')),
          matching: find.text('Light'),
        ),
      );

      await _tapVisible(tester, find.byKey(const Key('sg-card-banner-vault')));
      await _tapVisible(tester, find.byKey(const Key('sg-card-accent-ember')));
      final card = tester.widget<SgShareCard>(find.byType(SgShareCard));
      expect(card.profile.bannerId, 'vault');
      expect(card.profile.accentId, 'ember');

      await _tapVisible(tester, find.byKey(const Key('sg-card-add-link')));
      expect(find.byKey(const Key('sg-card-link-1')), findsOneWidget);
      await tester.enterText(_field(const Key('sg-card-link-label-1')), 'Bad');
      await tester.enterText(
        _field(const Key('sg-card-link-url-1')),
        'ftp://x',
      );
      await tester.pump();
      await _tapVisible(tester, find.byKey(const Key('sg-card-save')));
      expect(find.byKey(const Key('sg-card-links-error')), findsOneWidget);
      expect(store.saveProfileCalls, 0);

      await tester.enterText(
        _field(const Key('sg-card-link-url-1')),
        'https://example.test/blog',
      );
      await tester.pump();
      await _tapVisible(tester, find.byKey(const Key('sg-card-save')));
      expect(store.saveProfileCalls, 1);
      expect(store.savedProfile?.links.length, 2);
      expect(store.savedProfile?.links.last.label, 'Bad');
      expect(store.savedProfile?.links.last.url, 'https://example.test/blog');
      expect(store.savedProfile?.accentId, 'ember');
      expect(store.savedProfile?.bannerId, 'vault');
      expect(find.byKey(const Key('sg-card-notice')), findsOneWidget);
    });

    testWidgets('audio record, play, delete and save work on the card', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final store = FakeIdentityStore(account: account, profile: profile);
      final platform = FakeIdentityPlatform();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          profile: profile,
          store: store,
          platform: platform,
        ),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('sg-card-audio-record')));
      expect(platform.startRecordingCalls, 1);
      await _tapVisible(tester, find.byKey(const Key('sg-card-audio-record')));
      expect(platform.stopRecordingCalls, 1);
      expect(find.byKey(const Key('sg-card-audio-play')), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('sg-card-audio-play')));
      expect(platform.played, <String>['/data/name.m4a']);
      await _tapVisible(tester, find.byKey(const Key('sg-card-audio-delete')));
      expect(platform.deleted, <String>['/data/name.m4a']);
      await _tapVisible(tester, find.byKey(const Key('sg-card-save')));
      expect(store.savedProfile?.audioPath, isNull);
      expect(store.savedProfile?.audioDurationMs, isNull);
    });

    testWidgets('save image, share and print call the platform bridge', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final platform = FakeIdentityPlatform();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
          platform: platform,
        ),
      );
      await tester.pumpAndSettle();

      await _tapCardAction(tester, find.byKey(const Key('sg-card-save-image')));
      expect(platform.savedFilenames, contains('sargoshi-ali_123.png'));
      expect(platform.savedBytes.single, isNotEmpty);
      expect(sgProfileText('Share card image saved.'), findsOneWidget);

      await _tapCardAction(tester, find.byKey(const Key('sg-card-share')));
      expect(
        platform.sharedTexts,
        contains('Find me on Sargoshi: https://sargoshi.app/u/ali_123'),
      );
      expect(sgProfileText('Share sheet opened.'), findsOneWidget);

      await _tapCardAction(tester, find.byKey(const Key('sg-card-print')));
      expect(platform.printedTitles, contains('Profile card'));
      expect(sgProfileText('Print dialog opened.'), findsOneWidget);
    });

    testWidgets('platform permission denial shows the denied card', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final platform = FakeIdentityPlatform()
        ..saveError = PlatformException(code: 'permission_denied');
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
          platform: platform,
        ),
      );
      await tester.pumpAndSettle();
      await _tapCardAction(tester, find.byKey(const Key('sg-card-save-image')));
      expect(find.byKey(const Key('sg-card-platform-denied')), findsOneWidget);
    });

    testWidgets('loading, empty, error, offline and permission states', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final gate = Completer<void>();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
          accountGate: gate,
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('sg-card-loading')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-share-card')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          store: FakeIdentityStore(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-card-empty')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(SgIdentityErrorKind.offline),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-card-offline')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          profileError: const SgIdentityException(
            SgIdentityErrorKind.permissionDenied,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-card-permission')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileCardScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          profileError: const SgIdentityException(SgIdentityErrorKind.server),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-card-error')), findsOneWidget);
    });

    testWidgets(
      'RTL Urdu at 200 percent text, semantics and tap response under 100 ms',
      (tester) async {
        final account = testIdentity();
        final profile = testProfile();
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          sgProfileTestApp(
            home: const SgProfileCardScreen(nowMs: _fixedNow),
            account: account,
            profile: profile,
            store: FakeIdentityStore(account: account, profile: profile),
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
          ),
        );
        await tester.pumpAndSettle();
        final element = tester.element(
          find.byKey(const Key('sg-card-scaffold')),
        );
        expect(Directionality.of(element), TextDirection.rtl);
        expect(sgProfileText('پروفائل کارڈ'), findsWidgets);
        expect(tester.takeException(), isNull);

        final banner = find.byKey(const Key('sg-card-banner-subtle'));
        await tester.ensureVisible(banner);
        await tester.pump();
        final watch = Stopwatch()..start();
        await tester.tap(banner);
        await tester.pump();
        watch.stop();
        debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
        expect(watch.elapsedMilliseconds, lessThan(100));
        handle.dispose();
      },
    );
  });
}
