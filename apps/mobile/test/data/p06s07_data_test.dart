// @summary Data tests for P06-S07: multi-account store, encrypted contact notes sync, STC-11/STA-07 metadata, remote wipe applier and local data wipe.
// SG:ACC-16 SG:ACC-08 SG:ACC-11 SG:STC-11 SG:STA-07 SG:ALR-20 SG:SCR-019
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_accounts_store.dart';
import 'package:sargoshi/data/sg_contact_notes_sync.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_remote_wipe.dart';
import 'package:sargoshi/data/sg_remote_wipe_setting.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/platform/sg_wipe_keys.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_contacts_test_support.dart';
import '../support/sg_test_support.dart';

class _FakeAccountsStore implements SgAccountsStore {
  bool cleared = false;
  final List<String> lockUpdates = <String>[];

  @override
  Future<List<SgLocalIdentity>> loadAccounts() async =>
      const <SgLocalIdentity>[];

  @override
  Future<void> switchAccount(String accountId) async {}

  @override
  Future<void> updateActiveLockSettings({
    required String lockMode,
    required String lockAfter,
  }) async {
    lockUpdates.add('$lockMode|$lockAfter');
  }

  @override
  Future<void> clearForWipe() async {
    cleared = true;
  }
}

class _FakeWipeKeys implements SgWipeKeys {
  bool cleared = false;

  @override
  Future<void> clearLocalKeys() async {
    cleared = true;
  }
}

class _FakeNotesApi implements SgContactNotesBackupApi {
  final Map<String, List<int>> blobs = <String, List<int>>{};

  @override
  Future<void> put({
    required String accessToken,
    required String blobId,
    required List<int> bytes,
  }) async {
    blobs[blobId] = List<int>.of(bytes);
  }

  @override
  Future<List<int>?> get({
    required String accessToken,
    required String blobId,
  }) async {
    final stored = blobs[blobId];
    return stored == null ? null : List<int>.of(stored);
  }

  @override
  void close() {}
}

Uint8List _secret() => Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6, 7, 8]);

SgLocalIdentity _identity({
  required String accountId,
  required String username,
  required String displayName,
}) => SgLocalIdentity(
  username: username,
  displayName: displayName,
  accountId: accountId,
  deviceId: 'dev-$accountId',
  accessToken: 'at-$accountId',
  refreshToken: 'rf-$accountId',
  identitySecret: _secret(),
);

void main() {
  test('STA-07 and STC-11 metadata match settings.csv', () async {
    expect(SgContactNotesSetting.id, 'STA-07');
    expect(SgContactNotesSetting.scope, 'P');
    expect(SgContactNotesSetting.featureId, 'ACC-11');
    expect(SgContactNotesSetting.settingText, 'Contact nickname and private note');
    expect(SgContactNotesSetting.optionsText, 'Text');
    expect(SgContactNotesSetting.defaultValueText, 'Empty');

    expect(SgRemoteWipeSetting.id, 'STC-11');
    expect(SgRemoteWipeSetting.scope, 'G');
    expect(SgRemoteWipeSetting.featureId, 'ACC-16');
    expect(SgRemoteWipeSetting.settingText, 'Remote wipe on sign-out');
    expect(SgRemoteWipeSetting.optionsText, 'Ask, Always, Never');
    expect(SgRemoteWipeSetting.defaultValueText, 'Ask');
    expect(SgRemoteWipeSetting.defaultValue, SgRemoteWipeOnSignOut.ask);

    final bridge = RecordingPlatformBridge();
    expect(await sgReadRemoteWipeSetting(bridge), SgRemoteWipeOnSignOut.ask);
    await sgWriteRemoteWipeSetting(bridge, SgRemoteWipeOnSignOut.always);
    expect(bridge.writes[SgSettingKeys.remoteWipeOnSignOut], 'always');
    expect(
      await sgReadRemoteWipeSetting(bridge),
      SgRemoteWipeOnSignOut.always,
    );
    bridge.settings[SgSettingKeys.remoteWipeOnSignOut] = 'broken';
    expect(await sgReadRemoteWipeSetting(bridge), SgRemoteWipeOnSignOut.ask);
  });

  test('ACC-11 STA-07 nickname and note search in saved contacts', () {
    const contacts = <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
        nickname: 'Bestie',
        privateNote: 'Likes tea',
      ),
      SgContact(
        username: 'ali_123',
        displayName: 'Ali Raza',
        source: 'link',
        addedAtMs: 2,
      ),
    ];
    expect(contacts.first.listLabel, 'Bestie');
    expect(contacts.last.listLabel, 'Ali Raza');
    expect(sgFilterContacts(contacts, 'best').single.username, 'sara_k');
    expect(sgFilterContacts(contacts, 'tea').single.username, 'sara_k');
    expect(sgFilterContacts(contacts, 'raz').single.username, 'ali_123');
    expect(sgFilterContacts(contacts, '').length, 2);
    expect(sgFilterContacts(contacts, 'zzz'), isEmpty);
  });

  test('ACC-16 remote wipe applies after undo window with signed receipt', () async {
    final service = FakeDeviceLinkService()
      ..pendingWipeResult = const SgPendingWipe(
        wipeId: 'wipe-1',
        requestedByDeviceId: 'dev-trusted',
        requestedAtMs: 1,
        undoUntilMs: 2,
        undoExpired: false,
        signature: 'sig',
      );
    final accounts = _FakeAccountsStore();
    final keys = _FakeWipeKeys();
    final bridge = RecordingPlatformBridge();
    final applier = RuntimeSgRemoteWipeApplier(
      deviceLinkService: service,
      accountsStore: accounts,
      bridge: bridge,
      wipeKeys: keys,
    );
    final account = _identity(
      accountId: 'acct-target',
      username: 'target',
      displayName: 'Target',
    );

    expect(await applier.applyIfPending(account), isFalse);
    expect(service.acknowledgedWipeIds, isEmpty);
    expect(accounts.cleared, isFalse);

    service.pendingWipeResult = const SgPendingWipe(
      wipeId: 'wipe-1',
      requestedByDeviceId: 'dev-trusted',
      requestedAtMs: 1,
      undoUntilMs: 2,
      undoExpired: true,
      signature: 'sig',
    );
    expect(await applier.applyIfPending(account), isTrue);
    expect(service.verifiedWipeIds, <String>['wipe-1']);
    expect(service.acknowledgedWipeIds, <String>['wipe-1']);
    expect(service.acknowledgeReceipts.single, contains('wipe-1'));
    expect(accounts.cleared, isTrue);
    expect(keys.cleared, isTrue);
    expect(bridge.settings[SgSettingKeys.wipedNotice], 'pending');
    expect(bridge.settings[SgSettingKeys.pendingInvite], 'none');
  });

  test('ACC-16 remote wipe still clears data when the receipt fails', () async {
    final service = FakeDeviceLinkService()
      ..acknowledgeWipeError = StateError('offline')
      ..pendingWipeResult = const SgPendingWipe(
        wipeId: 'wipe-2',
        requestedByDeviceId: 'dev-trusted',
        requestedAtMs: 1,
        undoUntilMs: 2,
        undoExpired: true,
        signature: 'sig',
      );
    final accounts = _FakeAccountsStore();
    final keys = _FakeWipeKeys();
    final bridge = RecordingPlatformBridge();
    final applier = RuntimeSgRemoteWipeApplier(
      deviceLinkService: service,
      accountsStore: accounts,
      bridge: bridge,
      wipeKeys: keys,
    );
    expect(
      await applier.applyIfPending(
        _identity(accountId: 'acct-target', username: 'target', displayName: 'T'),
      ),
      isTrue,
    );
    expect(accounts.cleared, isTrue);
    expect(keys.cleared, isTrue);
    expect(bridge.settings[SgSettingKeys.wipedNotice], 'pending');
    expect(bridge.settings[SgSettingKeys.pendingInvite], 'none');
  });

  test('ACC-16 remote wipe does not ack or clear when signature fails', () async {
    final service = FakeDeviceLinkService()
      ..verifyWipeCommandResult = false
      ..pendingWipeResult = const SgPendingWipe(
        wipeId: 'wipe-1',
        requestedByDeviceId: 'dev-other',
        requestedAtMs: 1,
        undoUntilMs: 2,
        undoExpired: true,
        signature: 'forged',
      );
    final accounts = _FakeAccountsStore();
    final keys = _FakeWipeKeys();
    final bridge = RecordingPlatformBridge();
    final applier = RuntimeSgRemoteWipeApplier(
      deviceLinkService: service,
      accountsStore: accounts,
      bridge: bridge,
      wipeKeys: keys,
    );
    await expectLater(
      applier.applyIfPending(
        _identity(accountId: 'acct-target', username: 'target', displayName: 'T'),
      ),
      throwsA(isA<SgDeviceLinkException>()),
    );
    expect(service.verifiedWipeIds, <String>['wipe-1']);
    expect(service.acknowledgedWipeIds, isEmpty);
    expect(accounts.cleared, isFalse);
    expect(keys.cleared, isFalse);
    expect(bridge.settings[SgSettingKeys.wipedNotice], isNull);
  });

  test('ACC-11 encrypted notes sync merges between two own devices', () async {
    final api = _FakeNotesApi();
    final sealCalls = <String>[];
    Future<Uint8List> seal(String phrase, List<int> payload) async {
      sealCalls.add(phrase);
      return Uint8List.fromList(
        payload.map((byte) => byte ^ 0x5a).toList(growable: false),
      );
    }

    Future<Uint8List> open(String phrase, Uint8List archive) async =>
        Uint8List.fromList(
          archive.map((byte) => byte ^ 0x5a).toList(growable: false),
        );

    final phone = FakeContactsStore(const <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
      ),
    ]);
    final tablet = FakeContactsStore(const <SgContact>[
      SgContact(
        username: 'sara_k',
        displayName: 'Sara Khan',
        source: 'text',
        addedAtMs: 1,
      ),
    ]);
    await phone.updateNotes(
      username: 'sara_k',
      nickname: 'Bestie',
      privateNote: 'Likes tea',
      nowMs: 10,
    );

    final phoneSync = SgContactNotesSync(
      store: phone,
      api: api,
      seal: seal,
      open: open,
    );
    await phoneSync.sync(accessToken: 'at', phrase: 'test phrase');

    final archive = api.blobs[sgContactNotesBlobId]!;
    final archiveText = latin1.decode(archive);
    expect(archiveText.contains('sara_k'), isFalse);
    expect(archiveText.contains('Likes tea'), isFalse);

    final tabletSync = SgContactNotesSync(
      store: tablet,
      api: api,
      seal: seal,
      open: open,
    );
    expect(await tabletSync.sync(accessToken: 'at', phrase: 'test phrase'), 1);
    final merged = tablet.contacts.single;
    expect(merged.nickname, 'Bestie');
    expect(merged.privateNote, 'Likes tea');
    expect(sealCalls, <String>['test phrase', 'test phrase']);

    // A newer local edit wins, and clearing a note propagates to the other device.
    await tablet.updateNotes(
      username: 'sara_k',
      nickname: 'Bestie',
      privateNote: null,
      nowMs: 50,
    );
    expect(await tabletSync.sync(accessToken: 'at', phrase: 'test phrase'), 0);
    expect(await phoneSync.sync(accessToken: 'at', phrase: 'test phrase'), 1);
    expect(phone.contacts.single.privateNote, isNull);
    expect(phone.contacts.single.nickname, 'Bestie');
  });

  test('ACC-08 ACC-11 ACC-16 encrypted database stores accounts, notes and wipe', () async {
    final dir = Directory.systemTemp.createTempSync('sg_p06s07_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    addTearDown(() async {
      await runtime.dispose();
    });
    final db = await runtime.database();
    await db.saveLocalAccount(
      username: 'ali_123',
      displayName: 'Ali Raza',
      accountId: 'acct-1',
      deviceId: 'dev-1',
      identitySecret: _secret(),
      prekeySecrets: _secret(),
      accessToken: 'at-1',
      refreshToken: 'rf-1',
      nowMs: 1,
    );
    await db.saveLocalAccount(
      username: 'sara_k',
      displayName: 'Sara Khan',
      accountId: 'acct-2',
      deviceId: 'dev-2',
      identitySecret: _secret(),
      prekeySecrets: _secret(),
      accessToken: 'at-2',
      refreshToken: 'rf-2',
      nowMs: 2,
    );
    final accounts = await db.listLocalAccounts();
    expect(accounts.length, 2);
    expect(accounts.first.colorRing, 'dawn');
    expect(accounts.last.colorRing, 'ember');
    expect(accounts.last.active, isTrue);
    expect((await db.localAccount())!.accountId, 'acct-2');

    await db.setActiveLocalAccount(accounts.first.id);
    expect((await db.localAccount())!.accountId, 'acct-1');
    await db.updateActiveAccountLockSettings(
      lockMode: 'pin',
      lockAfter: '5m',
    );
    final first = (await db.listLocalAccounts()).first;
    expect(first.lockMode, 'pin');
    expect(first.lockAfter, '5m');
    expect((await db.listLocalAccounts()).last.lockMode, 'off');

    await db.upsertContact(
      username: 'sara_k',
      displayName: 'Sara Khan',
      source: 'text',
      nowMs: 3,
    );
    await db.updateContactNotes(
      username: 'sara_k',
      nickname: 'Bestie',
      privateNote: 'Likes tea',
      nowMs: 4,
    );
    var contacts = await db.listContacts();
    expect(contacts.single.nickname, 'Bestie');
    expect(contacts.single.privateNote, 'Likes tea');
    expect(contacts.single.notesUpdatedAtMs, 4);
    // Re-adding keeps local notes.
    await db.upsertContact(
      username: 'sara_k',
      displayName: 'Sara K.',
      source: 'qr',
      nowMs: 4,
    );
    contacts = await db.listContacts();
    expect(contacts.single.displayName, 'Sara K.');
    expect(contacts.single.nickname, 'Bestie');

    final snapshot = File('${runtime.snapshotDirectory.path}/old-snapshot.db')
      ..writeAsStringSync('old');
    final quarantine = File('${dir.path}/$sgDatabaseFileName.corrupt-old')
      ..writeAsStringSync('bad');
    await runtime.wipeLocalData();
    expect(snapshot.existsSync(), isFalse);
    expect(quarantine.existsSync(), isFalse);
    expect(await db.localAccount(), isNull);
    expect(await db.listLocalAccounts(), isEmpty);
    expect(await db.listContacts(), isEmpty);
    expect(await db.profile(), isNull);
    expect(await db.recoveryPhrase(), isNull);
  });

  test('SCR-019 account store switches active row and clears local data', () async {
    final store = _FakeAccountsStore();
    expect(await store.loadAccounts(), isEmpty);
    await store.switchAccount('acct-1');
    await store.updateActiveLockSettings(lockMode: 'off', lockAfter: '1m');
    expect(store.lockUpdates, <String>['off|1m']);
    await store.clearForWipe();
    expect(store.cleared, isTrue);
  });
}
