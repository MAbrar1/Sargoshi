// @summary Account security ACC-13, ACC-20, ACC-07 and settings STC-05: recovery-key phrase checks, stable phrase vault, backup archive sealing, passkey records, server-verified passkey gateway client and real gateway recovery sign-in.
// SG:ACC-13 — recovery key phrase generation, word autocomplete, per-word checksum feedback, kit QR payload and sign-in instead of a code.
// SG:ACC-07 — passkey records with names and last use.
// SG:ACC-20 — security key records with names, test time and last use.
// SG:STC-05 — Sign in with recovery key Allow or Disallow, default Allow, scope G.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../platform/sg_crypto_bridge.dart';
import '../platform/sg_platform_bridge.dart';
import 'sg_app_lock.dart' show sgAppLockKdfBlob, sgBytesToHex;
import 'sg_database_runtime.dart';
import 'sg_signup_api.dart' show SgSignupConfig;

/// Number of words in a recovery key.
const int sgRecoveryWordCount = 24;

/// STC-04 metadata from docs/spec-data/settings.csv.
abstract final class SgPasskeySetting {
  static const String id = 'STC-04';
  static const String labelKey = 'passkeysTitle';
  static const String scope = 'G';
  static const String featureId = 'ACC-07';
  static const String settingText = 'Passkey';
  static const String optionsText = 'Add, remove';
  static const String defaultValueText = 'None';
  static const List<String> options = <String>['add', 'remove'];
}

/// STC-05 metadata from docs/spec-data/settings.csv.
abstract final class SgRecoverySignInSetting {
  static const String id = 'STC-05';
  static const String labelKey = 'recoverySignInSetting';
  static const String scope = 'G';
  static const String featureId = 'ACC-13';
  static const String settingText = 'Sign in with recovery key';
  static const String optionsText = 'Allow, Disallow';
  static const String defaultValueText = 'Allow';
  static const List<String> options = <String>['allow', 'disallow'];
}

/// STC-14 metadata from docs/spec-data/settings.csv.
abstract final class SgSecurityKeysSetting {
  static const String id = 'STC-14';
  static const String labelKey = 'passkeysTitle';
  static const String scope = 'G';
  static const String featureId = 'ACC-20';
  static const String settingText = 'Several passkeys and security keys';
  static const String optionsText = 'Add, remove';
  static const String defaultValueText = 'None';
  static const List<String> options = <String>['add', 'remove'];
}

/// Kind of stored account credential.
enum SgPasskeyKind { passkey, securityKey }

/// Stored passkey or security key metadata. No key material is kept here.
class SgPasskeyRecord {
  const SgPasskeyRecord({
    required this.id,
    required this.name,
    required this.kind,
    required this.createdAtMs,
    this.lastUsedAtMs,
    this.testedAtMs,
  });

  final String id;
  final String name;
  final SgPasskeyKind kind;
  final int createdAtMs;
  final int? lastUsedAtMs;
  final int? testedAtMs;

  SgPasskeyRecord copyWith({int? lastUsedAtMs, int? testedAtMs}) =>
      SgPasskeyRecord(
        id: id,
        name: name,
        kind: kind,
        createdAtMs: createdAtMs,
        lastUsedAtMs: lastUsedAtMs ?? this.lastUsedAtMs,
        testedAtMs: testedAtMs ?? this.testedAtMs,
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'kind': kind.name,
    'createdAtMs': createdAtMs,
    'lastUsedAtMs': lastUsedAtMs,
    'testedAtMs': testedAtMs,
  };

  static SgPasskeyKind _serverKind(Object? raw) =>
      raw == 'security_key' ? SgPasskeyKind.securityKey : SgPasskeyKind.passkey;

  /// Parses one record returned by the gateway passkey endpoints.
  /// SG:ACC-07 SG:ACC-20
  static SgPasskeyRecord fromServerJson(Map<String, Object?> json) {
    final id = json['id'];
    final name = json['name'];
    final createdAtMs = json['created_at_ms'];
    if (id is! String || id.isEmpty || name is! String || createdAtMs is! int) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return SgPasskeyRecord(
      id: id,
      name: name,
      kind: _serverKind(json['kind']),
      createdAtMs: createdAtMs,
      lastUsedAtMs: json['last_used_at_ms'] is int
          ? json['last_used_at_ms'] as int
          : null,
      testedAtMs: json['tested_at_ms'] is int
          ? json['tested_at_ms'] as int
          : null,
    );
  }

  static SgPasskeyRecord fromJson(Map<String, Object?> json) => SgPasskeyRecord(
    id: json['id']! as String,
    name: json['name']! as String,
    kind: SgPasskeyKind.values.firstWhere(
      (kind) => kind.name == json['kind'],
      orElse: () => SgPasskeyKind.passkey,
    ),
    createdAtMs: json['createdAtMs']! as int,
    lastUsedAtMs: json['lastUsedAtMs'] as int?,
    testedAtMs: json['testedAtMs'] as int?,
  );
}

/// Recovery Kit progress and the STC-05 preference.
class SgRecoveryState {
  const SgRecoveryState({
    this.kitSavedAtMs,
    this.quizPassedAtMs,
    this.signInAllowed = true,
  });

  final int? kitSavedAtMs;
  final int? quizPassedAtMs;
  final bool signInAllowed;

  SgRecoveryState copyWith({
    int? kitSavedAtMs,
    int? quizPassedAtMs,
    bool? signInAllowed,
  }) => SgRecoveryState(
    kitSavedAtMs: kitSavedAtMs ?? this.kitSavedAtMs,
    quizPassedAtMs: quizPassedAtMs ?? this.quizPassedAtMs,
    signInAllowed: signInAllowed ?? this.signInAllowed,
  );
}

abstract interface class SgAccountSecurityStore {
  Future<SgRecoveryState> loadRecovery();

  Future<void> saveRecovery(SgRecoveryState state);

  Future<List<SgPasskeyRecord>> loadPasskeys();

  Future<void> savePasskeys(List<SgPasskeyRecord> records);
}

/// Persists non-secret security metadata through the platform bridge.
class BridgeSgAccountSecurityStore implements SgAccountSecurityStore {
  const BridgeSgAccountSecurityStore(this.bridge);

  final SgPlatformBridge bridge;

  @override
  Future<SgRecoveryState> loadRecovery() async {
    int? parseMs(String? raw) {
      final value = int.tryParse(raw ?? '');
      return value == null || value <= 0 ? null : value;
    }

    final saved = await bridge.readSetting(SgSettingKeys.recoveryKitSavedAtMs);
    final quiz = await bridge.readSetting(SgSettingKeys.recoveryQuizPassedAtMs);
    final allowed = await bridge.readSetting(
      SgSettingKeys.recoverySignInAllowed,
    );
    return SgRecoveryState(
      kitSavedAtMs: parseMs(saved),
      quizPassedAtMs: parseMs(quiz),
      signInAllowed: allowed == null || allowed == 'allow',
    );
  }

  @override
  Future<void> saveRecovery(SgRecoveryState state) async {
    await bridge.writeSetting(
      SgSettingKeys.recoveryKitSavedAtMs,
      '${state.kitSavedAtMs ?? 0}',
    );
    await bridge.writeSetting(
      SgSettingKeys.recoveryQuizPassedAtMs,
      '${state.quizPassedAtMs ?? 0}',
    );
    await bridge.writeSetting(
      SgSettingKeys.recoverySignInAllowed,
      state.signInAllowed ? 'allow' : 'disallow',
    );
  }

  @override
  Future<List<SgPasskeyRecord>> loadPasskeys() async {
    final raw = await bridge.readSetting(SgSettingKeys.passkeyRecords);
    if (raw == null || raw.isEmpty) return const <SgPasskeyRecord>[];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const <SgPasskeyRecord>[];
    return decoded
        .whereType<Map>()
        .map((item) => SgPasskeyRecord.fromJson(item.cast<String, Object?>()))
        .toList(growable: false);
  }

  @override
  Future<void> savePasskeys(List<SgPasskeyRecord> records) async {
    await bridge.writeSetting(
      SgSettingKeys.passkeyRecords,
      jsonEncode(records.map((record) => record.toJson()).toList()),
    );
  }
}

enum SgRecoveryWordState { empty, known, unknown }

enum SgRecoveryChecksumState { incomplete, valid, invalid }

/// Per-word and whole-phrase feedback for the recovery key input.
class SgRecoveryPhraseCheck {
  const SgRecoveryPhraseCheck({
    required this.wordStates,
    required this.checksumState,
  });

  final List<SgRecoveryWordState> wordStates;
  final SgRecoveryChecksumState checksumState;

  bool get isValid =>
      checksumState == SgRecoveryChecksumState.valid &&
      wordStates.every((state) => state == SgRecoveryWordState.known);

  int? get firstUnknownIndex {
    final index = wordStates.indexOf(SgRecoveryWordState.unknown);
    return index < 0 ? null : index;
  }
}

/// Recovery key rules backed by the Rust core BIP-39 primitives.
class SgRecoveryKeyService {
  SgRecoveryKeyService({SgCryptoBridge? crypto})
    : _crypto = crypto ?? const SgCryptoBridge();

  final SgCryptoBridge _crypto;
  List<String>? _wordList;
  Map<String, int>? _wordIndex;

  Future<List<String>> words() async {
    final cached = _wordList;
    if (cached != null) return cached;
    final loaded = await _crypto.backupWordList();
    _wordList = loaded;
    _wordIndex = <String, int>{
      for (var i = 0; i < loaded.length; i++) loaded[i]: i,
    };
    return loaded;
  }

  Future<bool> isKnownWord(String word) async {
    await words();
    return _wordIndex!.containsKey(word.trim().toLowerCase());
  }

  Future<List<String>> suggestions(String prefix, {int limit = 8}) async {
    await words();
    final query = prefix.trim().toLowerCase();
    if (query.isEmpty) return const <String>[];
    return _wordList!
        .where((word) => word.startsWith(query))
        .take(limit)
        .toList(growable: false);
  }

  Future<String> generatePhrase() => _crypto.backupPhraseGenerate();

  Future<List<String>> generateWords() async {
    final phrase = await generatePhrase();
    return phrase.split(' ').where((word) => word.isNotEmpty).toList();
  }

  Future<SgRecoveryPhraseCheck> check(List<String> entered) async {
    await words();
    final padded = List<String>.generate(
      sgRecoveryWordCount,
      (index) =>
          index < entered.length ? entered[index].trim().toLowerCase() : '',
    );
    final states = <SgRecoveryWordState>[];
    for (final word in padded) {
      if (word.isEmpty) {
        states.add(SgRecoveryWordState.empty);
      } else if (_wordIndex!.containsKey(word)) {
        states.add(SgRecoveryWordState.known);
      } else {
        states.add(SgRecoveryWordState.unknown);
      }
    }
    final allKnown = states.every(
      (state) => state == SgRecoveryWordState.known,
    );
    if (!allKnown) {
      return SgRecoveryPhraseCheck(
        wordStates: states,
        checksumState: SgRecoveryChecksumState.incomplete,
      );
    }
    try {
      await deriveBackupKey(padded.join(' '));
      return SgRecoveryPhraseCheck(
        wordStates: states,
        checksumState: SgRecoveryChecksumState.valid,
      );
    } on Object {
      return SgRecoveryPhraseCheck(
        wordStates: states,
        checksumState: SgRecoveryChecksumState.invalid,
      );
    }
  }

  Future<Uint8List> deriveBackupKey(String phrase) =>
      _crypto.backupKeyFromPhrase(phrase);

  /// Seals [payload] into an encrypted backup archive under the backup key
  /// derived from the recovery [phrase].
  /// SG:BKP-04 SG:ENG-32
  Future<Uint8List> sealArchive({
    required String phrase,
    required List<int> payload,
    int counter = 1,
  }) async {
    final key = await deriveBackupKey(phrase);
    return _crypto.backupArchiveCreate(
      key: key,
      counter: counter,
      payload: Uint8List.fromList(payload),
    );
  }

  /// Restores an encrypted backup archive with the backup key derived from the
  /// recovery [phrase].
  /// SG:BKP-04 SG:ENG-32
  Future<Uint8List> openArchive({
    required String phrase,
    required Uint8List archive,
  }) async {
    final key = await deriveBackupKey(phrase);
    return _crypto.backupArchiveRestore(key: key, archive: archive);
  }

  /// Argon2id verifier sent to the gateway for recovery sign-in. The phrase and
  /// backup key never leave the device.
  Future<String> verifierForPhrase(String phrase) async {
    final blob = sgAppLockKdfBlob(
      Uint8List.fromList(utf8.encode('sargoshi-rec-key')),
    );
    final verifier = await _crypto.vaultKeyDerive(
      pin: Uint8List.fromList(utf8.encode(phrase)),
      blob: blob,
    );
    return sgBytesToHex(verifier);
  }

  /// QR payload printed in the Recovery Kit; contains the words only.
  String kitQrPayload(List<String> words) =>
      'sargoshi://recovery/v1?phrase=${words.join('-')}';

  /// Reads a Recovery Kit QR payload and returns the 24 words or null.
  List<String>? parseKitQr(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'sargoshi' || uri.host != 'recovery') {
      return null;
    }
    final phrase = uri.queryParameters['phrase'];
    if (phrase == null || phrase.isEmpty) return null;
    final words = phrase
        .toLowerCase()
        .split('-')
        .where((word) => word.isNotEmpty)
        .toList(growable: false);
    return words.length == sgRecoveryWordCount ? words : null;
  }

  /// Three random word positions for the Recovery Kit quiz.
  List<int> quizPositions(Random random) {
    final pool = List<int>.generate(sgRecoveryWordCount, (index) => index)
      ..shuffle(random);
    return pool.take(3).toList()..sort();
  }

  bool quizMatches(
    List<int> positions,
    List<String> words,
    Map<int, String> answers,
  ) => positions.every(
    (position) =>
        answers[position]?.trim().toLowerCase() ==
        words[position].toLowerCase(),
  );
}

enum SgRecoveryAuthErrorKind {
  offline,
  rateLimited,
  invalidKey,
  invalidIdentifier,
  permissionDenied,
  server,
  invalidResponse,
}

class SgRecoveryAuthException implements Exception {
  const SgRecoveryAuthException(this.kind, {this.retryAfterSeconds});

  final SgRecoveryAuthErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgRecoveryAuthException(${kind.name})';
}

abstract interface class SgRecoverySignInApi {
  Future<void> registerKey({
    required String accessToken,
    required String verifier,
  });

  Future<String> signIn({required String identifier, required String verifier});

  void close();
}

/// Real gateway client for `PUT /v1/accounts/recovery-key` and
/// `POST /v1/auth/recovery`.
class SgGatewayRecoverySignInApi implements SgRecoverySignInApi {
  SgGatewayRecoverySignInApi({
    Uri? baseUri,
    this.timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _baseUri = baseUri ?? Uri.parse(SgSignupConfig.gatewayBaseUrl),
       _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
  }

  final Uri _baseUri;
  final Duration timeout;
  final HttpClient _client;

  @override
  Future<void> registerKey({
    required String accessToken,
    required String verifier,
  }) async {
    await _request(
      'PUT',
      '/v1/accounts/recovery-key',
      token: accessToken,
      body: <String, Object?>{'verifier': verifier},
    );
  }

  @override
  Future<String> signIn({
    required String identifier,
    required String verifier,
  }) async {
    final json = await _request(
      'POST',
      '/v1/auth/recovery',
      body: <String, Object?>{'identifier': identifier, 'verifier': verifier},
    );
    final token = json?['registration_token'];
    if (token is! String || token.isEmpty) {
      throw const SgRecoveryAuthException(
        SgRecoveryAuthErrorKind.invalidResponse,
      );
    }
    return token;
  }

  Future<Map<String, Object?>?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      Map<String, Object?>? decoded;
      if (text.isNotEmpty) {
        try {
          final raw = jsonDecode(text);
          if (raw is Map) decoded = raw.cast<String, Object?>();
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      final code = decoded?['error'] is String
          ? decoded!['error'] as String
          : null;
      final retry = int.tryParse(
        response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
      );
      if (response.statusCode == 429) {
        throw SgRecoveryAuthException(
          SgRecoveryAuthErrorKind.rateLimited,
          retryAfterSeconds: retry,
        );
      }
      if (response.statusCode == 401) {
        throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.invalidKey);
      }
      if (response.statusCode == 403) {
        throw const SgRecoveryAuthException(
          SgRecoveryAuthErrorKind.permissionDenied,
        );
      }
      if (response.statusCode == 400) {
        throw const SgRecoveryAuthException(
          SgRecoveryAuthErrorKind.invalidIdentifier,
        );
      }
      if (code == 'invalid_key') {
        throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.invalidKey);
      }
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.server);
    } on SgRecoveryAuthException {
      rethrow;
    } on TimeoutException {
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.offline);
    } on SocketException {
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.offline);
    } on HandshakeException {
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.offline);
    } on HttpException {
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.offline);
    } on OSError {
      throw const SgRecoveryAuthException(SgRecoveryAuthErrorKind.offline);
    } on FormatException {
      throw const SgRecoveryAuthException(
        SgRecoveryAuthErrorKind.invalidResponse,
      );
    }
  }

  @override
  void close() {
    _client.close(force: true);
  }
}


/// Stable storage for the recovery phrase inside SQLCipher so the Recovery Kit
/// words do not rotate on each visit.
/// SG:BKP-04 SG:ENG-32
abstract interface class SgRecoveryKeyVault {
  Future<String?> loadPhrase();

  Future<void> savePhrase(String phrase, {required int nowMs});
}

class RuntimeSgRecoveryKeyVault implements SgRecoveryKeyVault {
  RuntimeSgRecoveryKeyVault(this.runtime);

  final SgDatabaseRuntime runtime;

  @override
  Future<String?> loadPhrase() async {
    final db = await runtime.database();
    return db.recoveryPhrase();
  }

  @override
  Future<void> savePhrase(String phrase, {required int nowMs}) async {
    final db = await runtime.database();
    await db.saveRecoveryPhrase(phrase: phrase, nowMs: nowMs);
  }
}

enum SgPasskeyErrorKind {
  offline,
  rateLimited,
  unauthorized,
  conflict,
  notFound,
  rejected,
  permissionDenied,
  invalidResponse,
  server,
}

class SgPasskeyApiException implements Exception {
  const SgPasskeyApiException(this.kind, {this.retryAfterSeconds});

  final SgPasskeyErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgPasskeyApiException(${kind.name})';
}

/// Server-created WebAuthn challenge with its one-time id.
class SgPasskeyOptions {
  const SgPasskeyOptions({required this.challengeId, required this.options});

  final String challengeId;
  final Map<String, Object?> options;
}

/// Server-verified WebAuthn passkey and security-key operations.
/// SG:ACC-07 SG:ACC-20
abstract interface class SgPasskeyApi {
  Future<SgPasskeyOptions> registrationOptions({
    required String accessToken,
    required String name,
    required SgPasskeyKind kind,
  });

  Future<SgPasskeyRecord> register({
    required String accessToken,
    required String challengeId,
    required Map<String, Object?> credential,
  });

  Future<List<SgPasskeyRecord>> list({required String accessToken});

  Future<void> remove({required String accessToken, required String id});

  Future<SgPasskeyOptions> testOptions({
    required String accessToken,
    required String id,
  });

  Future<SgPasskeyRecord> testVerify({
    required String accessToken,
    required String id,
    required String challengeId,
    required Map<String, Object?> credential,
  });

  Future<SgPasskeyOptions> signInOptions({
    String? identifier,
    String? username,
  });

  Future<String> signInVerify({
    required String challengeId,
    required Map<String, Object?> credential,
  });

  void close();
}

/// Real gateway client for the passkey registration, test and sign-in routes.
/// SG:ACC-07 SG:ACC-20
class SgGatewayPasskeyApi implements SgPasskeyApi {
  SgGatewayPasskeyApi({
    Uri? baseUri,
    this.timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _baseUri = baseUri ?? Uri.parse(SgSignupConfig.gatewayBaseUrl),
       _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
  }

  final Uri _baseUri;
  final Duration timeout;
  final HttpClient _client;

  static String _wireKind(SgPasskeyKind kind) =>
      kind == SgPasskeyKind.securityKey ? 'security_key' : 'passkey';

  static SgPasskeyOptions _parseOptions(Map<String, Object?>? json) {
    final challengeId = json?['challenge_id'];
    final options = json?['options'];
    if (challengeId is! String || challengeId.isEmpty || options is! Map) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return SgPasskeyOptions(
      challengeId: challengeId,
      options: Map<String, Object?>.from(options),
    );
  }

  @override
  Future<SgPasskeyOptions> registrationOptions({
    required String accessToken,
    required String name,
    required SgPasskeyKind kind,
  }) async {
    final json = await _request(
      'POST',
      '/v1/accounts/passkeys/options',
      token: accessToken,
      body: <String, Object?>{'name': name, 'kind': _wireKind(kind)},
    );
    return _parseOptions(json);
  }

  @override
  Future<SgPasskeyRecord> register({
    required String accessToken,
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    final json = await _request(
      'POST',
      '/v1/accounts/passkeys',
      token: accessToken,
      body: <String, Object?>{
        'challenge_id': challengeId,
        'credential': credential,
      },
    );
    if (json == null) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return SgPasskeyRecord.fromServerJson(json);
  }

  @override
  Future<List<SgPasskeyRecord>> list({required String accessToken}) async {
    final json = await _request(
      'GET',
      '/v1/accounts/passkeys',
      token: accessToken,
    );
    final raw = json?['passkeys'];
    if (raw is! List) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return raw
        .whereType<Map>()
        .map(
          (item) =>
              SgPasskeyRecord.fromServerJson(item.cast<String, Object?>()),
        )
        .toList(growable: false);
  }

  @override
  Future<void> remove({
    required String accessToken,
    required String id,
  }) async {
    await _request(
      'DELETE',
      '/v1/accounts/passkeys/${Uri.encodeComponent(id)}',
      token: accessToken,
    );
  }

  @override
  Future<SgPasskeyOptions> testOptions({
    required String accessToken,
    required String id,
  }) async {
    final json = await _request(
      'POST',
      '/v1/accounts/passkeys/${Uri.encodeComponent(id)}/test/options',
      token: accessToken,
    );
    return _parseOptions(json);
  }

  @override
  Future<SgPasskeyRecord> testVerify({
    required String accessToken,
    required String id,
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    final json = await _request(
      'POST',
      '/v1/accounts/passkeys/${Uri.encodeComponent(id)}/test',
      token: accessToken,
      body: <String, Object?>{
        'challenge_id': challengeId,
        'credential': credential,
      },
    );
    if (json == null) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return SgPasskeyRecord.fromServerJson(json);
  }

  @override
  Future<SgPasskeyOptions> signInOptions({
    String? identifier,
    String? username,
  }) async {
    final body = <String, Object?>{};
    if (identifier != null) body['identifier'] = identifier;
    if (username != null) body['username'] = username;
    final json = await _request(
      'POST',
      '/v1/auth/passkey/options',
      body: body,
    );
    return _parseOptions(json);
  }

  @override
  Future<String> signInVerify({
    required String challengeId,
    required Map<String, Object?> credential,
  }) async {
    final json = await _request(
      'POST',
      '/v1/auth/passkey/verify',
      body: <String, Object?>{
        'challenge_id': challengeId,
        'credential': credential,
      },
    );
    final token = json?['registration_token'];
    if (token is! String || !token.startsWith('rt_')) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return token;
  }

  Future<Map<String, Object?>?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      Map<String, Object?>? decoded;
      if (text.isNotEmpty) {
        try {
          final raw = jsonDecode(text);
          if (raw is Map) decoded = raw.cast<String, Object?>();
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      final retry = int.tryParse(
        response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
      );
      if (response.statusCode == 429) {
        throw SgPasskeyApiException(
          SgPasskeyErrorKind.rateLimited,
          retryAfterSeconds: retry,
        );
      }
      if (response.statusCode == 401) {
        throw const SgPasskeyApiException(SgPasskeyErrorKind.unauthorized);
      }
      if (response.statusCode == 403) {
        throw const SgPasskeyApiException(
          SgPasskeyErrorKind.permissionDenied,
        );
      }
      if (response.statusCode == 404) {
        throw const SgPasskeyApiException(SgPasskeyErrorKind.notFound);
      }
      if (response.statusCode == 409) {
        throw const SgPasskeyApiException(SgPasskeyErrorKind.conflict);
      }
      if (response.statusCode == 400) {
        throw const SgPasskeyApiException(SgPasskeyErrorKind.rejected);
      }
      throw const SgPasskeyApiException(SgPasskeyErrorKind.server);
    } on SgPasskeyApiException {
      rethrow;
    } on TimeoutException {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.offline);
    } on SocketException {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.offline);
    } on HandshakeException {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.offline);
    } on HttpException {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.offline);
    } on OSError {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.offline);
    } on FormatException {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
  }

  @override
  void close() {
    _client.close(force: true);
  }
}
