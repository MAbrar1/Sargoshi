// @summary Widget tests for P06-S07: contact nickname/note edit and search, STC-11 remote wipe choice, biometric remote wipe, ALR-20 wiped notice and SCR-019 account switcher under 300 ms.
// SG:ACC-16 SG:ACC-08 SG:ACC-11 SG:STC-11 SG:STA-07 SG:ALR-20 SG:SCR-019 SG:GRW-03
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/data/sg_accounts_store.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/data/sg_identity_revision.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/contacts/application/sg_contacts_providers.dart';
import 'package:sargoshi/features/contacts/presentation/add_friend_screen.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/features/security/presentation/device_detail_screen.dart';
import 'package:sargoshi/features/security/presentation/devices_screen.dart';
import 'package:sargoshi/platform/sg_notification_channels.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_app_lock_test_support.dart';
import '../support/sg_contacts_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

Finder _bidiText(String text) => find.byWidgetPredicate(
  (widget) => widget is SgBidiText && widget.text == text,
);

class _FakeNotificationChannels implements SgNotificationChannels {
  final List<String> channels = <String>[];
  final List<String> names = <String>[];

  @override
  Future<void> ensureAccountChannel({
    required String channelId,
    required String accountName,
  }) async {
    channels.add(channelId);
    names.add(accountName);
  }
}

class _SwitchAccountsStore implements SgAccountsStore {
  _SwitchAccountsStore(this.accounts);

  final List<SgLocalIdentity> accounts;
  String activeId = 'acct-1';
  final List<String> switched = <String>[];
  final List<String> lockUpdates = <String>[];

  SgLocalIdentity? get active {
    for (final account in accounts) {
      if (account.accountId == activeId) return account;
    }
    return null;
  }

  @override
  Future<List<SgLocalIdentity>> loadAccounts() async =>
      List<SgLocalIdentity>.of(accounts);

  @override
  Future<void> switchAccount(String accountId) async {
    activeId = accountId;
    switched.add(accountId);
    sgBumpIdentityRevision();
  }

  @override
  Future<void> updateActiveLockSettings({
    required String lockMode,
    required String lockAfter,
  }) async {
    lockUpdates.add('$lockMode|$lockAfter');
  }

  @override
  Future<void> clearForWipe() async {}
}

const SgDeviceRecord currentPhone = SgDeviceRecord(
  id: 'dev-1',
  name: 'This phone',
  platform: 'android',
  appVersion: '1.0.0',
  health: 'healthy',
  isCurrent: true,
  lastActiveAtMs: 1,
  lastIpClass: 'home',
  locationClass: 'home',
  createdAtMs: 1,
);
const SgDeviceRecord tablet = SgDeviceRecord(
  id: 'dev-tab',
  name: 'Tablet',
  platform: 'android',
  appVersion: '1.0.0',
  health: 'healthy',
  isCurrent: false,
  lastActiveAtMs: 1,
  lastIpClass: 'home',
  locationClass: 'home',
  createdAtMs: 1,
);

SgLocalIdentity _account({
  required String accountId,
  required String username,
  required String displayName,
  String colorRing = 'dawn',
  String lockMode = 'off',
}) => SgLocalIdentity(
  username: username,
  displayName: displayName,
  accountId: accountId,
  deviceId: 'dev-$accountId',
  accessToken: 'at-$accountId',
  refreshToken: 'rf-$accountId',
  colorRing: colorRing,
  lockMode: lockMode,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ACC-11 STA-07 contact notes edit, list and search', (tester) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = FakeContactsStore(const <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
      ),
    ]);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(
            testContactsService(store: store),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-contact-sara_k')), findsOneWidget);
    expect(find.byKey(const Key('sg-add-notes-sync')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-add-notes-sara_k')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-contact-notes-sheet')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('sg-contact-nickname-field')),
      'Bestie',
    );
    await tester.enterText(
      find.byKey(const Key('sg-contact-note-field')),
      'Likes tea',
    );
    await tester.tap(find.byKey(const Key('sg-contact-notes-save')));
    await tester.pumpAndSettle();
    expect(store.contacts.single.nickname, 'Bestie');
    expect(store.contacts.single.privateNote, 'Likes tea');
    expect(_bidiText('Bestie'), findsWidgets);
    expect(_bidiText('Likes tea'), findsWidgets);

    await tester.enterText(find.byKey(const Key('sg-add-search')), 'tea');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-contact-sara_k')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sg-add-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-contact-sara_k')), findsNothing);
    expect(find.byKey(const Key('sg-add-search-empty')), findsOneWidget);
  });

  testWidgets('ACC-11 sync shows no-key message without recovery phrase', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = FakeContactsStore(const <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
      ),
    ]);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgAddFriendScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
          sgContactsServiceProvider.overrideWithValue(
            testContactsService(store: store),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-add-notes-sync')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-add-error')), findsOneWidget);
    expect(find.textContaining('Recovery Kit'), findsWidgets);
  });

  testWidgets('STC-11 devices screen saves Ask, Always and Never', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final bridge = RecordingPlatformBridge();
    final link = FakeDeviceLinkService()..devices = const <SgDeviceRecord>[
      currentPhone,
      tablet,
    ];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDevicesScreen(),
        bridge: bridge,
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-stc11-card')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-segment-1')));
    await tester.pumpAndSettle();
    expect(bridge.settings[SgSettingKeys.remoteWipeOnSignOut], 'always');
    await tester.tap(find.byKey(const ValueKey('sg-segment-2')));
    await tester.pumpAndSettle();
    expect(bridge.settings[SgSettingKeys.remoteWipeOnSignOut], 'never');
    await tester.tap(find.byKey(const ValueKey('sg-segment-0')));
    await tester.pumpAndSettle();
    expect(bridge.settings[SgSettingKeys.remoteWipeOnSignOut], 'ask');
  });

  testWidgets('STC-11 Always wipes a signed-out device after biometric check', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final appLock = FakeAppLockPlatform();
    final link = FakeDeviceLinkService()
      ..devices = const <SgDeviceRecord>[currentPhone, tablet];
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{
        SgSettingKeys.remoteWipeOnSignOut: 'always',
      },
    );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeviceDetailScreen(deviceId: 'dev-tab', initial: tablet),
        appLockPlatform: appLock,
        bridge: bridge,
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-device-revoke')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-device-confirm-revoke')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-device-confirm-wipe')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-device-confirm-wipe')));
    await tester.pumpAndSettle();
    expect(appLock.authenticateCalls, 1);
    expect(link.revokedDeviceIds, <String>['dev-tab']);
    expect(link.wipedDeviceIds, <String>['dev-tab']);
  });

  testWidgets('ACC-16 wipe lists erased data and refuses without biometric', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final appLock = FakeAppLockPlatform()..authenticateResult = false;
    final link = FakeDeviceLinkService()
      ..devices = const <SgDeviceRecord>[currentPhone, tablet];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeviceDetailScreen(deviceId: 'dev-tab', initial: tablet),
        appLockPlatform: appLock,
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-device-wipe')));
    await tester.pumpAndSettle();
    expect(find.textContaining('chats'), findsWidgets);
    expect(find.textContaining('keys'), findsWidgets);
    expect(find.textContaining('Vault'), findsWidgets);
    await tester.tap(find.byKey(const Key('sg-device-confirm-wipe')));
    await tester.pumpAndSettle();
    expect(appLock.authenticateCalls, 1);
    expect(link.wipedDeviceIds, isEmpty);
    expect(find.byKey(const Key('sg-device-detail-notice')), findsOneWidget);
  });

  testWidgets('ALR-20 wiped notice offers learn more and sign in again', (
    tester,
  ) async {
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.wipedNotice: 'pending'},
    );
    await tester.pumpWidget(
      sgTestScope(bridge: bridge, child: const SargoshiApp()),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-alr20-sheet')), findsOneWidget);
    expect(bridge.settings[SgSettingKeys.wipedNotice], 'none');
    await tester.tap(find.byKey(const Key('sg-alr20-learn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-alr20-learn-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-alr20-learn-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-alr20-learn-dialog')), findsNothing);
    expect(find.byKey(const Key('sg-alr20-sheet')), findsNothing);
  });

  testWidgets('ALR-20 sign in again opens the sign-up route', (tester) async {
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.wipedNotice: 'pending'},
    );
    await tester.pumpWidget(
      sgTestScope(bridge: bridge, child: const SargoshiApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-alr20-signin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-signup-scaffold')), findsOneWidget);
  });

  testWidgets(
    'ACC-08 SCR-019 long press avatar opens switcher and switches under 300 ms',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final accounts = <SgLocalIdentity>[
        _account(
          accountId: 'acct-1',
          username: 'ali_123',
          displayName: 'Ali Raza',
        ),
        _account(
          accountId: 'acct-2',
          username: 'sara_k',
          displayName: 'Sara Khan',
          colorRing: 'ember',
          lockMode: 'pin',
        ),
      ];
      final store = _SwitchAccountsStore(accounts);
      final notify = _FakeNotificationChannels();
      final identityStore = FakeIdentityStore(
        account: accounts.first,
        profile: testProfile(username: 'ali_123', displayName: 'Ali Raza'),
      );
      await tester.pumpWidget(
        sgTestScope(
          overrides: <Override>[
            sgIdentityStoreProvider.overrideWithValue(identityStore),
            sgAccountsStoreProvider.overrideWithValue(store),
            sgAccountsProvider.overrideWith((ref) {
              ref.watch(sgIdentityRevisionProvider);
              return Future<List<SgLocalIdentity>>.value(store.accounts);
            }),
            sgLocalAccountProvider.overrideWith((ref) {
              ref.watch(sgIdentityRevisionProvider);
              return Future<SgLocalIdentity?>.value(store.active);
            }),
            sgNotificationChannelsProvider.overrideWithValue(notify),
          ],
          child: const SargoshiApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(_bidiText('Ali Raza'), findsWidgets);
      expect(notify.channels, contains('sg_account_acct_1'));

      await tester.longPress(find.byKey(const Key('sg-shell-account-avatar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-account-switcher-sheet')), findsOneWidget);
      expect(find.byKey(const Key('sg-account-switch-ali_123')), findsOneWidget);
      expect(find.byKey(const Key('sg-account-switch-sara_k')), findsOneWidget);
      expect(find.byKey(const Key('sg-account-ring-ali_123')), findsOneWidget);
      expect(find.byKey(const Key('sg-account-ring-sara_k')), findsOneWidget);

      final stopwatch = Stopwatch()..start();
      await tester.tap(find.byKey(const Key('sg-account-switch-sara_k')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (store.activeId == 'acct-2' &&
            notify.channels.contains('sg_account_acct_2') &&
            _bidiText('Sara Khan').evaluate().isNotEmpty) {
          break;
        }
      }
      stopwatch.stop();
      expect(store.switched, <String>['acct-2']);
      expect(store.activeId, 'acct-2');
      expect(_bidiText('Sara Khan'), findsWidgets);
      expect(notify.channels, contains('sg_account_acct_2'));
      expect(stopwatch.elapsedMilliseconds, lessThan(300));
      await tester.pumpAndSettle();
    },
  );
}
