// @summary Ratchet envelope sealer and session store: seals outgoing message payloads with the Rust core and opens incoming envelopes, persisting session state in SQLCipher.
// SG:MSG-18 — outgoing payloads are sealed before upload; undo cancels before any network request.
// SG:MSG-02 SG:MSG-03 — edits and deletes use the same sealed envelope path as messages.
import 'dart:convert';

import 'package:drift/drift.dart';

import '../platform/sg_crypto_bridge.dart';
import 'sg_database.dart';
import 'sg_gateway_http.dart';
import 'sg_messaging_models.dart';
import 'sg_signup_api.dart' show SgSignupConfig;
import 'sg_transport.dart';

/// One ratchet session plus the initial handshake that the peer has not yet
/// received. The handshake stays attached to every retry until delivery is
/// confirmed, so a lost first upload never strands the session. SG:MSG-18
class SgMessageSessionRecord {
  const SgMessageSessionRecord({
    required this.sessionBlob,
    this.pendingHandshake,
  });

  final Uint8List sessionBlob;
  final Uint8List? pendingHandshake;
}

/// Session state persisted per remote device inside SQLCipher. SG:MSG-18
abstract interface class SgMessageSessionStore {
  Future<SgMessageSessionRecord?> load(
    String peerUsername,
    String peerDeviceId,
  );
  Future<void> save(
    String peerUsername,
    String peerDeviceId,
    SgMessageSessionRecord record,
  );
}

class DbMessageSessionStore implements SgMessageSessionStore {
  DbMessageSessionStore(this._openDatabase, {int Function()? clockMs})
    : _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() _openDatabase;
  final int Function() _clockMs;

  @override
  Future<SgMessageSessionRecord?> load(
    String peerUsername,
    String peerDeviceId,
  ) async {
    final db = await _openDatabase();
    final row =
        await (db.select(db.messageSessions)..where(
              (t) =>
                  t.peerUsername.equals(peerUsername) &
                  t.peerDeviceId.equals(peerDeviceId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    final pending = row.pendingHandshake;
    return SgMessageSessionRecord(
      sessionBlob: Uint8List.fromList(row.sessionBlob),
      pendingHandshake: pending == null ? null : Uint8List.fromList(pending),
    );
  }

  @override
  Future<void> save(
    String peerUsername,
    String peerDeviceId,
    SgMessageSessionRecord record,
  ) async {
    final db = await _openDatabase();
    await db
        .into(db.messageSessions)
        .insertOnConflictUpdate(
          MessageSessionsCompanion.insert(
            peerUsername: peerUsername,
            peerDeviceId: peerDeviceId,
            sessionBlob: record.sessionBlob,
            pendingHandshake: Value(
              record.pendingHandshake == null
                  ? null
                  : Uint8List.fromList(record.pendingHandshake!),
            ),
            updatedAtMs: _clockMs(),
          ),
        );
  }
}

/// Fetches the recipient device key bundle (base64 SGKB) from the gateway.
abstract interface class SgRecipientBundleFetcher {
  Future<String> bundleBase64({
    required String username,
    required String deviceId,
  });

  Future<String?> firstDeviceId(String username);
}

/// Real gateway key directory over `GET /v1/keys/{username}`. Caches the
/// first device id so delivery passes do not consume one-time prekeys.
class SgGatewayKeyDirectory implements SgRecipientBundleFetcher {
  SgGatewayKeyDirectory({
    required this.baseUri,
    required this.accessToken,
    SgGatewayHttp? http,
  }) : _http = http ?? SgGatewayHttp(baseUri: baseUri);

  final Uri baseUri;
  final String accessToken;
  final SgGatewayHttp _http;
  final Map<String, Map<String, String>> _cache = <String, Map<String, String>>{};

  Future<Map<String, String>> _bundles(String username) async {
    final key = username.toLowerCase();
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      final json = await _http.send(
        'GET',
        '/v1/keys/${Uri.encodeComponent(username)}',
        token: accessToken,
      );
      final raw = json?['bundles'];
      if (raw is! List) throw SgTransientSendError('invalid_keys');
      final bundles = <String, String>{};
      for (final item in raw.whereType<Map>()) {
        final map = item.cast<String, Object?>();
        final deviceId = map['device_id'];
        final bundle = map['upload_bundle'];
        if (deviceId is String && bundle is String) bundles[deviceId] = bundle;
      }
      if (bundles.isEmpty) throw const SgPermanentSendError(404, 'no_bundle');
      _cache[key] = bundles;
      return bundles;
    } on SgGatewayHttpException catch (error) {
      if (error.offline || error.statusCode == 0) {
        throw const SgTransientSendError('offline');
      }
      if (error.statusCode >= 500 || error.statusCode == 429) {
        throw SgTransientSendError('http_${error.statusCode}');
      }
      throw SgPermanentSendError(error.statusCode, error.code ?? 'keys');
    } on SgTransientSendError {
      rethrow;
    } on SgPermanentSendError {
      rethrow;
    } on Object {
      throw const SgTransientSendError('keys_failed');
    }
  }

  @override
  Future<String> bundleBase64({
    required String username,
    required String deviceId,
  }) async {
    final bundles = await _bundles(username);
    if (deviceId.isNotEmpty) {
      final bundle = bundles[deviceId];
      if (bundle != null) return bundle;
      throw const SgPermanentSendError(404, 'no_bundle');
    }
    return bundles.values.first;
  }

  @override
  Future<String?> firstDeviceId(String username) async {
    final bundles = await _bundles(username);
    return bundles.keys.first;
  }

  void close() => _http.close();
}

/// Thrown when an incoming envelope cannot be opened or authenticated.
class SgMessageOpenException implements Exception {
  const SgMessageOpenException(this.reason);
  final String reason;

  @override
  String toString() => 'SgMessageOpenException($reason)';
}

/// Seals plaintext payloads into ratchet envelopes and opens received ones.
abstract interface class SgEnvelopeSealer {
  Future<Uint8List> seal({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List plaintext,
  });

  Future<Uint8List> open({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List envelope,
  });

  /// Called after the relay accepts the envelope so a pending handshake is
  /// dropped once the peer can have received it. SG:MSG-18
  Future<void> confirmDelivered({
    required String peerUsername,
    required String peerDeviceId,
  });
}

/// Real ratchet envelope sealer built on the Rust core bridge. SG:MSG-18
class SgRatchetEnvelopeSealer implements SgEnvelopeSealer {
  SgRatchetEnvelopeSealer({
    required Uint8List identitySecretBlob,
    required Uint8List prekeySecretsBlob,
    required SgMessageSessionStore sessionStore,
    required SgRecipientBundleFetcher bundleFetcher,
    this.crypto = const SgCryptoBridge(),
  }) : _identitySecret = Uint8List.fromList(identitySecretBlob),
       _prekeySecrets = Uint8List.fromList(prekeySecretsBlob),
       _sessions = sessionStore,
       _bundles = bundleFetcher;

  final Uint8List _identitySecret;
  final Uint8List _prekeySecrets;
  final SgMessageSessionStore _sessions;
  final SgRecipientBundleFetcher _bundles;
  final SgCryptoBridge crypto;

  @override
  Future<Uint8List> seal({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List plaintext,
  }) async {
    final username = peerUsername.toLowerCase();
    try {
      final existing = await _sessions.load(username, peerDeviceId);
      Uint8List? session = existing?.sessionBlob;
      Uint8List? handshake = existing?.pendingHandshake;
      if (session == null) {
        final raw = await _bundles.bundleBase64(
          username: peerUsername,
          deviceId: peerDeviceId,
        );
        final Uint8List bundleBytes;
        try {
          bundleBytes = base64Decode(raw);
        } on FormatException {
          throw const SgPermanentSendError(400, 'bad_bundle');
        }
        final started = await crypto.sessionStart(
          identitySecretBlob: _identitySecret,
          remoteBundle: bundleBytes,
        );
        session = started.sessionBlob;
        handshake = started.initialMessage;
      }
      final encrypted = await crypto.sessionEncrypt(
        sessionBlob: session,
        plaintext: plaintext,
      );
      await _sessions.save(
        username,
        peerDeviceId,
        SgMessageSessionRecord(
          sessionBlob: encrypted.sessionBlob,
          pendingHandshake: handshake,
        ),
      );
      return SgSealedEnvelope(
        handshake: handshake,
        ciphertext: encrypted.envelope,
      ).toBytes();
    } on SgTransientSendError {
      rethrow;
    } on SgPermanentSendError {
      rethrow;
    } on Object {
      throw const SgPermanentSendError(400, 'seal_failed');
    }
  }

  @override
  Future<void> confirmDelivered({
    required String peerUsername,
    required String peerDeviceId,
  }) async {
    final username = peerUsername.toLowerCase();
    try {
      final record = await _sessions.load(username, peerDeviceId);
      if (record == null || record.pendingHandshake == null) return;
      await _sessions.save(
        username,
        peerDeviceId,
        SgMessageSessionRecord(sessionBlob: record.sessionBlob),
      );
    } on Object {
      // Delivery already succeeded; a stale handshake only adds redundancy.
    }
  }

  @override
  Future<Uint8List> open({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List envelope,
  }) async {
    final username = peerUsername.toLowerCase();
    try {
      final sealed = SgSealedEnvelope.fromBytes(envelope);
      final existing = await _sessions.load(username, peerDeviceId);
      Uint8List? session = existing?.sessionBlob;
      final handshake = sealed.handshake;
      if (handshake != null) {
        final accepted = await crypto.sessionAccept(
          identitySecretBlob: _identitySecret,
          prekeySecretsBlob: _prekeySecrets,
          initialMessage: handshake,
        );
        session = accepted.sessionBlob;
      }
      if (session == null) {
        throw const SgMessageOpenException('no_session');
      }
      final decrypted = await crypto.sessionDecrypt(
        sessionBlob: session,
        envelope: sealed.ciphertext,
      );
      await _sessions.save(
        username,
        peerDeviceId,
        SgMessageSessionRecord(sessionBlob: decrypted.sessionBlob),
      );
      return decrypted.plaintext;
    } on SgMessageOpenException {
      rethrow;
    } on Object catch (error) {
      throw SgMessageOpenException(error.runtimeType.toString());
    }
  }
}

/// Relay sender that seals each outbox payload before it reaches the network.
class SgSealedRelaySender implements SgRelaySender {
  SgSealedRelaySender({required this.sealer, required this.sender});

  final SgEnvelopeSealer sealer;
  final SgRelaySender sender;

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    final sealed = await sealer.seal(
      peerUsername: username,
      peerDeviceId: deviceId,
      plaintext: payload,
    );
    await sender.sendEnvelope(
      username: username,
      deviceId: deviceId,
      messageId: messageId,
      payload: sealed,
    );
    await sealer.confirmDelivered(
      peerUsername: username,
      peerDeviceId: deviceId,
    );
  }

  @override
  Future<void> close() => sender.close();
}

/// Default gateway base used by messaging providers.
Uri sgDefaultGatewayBaseUri() => Uri.parse(SgSignupConfig.gatewayBaseUrl);
