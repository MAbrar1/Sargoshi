// @summary Widget tests for P06-S05 contacts screens: add friend by username, QR, invite link and expired link; public profile preview; rotating contact link manager and invite card sharing.
// SG:ACC-02 SG:ACC-14 SG:GRW-03 SG:STA-04 SG:SCR-009 SG:SCR-010 SG:SCR-016
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/features/contacts/application/sg_contacts_providers.dart';
import 'package:sargoshi/features/contacts/presentation/add_friend_screen.dart';
import 'package:sargoshi/features/contacts/presentation/contact_links_screen.dart';
import 'package:sargoshi/features/contacts/presentation/public_profile_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_app_lock_test_support.dart' show sgLockText;
import '../support/sg_contacts_test_support.dart';
import '../support/sg_profile_test_support.dart';

void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _enterAddField(WidgetTester tester, String text) async {
  await tester.tap(find.byKey(const Key('sg-add-field')));
  await tester.pump();
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('sg-add-field')),
      matching: find.byType(EditableText),
    ),
    text,
  );
}

void main() {
  testWidgets('SCR-009 add friend shows safe preview and adds contact', (
    tester,
  ) async {
    _bigView(tester);
    final api = FakeContactsApi();
    final store = FakeContactsStore();
    final service = testContactsService(api: api, store: store);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-add-contacts-empty')), findsOneWidget);

    await _enterAddField(tester, 'ali_123');
    await tester.tap(find.byKey(const Key('sg-add-lookup')));
    await _settle(tester);
    expect(api.previewCalls, <String>['ali_123']);
    expect(find.byKey(const Key('sg-add-preview')), findsOneWidget);
    expect(sgLockText('Ali Raza'), findsOneWidget);
    expect(sgLockText('@ali_123'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-add-confirm')));
    await _settle(tester);
    expect(store.contacts.single.username, 'ali_123');
    expect(store.contacts.single.source, 'text');
    expect(find.byKey(const Key('sg-add-notice')), findsOneWidget);
    expect(find.byKey(const Key('sg-add-contact-ali_123')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-add-remove-ali_123')));
    await _settle(tester);
    expect(store.removed, <String>['ali_123']);
    expect(find.byKey(const Key('sg-add-contacts-empty')), findsOneWidget);
  });

  testWidgets('SCR-009 add friend scans invite QR and handles expired link', (
    tester,
  ) async {
    _bigView(tester);
    final api = FakeContactsApi();
    final store = FakeContactsStore();
    final service = testContactsService(api: api, store: store);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    await _enterAddField(tester, 'https://sargoshi.app/add?invite=sara_k');
    await tester.tap(find.byKey(const Key('sg-add-lookup')));
    await _settle(tester);
    expect(api.previewCalls.last, 'sara_k');
    expect(sgLockText('Sara Khan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-add-confirm')));
    await _settle(tester);
    expect(store.contacts.single.source, 'invite');

    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(
          initialInput: 'https://sargoshi.app/c/oldtoken1234567890ab',
        ),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(api.resolveCalls, <String>['oldtoken1234567890ab']);
    expect(find.byKey(const Key('sg-add-expired')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-add-expired-retry')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-add-expired')), findsNothing);
  });

  testWidgets('SCR-009 add friend reports invalid input and clipboard link', (
    tester,
  ) async {
    _bigView(tester);
    final service = testContactsService();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.getData') {
            return <String, Object?>{'text': 'https://sargoshi.app/u/ali_123'};
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-add-clipboard')), findsOneWidget);

    await _enterAddField(tester, 'not a link');
    await tester.tap(find.byKey(const Key('sg-add-lookup')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-add-error')), findsOneWidget);
  });

  testWidgets('ACC-02 add friend QR scan and own QR are the fallback path', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeContactsStore();
    final platform = FakePasskeyPlatform()..scanResult = 'sargoshi://u/sara_k';
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(
            account: testIdentity(username: 'me_user'),
            passkeyPlatform: platform,
          ),
          sgContactsServiceProvider.overrideWithValue(
            testContactsService(store: store),
          ),
        ],
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-add-scan')));
    await _settle(tester);
    expect(platform.scans, 1);
    expect(find.byKey(const Key('sg-add-preview')), findsOneWidget);
    expect(sgLockText('Sara Khan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-add-confirm')));
    await _settle(tester);
    expect(store.contacts.single.source, 'qr');

    await tester.tap(find.byKey(const Key('sg-add-show-qr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-my-qr')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-add-my-qr-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-my-qr')), findsNothing);
  });

  testWidgets('SCR-010 public profile previews and adds contact', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeContactsStore();
    final service = testContactsService(store: store);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPublicProfileScreen(username: 'ali_123'),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-public-profile')), findsOneWidget);
    expect(sgLockText('Ali Raza'), findsOneWidget);
    expect(sgLockText('@ali_123'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-public-profile-add')));
    await _settle(tester);
    expect(store.contacts.single.username, 'ali_123');
    expect(find.byKey(const Key('sg-public-profile-notice')), findsOneWidget);
  });

  testWidgets('SCR-016 contact links rotate, revoke and share invite card', (
    tester,
  ) async {
    _bigView(tester);
    final api = FakeContactsApi();
    final store = FakeContactsStore(const <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
      ),
    ]);
    final identity = FakeIdentityPlatform();
    final service = testContactsService(api: api, store: store);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgContactLinksScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(
            account: testIdentity(username: 'ali_123', displayName: 'Ali Raza'),
            identityPlatform: identity,
          ),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-contact-links-qr')), findsOneWidget);
    expect(find.byKey(const Key('sg-invite-card')), findsOneWidget);
    expect(
      find.byKey(const Key('sg-contact-links-contact-sara_k')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const Key('sg-contact-links-schedule-monthly')),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-contact-links-rotate')));
    await _settle(tester);
    expect(api.rotatedSchedules, <String>['monthly']);
    expect(api.rotatedKeys.single, isNotEmpty);
    expect(find.byKey(const Key('sg-contact-links-notice')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('sg-contact-links-share')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-contact-links-share')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      identity.sharedTexts.single,
      contains('https://sargoshi.app/add?invite=ali_123'),
    );

    await tester.ensureVisible(
      find.byKey(const Key('sg-contact-links-revoke')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-contact-links-revoke')));
    await _settle(tester);
    expect(api.revokeTokens, <String>['at_secret_token']);
    expect(find.byKey(const Key('sg-contact-links-qr')), findsNothing);
    expect(sgLockText('Link revoked'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('sg-contact-links-remove-sara_k')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-contact-links-remove-sara_k')));
    await _settle(tester);
    expect(store.removed, <String>['sara_k']);
  });
}
