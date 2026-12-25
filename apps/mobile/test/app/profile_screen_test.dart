// @summary Widget tests for the profile screen SCR-015: photo pick and remove, name and bio save, field visibility preview, name pronunciation audio, validation, states, navigation, RTL Urdu at 200 percent text, semantics and tap response under 100 ms.
// SG:SCR-015 — profile and field visibility screen.
// SG:ACC-06 — per-field visibility and live audience preview.
// SG:ACC-22 — name pronunciation audio and card editor link.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/features/profile/presentation/profile_screen.dart';
import 'package:sargoshi/shared/sg_identity.dart';

import '../support/sg_profile_test_support.dart';

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  final page = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(Scrollable),
  );
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, 280));
    await tester.pumpAndSettle();
  }
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-015 profile screen', () {
    testWidgets('photo pick and remove, name save and validation', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final store = FakeIdentityStore(account: account, profile: profile);
      final platform = FakeIdentityPlatform()
        ..photoBytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final pushed = <RouteSettings>[];
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: store,
          platform: platform,
          pushedRoutes: pushed,
          navigatorKey: navigatorKey,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-scaffold')), findsOneWidget);
      expect(find.byKey(const Key('sg-profile-avatar')), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('sg-profile-photo-pick')));
      expect(platform.pickCalls, 1);
      expect(
        tester.widget<SgAvatar>(find.byKey(const Key('sg-profile-avatar'))).image,
        isNotNull,
      );
      expect(find.byKey(const Key('sg-profile-photo-remove')), findsOneWidget);
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-photo-remove')),
      );
      expect(
        tester.widget<SgAvatar>(find.byKey(const Key('sg-profile-avatar'))).image,
        isNull,
      );

      await tester.enterText(_field(const Key('sg-profile-name')), '');
      await _tapVisible(tester, find.byKey(const Key('sg-profile-save')));
      expect(sgProfileText('Enter a name up to 64 characters.'), findsWidgets);
      expect(store.saveProfileCalls, 0);

      await tester.enterText(
        _field(const Key('sg-profile-name')),
        'Ali Raza',
      );
      await tester.enterText(
        _field(const Key('sg-profile-bio')),
        'New bio line',
      );
      await _tapVisible(tester, find.byKey(const Key('sg-profile-save')));
      expect(store.saveProfileCalls, 1);
      expect(store.savedProfile?.displayName, 'Ali Raza');
      expect(store.savedProfile?.bio, 'New bio line');
      expect(find.byKey(const Key('sg-profile-notice')), findsOneWidget);
      expect(sgProfileText('Profile saved.'), findsWidgets);

      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-card-link')),
      );
      expect(pushed.last.name, '/you/card');
      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-username-link')),
      );
      expect(pushed.last.name, '/you/username');
    });

    testWidgets('photo too large is rejected without saving', (tester) async {
      final account = testIdentity();
      final profile = testProfile();
      final store = FakeIdentityStore(account: account, profile: profile);
      final platform = FakeIdentityPlatform()
        ..photoBytes = Uint8List(2 * 1024 * 1024 + 1);
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: store,
          platform: platform,
        ),
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.byKey(const Key('sg-profile-photo-pick')));
      expect(sgProfileText('That photo is too large'), findsOneWidget);
      expect(find.byKey(const Key('sg-profile-photo-remove')), findsNothing);
    });

    testWidgets('visibility controls update the live audience preview', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('sg-profile-preview-name')),
          matching: sgProfileText('Ali Khan'),
        ),
        findsOneWidget,
      );
      // Switch the preview to Everyone: contacts-only fields become hidden.
      final previewEveryone = find.descendant(
        of: find.byKey(const Key('sg-profile-preview')),
        matching: find.text('Everyone'),
      );
      await _tapVisible(tester, previewEveryone);
      expect(
        find.descendant(
          of: find.byKey(const Key('sg-profile-preview-name')),
          matching: sgProfileText('Hidden for this audience'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('sg-profile-preview-bio')),
          matching: sgProfileText('Hidden for this audience'),
        ),
        findsOneWidget,
      );
      // Set name visibility to Everyone and check it shows for Everyone.
      final nameNobody = find.descendant(
        of: find.byKey(const Key('sg-profile-name-visibility')),
        matching: find.text('Nobody'),
      );
      await _tapVisible(tester, nameNobody);
      expect(
        find.descendant(
          of: find.byKey(const Key('sg-profile-preview-name')),
          matching: sgProfileText('Hidden for this audience'),
        ),
        findsOneWidget,
      );
      final nameEveryone = find.descendant(
        of: find.byKey(const Key('sg-profile-name-visibility')),
        matching: find.text('Everyone'),
      );
      await _tapVisible(tester, nameEveryone);
      expect(
        find.descendant(
          of: find.byKey(const Key('sg-profile-preview-name')),
          matching: sgProfileText('Ali Khan'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('name pronunciation records, plays, deletes and handles denied permission', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final store = FakeIdentityStore(account: account, profile: profile);
      final platform = FakeIdentityPlatform();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: store,
          platform: platform,
        ),
      );
      await tester.pumpAndSettle();
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-record')),
      );
      expect(platform.startRecordingCalls, 1);
      expect(sgProfileText('Stop recording'), findsWidgets);
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-record')),
      );
      expect(platform.stopRecordingCalls, 1);
      expect(find.byKey(const Key('sg-profile-audio-play')), findsOneWidget);
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-play')),
      );
      expect(platform.played, <String>['/data/name.m4a']);
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-play')),
      );
      expect(platform.stopAudioCalls, 1);
      await _tapVisible(tester, find.byKey(const Key('sg-profile-save')));
      expect(store.savedProfile?.audioPath, '/data/name.m4a');
      expect(store.savedProfile?.audioDurationMs, 900);
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-delete')),
      );
      expect(platform.deleted, <String>['/data/name.m4a']);
      expect(find.byKey(const Key('sg-profile-audio-play')), findsNothing);

      platform.startError = PlatformException(
        code: 'permission_denied',
        message: 'denied',
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('sg-profile-audio-record')),
      );
      expect(
        find.byKey(const Key('sg-profile-audio-permission')),
        findsOneWidget,
      );
      expect(platform.startRecordingCalls, 2);
    });

    testWidgets('loading, empty, error, offline and permission states', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();

      final gate = Completer<void>();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
          accountGate: gate,
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('sg-profile-loading')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-save')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          store: FakeIdentityStore(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-empty')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(SgIdentityErrorKind.offline),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-offline')), findsOneWidget);
      expect(find.byKey(const Key('sg-profile-retry')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          store: FakeIdentityStore(account: account),
          profileError: const SgIdentityException(
            SgIdentityErrorKind.permissionDenied,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-permission')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(SgIdentityErrorKind.server),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-profile-error')), findsOneWidget);
    });

    testWidgets('RTL Urdu at 200 percent text, semantics and tap response under 100 ms', (
      tester,
    ) async {
      final account = testIdentity();
      final profile = testProfile();
      final store = FakeIdentityStore(account: account, profile: profile);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgProfileScreen(),
          account: account,
          profile: profile,
          store: store,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2.0),
        ),
      );
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(SgProfileScreen));
      expect(Directionality.of(element), TextDirection.rtl);
      expect(sgProfileText('پروفائل'), findsWidgets);
      expect(find.bySemanticsLabel('تصویر چنیں'), findsWidgets);
      expect(tester.takeException(), isNull);

      final save = find.byKey(const Key('sg-profile-save'));
      await tester.ensureVisible(save);
      await tester.pump();
      final watch = Stopwatch()..start();
      await tester.tap(save);
      await tester.pump();
      watch.stop();
      debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
      expect(watch.elapsedMilliseconds, lessThan(100));
      await tester.pumpAndSettle();
      expect(store.saveProfileCalls, 1);
      handle.dispose();
    });
  });
}
