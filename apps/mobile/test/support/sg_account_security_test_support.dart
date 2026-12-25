// @summary Test doubles and app builder for account security tests: deterministic recovery key service, account security store, recovery sign-in API and passkey platform.
// SG:ACC-13 SG:ACC-20 SG:ACC-07 SG:STC-04 SG:STC-05 SG:STC-14 SG:SCR-008 SG:SCR-018
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_account_security.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/features/security/application/sg_account_security_providers.dart';
import 'package:sargoshi/platform/sg_passkey_platform.dart';

import 'sg_app_lock_test_support.dart';
import 'sg_profile_test_support.dart';

/// Fixed 24-word recovery phrase used by widget tests.
final List<String> testKitWords = <String>[
  for (var i = 0; i < 23; i++) 'abandon',
  'art',
];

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

class FakeAccountSecurityStore implements SgAccountSecurityStore {
  FakeAccountSecurityStore({
    this.recovery = const SgRecoveryState(),
    this.loadError,
    List<SgPasskeyRecord>? records,
  }) : records = records ?? <SgPasskeyRecord>[];

  SgRecoveryState recovery;
  List<SgPasskeyRecord> records;
  Object? loadError;
  Object? saveError;
  int recoverySaves = 0;
  int passkeySaves = 0;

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

  @override
  Future<List<SgPasskeyRecord>> loadPasskeys() async {
    final error = loadError;
    if (error != null) throw error;
    return records;
  }

  @override
  Future<void> savePasskeys(List<SgPasskeyRecord> next) async {
    passkeySaves++;
    final error = saveError;
    if (error != null) throw error;
    records = next;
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
  String? createResult = 'pk-1';
  final List<String?> createQueue = <String?>[];
  String? assertionResult = 'assertion-ok';
  String? scanResult;
  Object? createError;
  Object? assertionError;
  Object? scanError;
  final List<String> createdNames = <String>[];
  final List<bool> createdSecurityKey = <bool>[];
  final List<String> assertedIds = <String>[];
  final List<bool> assertedSecurityKey = <bool>[];
  int scans = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> createCredential({
    required String name,
    required bool securityKey,
    required String userId,
  }) async {
    createdNames.add(name);
    createdSecurityKey.add(securityKey);
    final error = createError;
    if (error != null) throw error;
    return createQueue.isNotEmpty ? createQueue.removeAt(0) : createResult;
  }

  @override
  Future<String?> getAssertion({
    required String credentialId,
    required bool securityKey,
  }) async {
    assertedIds.add(credentialId);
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

List<Override> sgSecurityOverrides({
  FakeAccountSecurityStore? store,
  FakeRecoveryKeyService? service,
  FakeRecoverySignInApi? api,
  FakePasskeyPlatform? passkeyPlatform,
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
}) {
  return sgLockTestApp(
    home: home,
    locale: locale,
    textScaler: textScaler,
    themeId: themeId,
    overrides: overrides,
    pushedRoutes: pushedRoutes,
  );
}
