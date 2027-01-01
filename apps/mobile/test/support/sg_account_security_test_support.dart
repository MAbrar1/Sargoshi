// @summary Test doubles and app builder for account security tests: deterministic recovery key service, stable phrase vault, account security store, recovery sign-in API, server passkey API, passkey platform and device-link service.
// SG:ACC-13 SG:ACC-20 SG:ACC-07 SG:ACC-12 SG:BKP-04 SG:STC-04 SG:STC-05 SG:STC-14 SG:SCR-008 SG:SCR-018
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_account_security.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/features/security/application/sg_account_security_providers.dart';
import 'package:sargoshi/features/signup/application/sg_signup_providers.dart';
import 'package:sargoshi/platform/sg_passkey_platform.dart';

import 'sg_app_lock_test_support.dart';
import 'sg_profile_test_support.dart';
import 'sg_signup_test_support.dart' show FakeSignupStore;
import 'sg_test_support.dart';

/// Fixed 24-word recovery phrase used by widget tests.
final List<String> testKitWords = <String>[
  for (var i = 0; i < 23; i++) 'abandon',
  'art',
];

/// Valid WebAuthn registration response JSON returned by the fake platform.
const String testRegistrationJson =
    '{"id":"cred-1","rawId":"cred-1","type":"public-key","response":{"clientDataJSON":"e30","attestationObject":"e30"}}';

/// Valid WebAuthn assertion response JSON returned by the fake platform.
const String testAssertionJson =
    '{"id":"cred-1","rawId":"cred-1","type":"public-key","response":{"clientDataJSON":"e30","authenticatorData":"e30","signature":"e30"}}';

class FakeRecoveryKeyService extends SgRecoveryKeyService {
  static const List<String> known = <String>[
    'abandon',
    'ability',
    'able',
    'about',
    'above',
    'absent',
    'absorb',
    'abstract',
    'absurd',
    'abuse',
    'access',
    'accident',
    'account',
    'accuse',
    'achieve',
    'acid',
    'acoustic',
    'acquire',
    'across',
    'act',
    'action',
    'actor',
    'actress',
    'actual',
    'art',
    'zoo',
  ];

  List<String> generated = testKitWords;
  final List<String> verifierPhrases = <String>[];
  Object? generateError;
  int generateCalls = 0;

  @override
  Future<List<String>> words() async => known;

  @override
  Future<List<String>> suggestions(String prefix, {int limit = 8}) async {
    final query = prefix.trim().toLowerCase();
    if (query.isEmpty) return const <String>[];
    return known.where((word) => word.startsWith(query)).take(limit).toList();
  }

  @override
  Future<List<String>> generateWords() async {
    generateCalls++;
    final error = generateError;
    if (error != null) throw error;
    return generated;
  }

  @override
  Future<SgRecoveryPhraseCheck> check(List<String> entered) async {
    final padded = List<String>.generate(
      sgRecoveryWordCount,
      (i) => i < entered.length ? entered[i].trim().toLowerCase() : '',
    );
    final states = padded
        .map(
          (word) => word.isEmpty
              ? SgRecoveryWordState.empty
              : known.contains(word)
              ? SgRecoveryWordState.known
              : SgRecoveryWordState.unknown,
        )
        .toList();
    final allKnown = states.every((s) => s == SgRecoveryWordState.known);
    if (!allKnown) {
      return SgRecoveryPhraseCheck(
        wordStates: states,
        checksumState: SgRecoveryChecksumState.incomplete,
      );
    }
    final valid = padded.join(' ') == testKitWords.join(' ');
    return SgRecoveryPhraseCheck(
      wordStates: states,
      checksumState: valid
          ? SgRecoveryChecksumState.valid
          : SgRecoveryChecksumState.invalid,
    );
  }

  @override
  Future<String> verifierForPhrase(String phrase) async {
    verifierPhrases.add(phrase);
    return 'verifier-${phrase.length}';
  }
}

class FakeRecoveryKeyVault implements SgRecoveryKeyVault {
  FakeRecoveryKeyVault({this.phrase});

  String? phrase;
  int saves = 0;

  @override
  Future<String?> loadPhrase() async => phrase;

  @override
  Future<void> savePhrase(String phrase, {required int nowMs}) async {
    saves++;
    this.phrase = phrase;
  }
}

class FakeAccountSecurityStore implements SgAccountSecurityStore {
  FakeAccountSecurityStore({
    this.recovery = const SgRecoveryState(),
    this.loadError,
  });

  SgRecoveryState recovery;
  Object? loadError;
  Object? saveError;
  int recoverySaves = 0;

  @override
  Future<SgRecoveryState> loadRecovery() async {
    final error = loadError;
    if (error != null) throw error;
    return recovery;
  }

  @override
  Future<void> saveRecovery(SgRecoveryState state) async {
    recoverySaves++;
    final error = saveError;
    if (error != null) throw error;
    recovery = state;
  }
}

class FakeRecoverySignInApi implements SgRecoverySignInApi {
  final List<String> registeredTokens = <String>[];
  final List<String> registeredVerifiers = <String>[];
  final List<String> identifiers = <String>[];
  final List<String> signedVerifiers = <String>[];
  String token = 'rt_recovery_token';
  Object? registerError;
  Object? signInError;
  bool closed = false;

  @override
  Future<void> registerKey({
    required String accessToken,
    required String verifier,
  }) async {
    registeredTokens.add(accessToken);
    registeredVerifiers.add(verifier);
    final error = registerError;
    if (error != null) throw error;
  }

  @override
  Future<String> signIn({
    required String identifier,
    required String verifier,
  }) async {
    identifiers.add(identifier);
    signedVerifiers.add(verifier);
    final error = signInError;
    if (error != null) throw error;
    return token;
  }

  @override
  void close() {
    closed = true;
  }
}

class FakePasskeyPlatform implements SgPasskeyPlatform {
  bool available = true;
  String? createResult = testRegistrationJson;
  final List<String?> createQueue = <String?>[];
  String? assertionResult = testAssertionJson;
  String? scanResult;
  Object? createError;
  Object? assertionError;
  Object? scanError;
  final List<String> createdRequests = <String>[];
  final List<bool> createdSecurityKey = <bool>[];
  final List<String> assertedRequests = <String>[];
  final List<bool> assertedSecurityKey = <bool>[];
  int scans = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> createCredential({
    required String requestJson,
    required bool securityKey,
  }) async {
    createdRequests.add(requestJson);
    createdSecurityKey.add(securityKey);
    final error = createError;
    if (error != null) throw error;
    return createQueue.isNotEmpty ? createQueue.removeAt(0) : createResult;
  }

  @override
  Future<String?> getAssertion({
    required String requestJson,
    required bool securityKey,
  }) async {
    assertedRequests.add(requestJson);
    assertedSecurityKey.add(securityKey);
    final error = assertionError;
    if (error != null) throw error;
    return assertionResult;
  }

  @override
  Future<String?> scanRecoveryQr() async {
    scans++;
    final error = scanError;
    if (error != null) throw error;
    return scanResult;
  }
}

class FakePasskeyApi implements SgPasskeyApi {
  FakePasskeyApi({List<SgPasskeyRecord>? records})
    : records = List<SgPasskeyRecord>.of(records ?? const <SgPasskeyRecord>[]);

  final List<SgPasskeyRecord> records;
  String signInToken = 'rt_passkey_token';
  int registrationOptionsCalls = 0;
  int testOptionsCalls = 0;
  int signInOptionsCalls = 0;
  final List<String> registeredNames = <String>[];
  final List<String> registeredKinds = <String>[];
  final List<String> registeredChallengeIds = <String>[];
  final List<Map<String, Object?>> registeredCredentials =
      <Map<String, Object?>>[];
  final List<String> removedIds = <String>[];
  final List<String?> signInUsernames = <String?>[];
  Object? listError;
  Object? registerError;
  Object? removeError;
  Object? testError;
  Object? signInError;
  String? _pendingName;
  SgPasskeyKind _pendingKind = SgPasskeyKind.passkey;
  int _challengeSerial = 0;

  @override
  Future<SgPasskeyOptions> registrationOptions({
    required String accessToken,
    required String name,
    required SgPasskeyKind kind,
  }) async {
    registrationOptionsCalls++;
    _pendingName = name;
    _pendingKind = kind;
    return SgPasskeyOptions(
      challengeId: 'reg-challenge-${++_challengeSerial}',
      options: <String, Object?>{
        'challenge': 'server-challenge',
        'rp': <String, Object?>{'id': 'sargoshi.app', 'name': 'Sargoshi'},
      },
    );
  }

  @override
  Future<SgPasskeyRecord> register({
    required String accessToken,
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    registeredNames.add(_pendingName ?? '');
    registeredKinds.add(_pendingKind.name);
    registeredChallengeIds.add(challengeId);
    registeredCredentials.add(credential);
    final error = registerError;
    if (error != null) throw error;
    final record = SgPasskeyRecord(
      id: 'pk-server-${records.length + 1}',
      name: _pendingName ?? 'Key',
      kind: _pendingKind,
      createdAtMs: 1700000000000,
    );
    records.add(record);
    return record;
  }

  @override
  Future<List<SgPasskeyRecord>> list({required String accessToken}) async {
    final error = listError;
    if (error != null) throw error;
    return List<SgPasskeyRecord>.of(records);
  }

  @override
  Future<void> remove({required String accessToken, required String id}) async {
    final error = removeError;
    if (error != null) throw error;
    removedIds.add(id);
    records.removeWhere((record) => record.id == id);
  }

  @override
  Future<SgPasskeyOptions> testOptions({
    required String accessToken,
    required String id,
  }) async {
    testOptionsCalls++;
    return SgPasskeyOptions(
      challengeId: 'test-challenge-${++_challengeSerial}',
      options: <String, Object?>{
        'challenge': 'server-test-challenge',
        'rpId': 'sargoshi.app',
        'allowCredentials': <Object?>[
          <String, Object?>{'type': 'public-key', 'id': 'cred-1'},
        ],
      },
    );
  }

  @override
  Future<SgPasskeyRecord> testVerify({
    required String accessToken,
    required String id,
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    final error = testError;
    if (error != null) throw error;
    final index = records.indexWhere((record) => record.id == id);
    if (index < 0) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.notFound);
    }
    final updated = records[index].copyWith(
      testedAtMs: 1700000000500,
      lastUsedAtMs: 1700000000500,
    );
    records[index] = updated;
    return updated;
  }

  @override
  Future<SgPasskeyOptions> signInOptions({
    String? identifier,
    String? username,
  }) async {
    signInOptionsCalls++;
    signInUsernames.add(username);
    return SgPasskeyOptions(
      challengeId: 'signin-challenge-${++_challengeSerial}',
      options: <String, Object?>{
        'challenge': 'server-signin-challenge',
        'rpId': 'sargoshi.app',
        'allowCredentials': <Object?>[
          <String, Object?>{'type': 'public-key', 'id': 'cred-1'},
        ],
      },
    );
  }

  @override
  Future<String> signInVerify({
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    final error = signInError;
    if (error != null) throw error;
    return signInToken;
  }

  @override
  void close() {}
}

class FakeDeviceLinkService implements SgDeviceLinkService {
  SgLinkOutcome outcome = const SgLinkOutcome(
    status: SgLinkStatus.approved,
    accountId: 'acct-linked',
    deviceId: 'dev-linked',
    username: 'linked_user',
    displayName: 'Linked User',
    accessToken: 'at_linked',
    refreshToken: 'rf_linked',
  );
  final List<SgLinkOutcome> pollQueue = <SgLinkOutcome>[];
  List<SgPendingApproval> approvals = <SgPendingApproval>[];
  List<SgDeviceRecord> devices = <SgDeviceRecord>[];
  final List<String> startedTokens = <String>[];
  final List<String> renamedDeviceIds = <String>[];
  final List<String> renamedNames = <String>[];
  final List<String> revokedDeviceIds = <String>[];
  final List<String> wipedDeviceIds = <String>[];
  final List<String> wipeRequestedBy = <String>[];
  SgPendingWipe? pendingWipeResult;
  bool verifyWipeCommandResult = true;
  final List<String> verifiedWipeIds = <String>[];
  final List<String> acknowledgedWipeIds = <String>[];
  final List<String> acknowledgeReceipts = <String>[];
  Object? pendingWipeError;
  Object? acknowledgeWipeError;
  Object? listError;
  Object? renameError;
  Object? revokeError;
  Object? wipeError;
  final List<String> decidedApprovalIds = <String>[];
  final List<bool> decisions = <bool>[];
  final List<String> decidedAccessTokens = <String>[];
  int pollCount = 0;
  Object? startError;
  Object? pollError;
  Object? decideError;

  @override
  Future<SgLinkSession> start({
    required String registrationToken,
    required String deviceName,
  }) async {
    startedTokens.add(registrationToken);
    final error = startError;
    if (error != null) throw error;
    return SgLinkSession(
      approvalId: 'approval-1',
      pollToken: 'poll-token-1',
      matchCode: '🍎🌙⭐🔥',
      deviceName: deviceName,
      identitySecret: Uint8List.fromList(<int>[1, 2, 3]),
      prekeySecrets: Uint8List.fromList(<int>[4, 5, 6]),
      expiresAtMs: 1700000000000,
    );
  }

  @override
  Future<SgLinkOutcome> poll(SgLinkSession session) async {
    pollCount++;
    final error = pollError;
    if (error != null) throw error;
    if (pollQueue.isNotEmpty) return pollQueue.removeAt(0);
    return outcome;
  }

  @override
  Future<SgLinkOutcome> fallback(
    SgLinkSession session, {
    required String freshRegistrationToken,
  }) => poll(session);

  @override
  Future<List<SgPendingApproval>> pendingApprovals({
    required String accessToken,
  }) async => List<SgPendingApproval>.of(approvals);

  @override
  Future<void> decide({
    required String accessToken,
    required Uint8List identitySecret,
    required String approvalId,
    required bool approve,
  }) async {
    final error = decideError;
    if (error != null) throw error;
    decidedAccessTokens.add(accessToken);
    decidedApprovalIds.add(approvalId);
    decisions.add(approve);
    approvals = approvals
        .where((approval) => approval.approvalId != approvalId)
        .toList(growable: false);
  }

  @override
  Future<List<SgDeviceRecord>> listDevices({
    required String accessToken,
  }) async {
    final error = listError;
    if (error != null) throw error;
    return List<SgDeviceRecord>.of(devices);
  }

  @override
  Future<SgDeviceRecord> renameDevice({
    required String accessToken,
    required String deviceId,
    required String name,
  }) async {
    final error = renameError;
    if (error != null) throw error;
    renamedDeviceIds.add(deviceId);
    renamedNames.add(name);
    final index = devices.indexWhere((device) => device.id == deviceId);
    if (index < 0) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.notFound);
    }
    final old = devices[index];
    final updated = SgDeviceRecord(
      id: old.id,
      name: name,
      platform: old.platform,
      appVersion: old.appVersion,
      health: old.health,
      isCurrent: old.isCurrent,
      lastActiveAtMs: old.lastActiveAtMs,
      lastIpClass: old.lastIpClass,
      locationClass: old.locationClass,
      createdAtMs: old.createdAtMs,
    );
    devices = List<SgDeviceRecord>.of(devices)..[index] = updated;
    return updated;
  }

  @override
  Future<void> revokeDevice({
    required String accessToken,
    required String deviceId,
  }) async {
    final error = revokeError;
    if (error != null) throw error;
    revokedDeviceIds.add(deviceId);
    devices = devices
        .where((device) => device.id != deviceId)
        .toList(growable: false);
  }

  @override
  Future<void> requestWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String requestedByDeviceId,
    required String deviceId,
  }) async {
    final error = wipeError;
    if (error != null) throw error;
    wipedDeviceIds.add(deviceId);
    wipeRequestedBy.add(requestedByDeviceId);
  }

  @override
  Future<SgPendingWipe?> pendingWipe({required String accessToken}) async {
    final error = pendingWipeError;
    if (error != null) throw error;
    return pendingWipeResult;
  }

  @override
  Future<bool> verifyWipeCommand({
    required String accessToken,
    required String username,
    required String targetDeviceId,
    required SgPendingWipe wipe,
  }) async {
    verifiedWipeIds.add(wipe.wipeId);
    return verifyWipeCommandResult;
  }

  @override
  Future<String> acknowledgeWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String wipeId,
    required String deviceId,
  }) async {
    final error = acknowledgeWipeError;
    if (error != null) throw error;
    acknowledgedWipeIds.add(wipeId);
    final receipt = 'receipt-$wipeId-$deviceId';
    acknowledgeReceipts.add(receipt);
    return receipt;
  }
}

/// Re-encoded registration response for fake platform queues.
String testPasskeyResponse(String id) => jsonEncode(<String, Object?>{
  'id': id,
  'rawId': id,
  'type': 'public-key',
  'response': <String, Object?>{'clientDataJSON': 'e30'},
});

List<Override> sgSecurityOverrides({
  FakeAccountSecurityStore? store,
  FakeRecoveryKeyService? service,
  FakeRecoverySignInApi? api,
  FakePasskeyPlatform? passkeyPlatform,
  FakePasskeyApi? passkeyApi,
  FakeDeviceLinkService? deviceLinkService,
  FakeRecoveryKeyVault? vault,
  FakeSignupStore? signupStore,
  FakeIdentityPlatform? identityPlatform,
  SgLocalIdentity? account,
  Future<SgLocalIdentity?> Function()? accountLoader,
  bool withAccount = true,
}) {
  return <Override>[
    sgAccountSecurityStoreProvider.overrideWithValue(
      store ?? FakeAccountSecurityStore(),
    ),
    sgRecoveryKeyServiceProvider.overrideWithValue(
      service ?? FakeRecoveryKeyService(),
    ),
    sgRecoverySignInApiProvider.overrideWithValue(
      api ?? FakeRecoverySignInApi(),
    ),
    sgPasskeyPlatformProvider.overrideWithValue(
      passkeyPlatform ?? FakePasskeyPlatform(),
    ),
    sgPasskeyApiProvider.overrideWithValue(passkeyApi ?? FakePasskeyApi()),
    sgDeviceLinkServiceProvider.overrideWithValue(
      deviceLinkService ?? FakeDeviceLinkService(),
    ),
    if (vault != null) sgRecoveryKeyVaultProvider.overrideWithValue(vault),
    if (signupStore != null)
      sgSignupStoreProvider.overrideWithValue(signupStore),
    sgIdentityPlatformProvider.overrideWithValue(
      identityPlatform ?? FakeIdentityPlatform(),
    ),
    sgLocalAccountProvider.overrideWith(
      (ref) => accountLoader == null
          ? Future<SgLocalIdentity?>.value(
              withAccount ? (account ?? testIdentity()) : null,
            )
          : accountLoader(),
    ),
  ];
}

Widget sgSecurityTestApp({
  required Widget home,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
  String themeId = 'dusk',
  List<Override> overrides = const <Override>[],
  List<RouteSettings>? pushedRoutes,
  Map<String, WidgetBuilder>? routes,
  FakeAppLockPlatform? appLockPlatform,
  RecordingPlatformBridge? bridge,
}) {
  return sgLockTestApp(
    home: home,
    locale: locale,
    textScaler: textScaler,
    themeId: themeId,
    overrides: overrides,
    pushedRoutes: pushedRoutes,
    routes: routes,
    appLockPlatform: appLockPlatform,
    bridge: bridge,
  );
}
