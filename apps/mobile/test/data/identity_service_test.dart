// @summary Real HTTP and SQLCipher tests for identity: username check and change over loopback sockets, typed errors, encrypted profile, status and account persistence.
// SG:ACC-06 — profile and field visibility rows stay encrypted.
// SG:ACC-10 — username check, change, cooldown and reserved old username over real HTTP and local account update.
// SG:ACC-22 — profile card links, banner, accent and audio path persistence.
// SG:EXP-06 — status save, load and clear.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/data/sg_signup_models.dart';
import 'package:sargoshi/data/sg_signup_store.dart';

class _Call {
  _Call(this.method, this.path, this.query, this.bearer, this.body);
  final String method;
  final String path;
  final Map<String, String> query;
  final String? bearer;
  final Map<String, Object?> body;
}

Future<HttpServer> _startGateway(List<_Call> calls) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final text = await utf8.decoder.bind(request).join();
    Map<String, Object?> body = const <String, Object?>{};
    if (text.isNotEmpty) {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, Object?>) body = decoded;
    }
    final bearer = request.headers
        .value(HttpHeaders.authorizationHeader)
        ?.replaceFirst('Bearer ', '');
    calls.add(
      _Call(
        request.method,
        request.uri.path,
        request.uri.queryParameters,
        bearer,
        body,
      ),
    );
    final response = request.response;
    void json(int status, Map<String, Object?> payload, {int? retryAfter}) {
      response.statusCode = status;
      response.headers.contentType = ContentType.json;
      if (retryAfter != null) {
        response.headers.set(HttpHeaders.retryAfterHeader, '$retryAfter');
      }
      response.write(jsonEncode(payload));
    }

    if (bearer == 'blocked') {
      json(403, <String, Object?>{'error': 'forbidden'});
    } else if (request.uri.path == '/v1/accounts/username' &&
        request.method == 'GET') {
      final username = request.uri.queryParameters['username'] ?? '';
      switch (username) {
        case 'taken_name':
          json(200, <String, Object?>{
            'username': username,
            'available': false,
            'reason': 'taken',
            'reclaimable': false,
          });
        case 'old_name':
          json(200, <String, Object?>{
            'username': username,
            'available': false,
            'reason': 'reserved',
            'reclaimable': false,
          });
        case 'ali_123':
          json(200, <String, Object?>{
            'username': username,
            'available': false,
            'reason': 'same',
            'reclaimable': false,
          });
        case 'old_mine':
          json(200, <String, Object?>{
            'username': username,
            'available': true,
            'reclaimable': true,
            'reserved_until': 1702592000,
          });
        case 'bad_server':
          json(500, <String, Object?>{'error': 'internal_error'});
        case 'ab':
          json(400, <String, Object?>{'error': 'invalid_username'});
        default:
          json(200, <String, Object?>{
            'username': username,
            'available': true,
            'reclaimable': false,
          });
      }
    } else if (request.uri.path == '/v1/accounts/username' &&
        request.method == 'PUT') {
      final username = body['username'];
      if (username == 'locked_name') {
        json(
          429,
          <String, Object?>{'error': 'username_cooldown'},
          retryAfter: 2592000,
        );
      } else if (username == 'taken_name') {
        json(409, <String, Object?>{'error': 'username_taken'});
      } else if (username == 'old_name') {
        json(409, <String, Object?>{'error': 'username_reserved'});
      } else if (username == 'ali_123') {
        json(409, <String, Object?>{'error': 'username_same'});
      } else {
        json(200, <String, Object?>{
          'username': username,
          'changed_at': 1700000000,
          'next_change_at': 1702592000,
          'reserved_username': 'ali_123',
          'reserved_until': 1702592000,
        });
      }
    } else {
      json(404, <String, Object?>{'error': 'not_found'});
    }
    await response.close();
  });
  return server;
}

Future<int> _closedPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('real loopback username check and change map responses and errors', () async {
    final calls = <_Call>[];
    final server = await _startGateway(calls);
    addTearDown(server.close);
    final api = SgGatewayIdentityApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    final available = await api.checkUsername(
      accessToken: 'at_token',
      username: 'new_name',
    );
    expect(available.available, isTrue);
    expect(available.reclaimable, isFalse);
    expect(calls.last.method, 'GET');
    expect(calls.last.query['username'], 'new_name');
    expect(calls.last.bearer, 'at_token');

    final taken = await api.checkUsername(
      accessToken: 'at_token',
      username: 'taken_name',
    );
    expect(taken.available, isFalse);
    expect(taken.reason, 'taken');

    final reserved = await api.checkUsername(
      accessToken: 'at_token',
      username: 'old_name',
    );
    expect(reserved.reason, 'reserved');

    final same = await api.checkUsername(
      accessToken: 'at_token',
      username: 'ali_123',
    );
    expect(same.reason, 'same');

    final reclaimable = await api.checkUsername(
      accessToken: 'at_token',
      username: 'old_mine',
    );
    expect(reclaimable.available, isTrue);
    expect(reclaimable.reclaimable, isTrue);
    expect(reclaimable.reservedUntilMs, 1702592000000);

    final changed = await api.changeUsername(
      accessToken: 'at_token',
      username: 'new_name',
    );
    expect(changed.username, 'new_name');
    expect(changed.changedAtMs, 1700000000000);
    expect(changed.nextChangeAtMs, 1702592000000);
    expect(changed.reservedUsername, 'ali_123');
    expect(calls.last.method, 'PUT');
    expect(calls.last.body, <String, Object?>{'username': 'new_name'});

    Future<void> expectKind(
      Future<Object?> future,
      SgIdentityErrorKind kind, {
      int? retryAfterSeconds,
    }) async {
      await expectLater(
        future,
        throwsA(
          isA<SgIdentityException>()
              .having((e) => e.kind, 'kind', kind)
              .having((e) => e.retryAfterSeconds, 'retry', retryAfterSeconds),
        ),
      );
    }

    await expectKind(
      api.changeUsername(accessToken: 'at_token', username: 'locked_name'),
      SgIdentityErrorKind.usernameCooldown,
      retryAfterSeconds: 2592000,
    );
    await expectKind(
      api.changeUsername(accessToken: 'at_token', username: 'taken_name'),
      SgIdentityErrorKind.usernameTaken,
    );
    await expectKind(
      api.changeUsername(accessToken: 'at_token', username: 'old_name'),
      SgIdentityErrorKind.usernameReserved,
    );
    await expectKind(
      api.changeUsername(accessToken: 'at_token', username: 'ali_123'),
      SgIdentityErrorKind.usernameSame,
    );
    await expectKind(
      api.checkUsername(accessToken: 'at_token', username: 'ab'),
      SgIdentityErrorKind.invalidUsername,
    );
    await expectKind(
      api.checkUsername(accessToken: 'at_token', username: 'bad_server'),
      SgIdentityErrorKind.server,
    );
    await expectKind(
      api.checkUsername(accessToken: 'blocked', username: 'new_name'),
      SgIdentityErrorKind.permissionDenied,
    );

    final closed = await _closedPort();
    final offline = SgGatewayIdentityApi(
      baseUri: Uri.parse('http://127.0.0.1:$closed'),
      timeout: const Duration(seconds: 2),
    );
    addTearDown(offline.close);
    await expectKind(
      offline.checkUsername(accessToken: 'at_token', username: 'new_name'),
      SgIdentityErrorKind.offline,
    );
  });

  test('encrypted store saves and reads profile, status and username change', () async {
    final dir = Directory.systemTemp.createTempSync('sg_identity_store');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    addTearDown(runtime.dispose);

    final signupStore = RuntimeSgSignupStore(runtime);
    await signupStore.saveAccount(
      SgSignupAccount(
        username: 'ali_123',
        displayName: 'Ali Khan',
        accountId: 'acct-1',
        deviceId: 'dev-1',
        identitySecret: Uint8List.fromList(<int>[1, 2, 3, 4]),
        prekeySecrets: Uint8List.fromList(<int>[5, 6, 7]),
        accessToken: 'at_secret_value_123',
        refreshToken: 'rf_secret_value_456',
      ),
      nowMs: 1700000000000,
    );
    final store = RuntimeSgIdentityStore(runtime);
    final account = await store.loadAccount();
    expect(account?.username, 'ali_123');
    expect(account?.displayName, 'Ali Khan');
    expect(account?.usernameChangedAtMs, isNull);
    expect(await store.loadProfile(), isNull);
    expect(await store.loadStatus(), isNull);

    final profile = SgProfile(
      displayName: 'Ali Khan',
      bio: 'Quiet conversations only.',
      username: 'ali_123',
      photo: Uint8List.fromList(<int>[9, 8, 7, 6]),
      nameVisibility: SgVisibility.everyone,
      photoVisibility: SgVisibility.contacts,
      bioVisibility: SgVisibility.nobody,
      accentId: 'ember',
      bannerId: 'vault',
      links: const <SgProfileLink>[
        SgProfileLink(
          label: 'Site',
          url: 'https://example.test/ali',
          visibility: SgVisibility.everyone,
        ),
      ],
      audioPath: '/data/name_pronunciation.m4a',
      audioDurationMs: 1200,
      audioVisibility: SgVisibility.contacts,
      updatedAtMs: 1700000000001,
    );
    await store.saveProfile(profile);
    final loadedProfile = await store.loadProfile();
    expect(loadedProfile?.displayName, 'Ali Khan');
    expect(loadedProfile?.bio, 'Quiet conversations only.');
    expect(loadedProfile?.photo, profile.photo);
    expect(loadedProfile?.nameVisibility, SgVisibility.everyone);
    expect(loadedProfile?.photoVisibility, SgVisibility.contacts);
    expect(loadedProfile?.bioVisibility, SgVisibility.nobody);
    expect(loadedProfile?.accentId, 'ember');
    expect(loadedProfile?.bannerId, 'vault');
    expect(loadedProfile?.links.single.label, 'Site');
    expect(loadedProfile?.links.single.url, 'https://example.test/ali');
    expect(loadedProfile?.links.single.visibility, SgVisibility.everyone);
    expect(loadedProfile?.audioPath, '/data/name_pronunciation.m4a');
    expect(loadedProfile?.audioDurationMs, 1200);
    expect(loadedProfile?.audioVisibility, SgVisibility.contacts);

    final status = SgStatus(
      text: 'In a meeting',
      emoji: '💼',
      endAtMs: 1700003600000,
      audience: SgStatusAudience.everyone,
      source: SgStatusSource.focus,
      presetId: 'work',
      setAtMs: 1700000000000,
      updatedAtMs: 1700000000000,
    );
    await store.saveStatus(status);
    final loadedStatus = await store.loadStatus();
    expect(loadedStatus?.text, 'In a meeting');
    expect(loadedStatus?.emoji, '💼');
    expect(loadedStatus?.endAtMs, 1700003600000);
    expect(loadedStatus?.audience, SgStatusAudience.everyone);
    expect(loadedStatus?.source, SgStatusSource.focus);
    expect(loadedStatus?.presetId, 'work');
    await store.clearStatus();
    expect(await store.loadStatus(), isNull);

    await store.applyUsernameChange(
      username: 'ali_new',
      changedAtMs: 1700000100000,
      reservedUsername: 'ali_123',
      reservedUntilMs: 1702592100000,
    );
    final updated = await store.loadAccount();
    expect(updated?.username, 'ali_new');
    expect(updated?.usernameChangedAtMs, 1700000100000);
    expect(updated?.reservedUsername, 'ali_123');
    expect(updated?.reservedUntilMs, 1702592100000);

    final raw = runtime.databaseFile.readAsBytesSync();
    final rawText = latin1.decode(raw, allowInvalid: true);
    expect(rawText.contains('Quiet conversations only.'), isFalse);
    expect(rawText.contains('Ali Khan'), isFalse);
    expect(rawText.contains('at_secret_value_123'), isFalse);
    expect(rawText.contains('name_pronunciation.m4a'), isFalse);
    expect(String.fromCharCodes(raw.sublist(0, 15)), isNot('SQLite format 3'));
  });
}
