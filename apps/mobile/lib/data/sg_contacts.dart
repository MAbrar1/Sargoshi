// @summary Contacts, rotating contact links and invite helpers for P06-S05: parse username, QR, invite and contact-link inputs, fetch safe previews, store contacts encrypted and manage weekly, monthly or manual link rotation.
// SG:ACC-02 — add contacts by username, QR code or invite link with a safe preview before adding; no address-book upload.
// SG:ACC-14 — rotating contact link and QR with weekly, monthly or manual schedule and revoke now.
// SG:GRW-03 — invite cards, links and QR with deep links that open the right profile or chat after install.
// SG:STA-04 — account contact link reset revokes the old link.
// SG:SCR-009 — add a friend screen data.
// SG:SCR-010 — public profile preview data.
// SG:SCR-016 — contact link and QR manager data.
// SG:ACC-11 — contact nickname and private note stay in SQLCipher and sync encrypted between own devices.
// SG:STA-07 — contact nickname and private note setting metadata.
import 'dart:io';

import 'sg_database_runtime.dart';
import 'sg_gateway_http.dart';

enum SgContactsErrorKind {
  offline,
  rateLimited,
  unauthorized,
  conflict,
  notFound,
  expired,
  rejected,
  permissionDenied,
  invalidResponse,
  server,
}

class SgContactsException implements Exception {
  const SgContactsException(this.kind, {this.retryAfterSeconds});

  final SgContactsErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgContactsException(${kind.name})';
}

/// Safe preview of a public profile. LG: only username and display name. SG:ACC-02
class SgContactPreview {
  const SgContactPreview({required this.username, required this.displayName});

  final String username;
  final String displayName;
}

/// One saved contact in the encrypted local store. SG:ACC-02
class SgContact {
  const SgContact({
    required this.username,
    required this.displayName,
    required this.source,
    required this.addedAtMs,
    this.nickname,
    this.privateNote,
    this.notesUpdatedAtMs = 0,
  });

  final String username;
  final String displayName;
  final String source;
  final int addedAtMs;
  final String? nickname;
  final String? privateNote;
  final int notesUpdatedAtMs;

  /// List label: the private nickname when set, else the public name.
  /// SG:ACC-11
  String get listLabel {
    final local = nickname?.trim() ?? '';
    return local.isEmpty ? displayName : local;
  }
}

/// STA-07 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
/// SG:STA-07 SG:ACC-11
abstract final class SgContactNotesSetting {
  static const String id = 'STA-07';
  static const String groupLetter = 'A';
  static const String labelKey = 'contactsNotesFieldLabel';
  static const String scope = 'P';
  static const String featureId = 'ACC-11';
  static const String settingText = 'Contact nickname and private note';
  static const String optionsText = 'Text';
  static const String defaultValueText = 'Empty';
}

/// Filters saved contacts by nickname, private note, username or public name.
/// SG:ACC-11
List<SgContact> sgFilterContacts(List<SgContact> contacts, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return contacts;
  return contacts
      .where(
        (contact) =>
            contact.username.toLowerCase().contains(needle) ||
            contact.displayName.toLowerCase().contains(needle) ||
            (contact.nickname ?? '').toLowerCase().contains(needle) ||
            (contact.privateNote ?? '').toLowerCase().contains(needle),
      )
      .toList(growable: false);
}

/// Active rotating contact link. SG:ACC-14
class SgContactLink {
  const SgContactLink({
    required this.active,
    required this.schedule,
    required this.rotatedAtMs,
    required this.expiresAtMs,
    required this.token,
  });

  final bool active;
  final String schedule;
  final int? rotatedAtMs;
  final int? expiresAtMs;
  final String? token;

  String? get url => token == null ? null : sgContactLinkUrl(token!);
}

enum SgAddInputKind { username, contactLink }

/// Parsed add-friend input from typing, QR scanning, clipboard or deep link.
class SgAddInput {
  const SgAddInput({
    required this.kind,
    required this.value,
    required this.source,
  });

  final SgAddInputKind kind;
  final String value;
  final String source;
}

const String _sgUsernamePattern = r'^[a-z][a-z0-9_]{2,31}$';

/// Invite deep link that opens `/add?invite=<username>` after install. SG:GRW-03
String sgInviteLink(String username) =>
    'https://sargoshi.app/add?invite=${Uri.encodeQueryComponent(username)}';

/// Rotating contact link URL for a token. SG:ACC-14
String sgContactLinkUrl(String token) =>
    'https://sargoshi.app/c/${Uri.encodeComponent(token)}';

/// Public profile preview URL. SG:SCR-010
String sgPublicProfileUrl(String username) =>
    'https://sargoshi.app/u/${Uri.encodeComponent(username)}';

/// QR payload shown on the add-friend screen. SG:ACC-02
String sgAddQrPayload(String username) =>
    'sargoshi://u/${Uri.encodeComponent(username)}';

/// Normalizes an incoming deep-link route to a router path with query. Accepts
/// `/...`, `sargoshi://...` and `https://sargoshi.app/...`; returns null for
/// anything else. SG:ACC-02 SG:GRW-03
String? sgNormalizeDeepLinkRoute(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('/')) return trimmed;
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  String? path;
  if (uri.scheme == 'sargoshi') {
    final host = uri.host.toLowerCase();
    if (host != 'add' && host != 'u' && host != 'c' && host != 'chat' && host != 'chats') {
      return null;
    }
    path = host == 'add'
        ? '/add'
        : host == 'chat'
        ? '/chats${uri.path}'
        : '/$host${uri.path}';
  } else if (uri.scheme == 'https' && uri.host == 'sargoshi.app') {
    path = uri.path;
  } else {
    return null;
  }
  return uri.hasQuery ? '$path?${uri.query}' : path;
}

/// Parses a Play Install Referrer value into an add-friend target. Accepts
/// `invite=<username>`, `link=<URL>` and full invite or contact URLs, with or
/// without percent-encoding. Returns null when nothing valid is present.
/// SG:GRW-03
SgAddInput? sgParseInstallReferrer(String raw) {
  if (raw.length > 4096) return null;
  var text = raw.trim();
  for (var depth = 0; depth < 2 && text.isNotEmpty; depth++) {
    if (!text.contains('%')) {
      // Already decoded.
    } else {
      for (var i = 0; i < 2; i++) {
        try {
          final decoded = Uri.decodeQueryComponent(text);
          if (decoded == text) break;
          text = decoded;
          if (text.length > 4096) return null;
        } on ArgumentError {
          break;
        }
      }
    }
    final lower = text.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('sargoshi://') ||
        text.startsWith('/')) {
      final input = sgParseAddInput(text, source: 'invite');
      if (input == null) return null;
      return SgAddInput(
        kind: input.kind,
        value: input.value,
        source: 'invite',
      );
    }
    final query = Uri.tryParse('sargoshi://add?$text');
    if (query == null) return null;
    final invite = (query.queryParameters['invite'] ?? '').trim().toLowerCase();
    if (RegExp(_sgUsernamePattern).hasMatch(invite)) {
      return SgAddInput(
        kind: SgAddInputKind.username,
        value: invite,
        source: 'invite',
      );
    }
    final link = query.queryParameters['link'];
    if (link == null || link.trim().isEmpty) return null;
    text = link.trim();
  }
  return null;
}

/// Encodes a pending invite target for the platform settings store. SG:GRW-03
String sgPendingInviteValue(SgAddInput input) => switch (input.kind) {
  SgAddInputKind.username => 'invite:${input.value}',
  SgAddInputKind.contactLink => 'c:${input.value}',
};

/// Decodes a pending invite target; returns null for none or a bad value.
/// SG:GRW-03
SgAddInput? sgParsePendingInvite(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty || text == 'none') return null;
  if (text.startsWith('invite:')) {
    final username = text.substring(7);
    if (RegExp(_sgUsernamePattern).hasMatch(username)) {
      return SgAddInput(
        kind: SgAddInputKind.username,
        value: username,
        source: 'invite',
      );
    }
    return null;
  }
  if (text.startsWith('c:')) {
    final token = text.substring(2);
    if (RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(token)) {
      return SgAddInput(
        kind: SgAddInputKind.contactLink,
        value: token,
        source: 'invite',
      );
    }
  }
  return null;
}

/// Router path for a pending invite target. SG:GRW-03
String sgRouteForInviteInput(SgAddInput input) => switch (input.kind) {
  SgAddInputKind.username =>
    '/add?invite=${Uri.encodeQueryComponent(input.value)}',
  SgAddInputKind.contactLink => '/c/${Uri.encodeComponent(input.value)}',
};

/// Parses a typed username, invite link, profile link, contact link or QR payload.
/// Returns null when the input is not an add-friend target. SG:ACC-02 SG:GRW-03
SgAddInput? sgParseAddInput(String raw, {String source = 'link'}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final direct = (trimmed.startsWith('@') ? trimmed.substring(1) : trimmed)
      .toLowerCase();
  if (RegExp(_sgUsernamePattern).hasMatch(direct)) {
    return SgAddInput(
      kind: SgAddInputKind.username,
      value: direct,
      source: source,
    );
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  if (uri.scheme == 'sargoshi') {
    if (uri.host == 'u') {
      final username = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
      if (RegExp(_sgUsernamePattern).hasMatch(username)) {
        return SgAddInput(
          kind: SgAddInputKind.username,
          value: username,
          source: 'qr',
        );
      }
      return null;
    }
    if (uri.host == 'add') {
      final invite = uri.queryParameters['invite'] ?? '';
      if (RegExp(_sgUsernamePattern).hasMatch(invite)) {
        return SgAddInput(
          kind: SgAddInputKind.username,
          value: invite,
          source: 'invite',
        );
      }
      return null;
    }
    if (uri.host == 'c') {
      final token = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
      if (RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(token)) {
        return SgAddInput(
          kind: SgAddInputKind.contactLink,
          value: token,
          source: 'link',
        );
      }
      return null;
    }
    return null;
  }
  if (uri.scheme == 'https' && uri.host == 'sargoshi.app') {
    if (uri.path == '/add') {
      final invite = uri.queryParameters['invite'] ?? '';
      if (RegExp(_sgUsernamePattern).hasMatch(invite)) {
        return SgAddInput(
          kind: SgAddInputKind.username,
          value: invite,
          source: 'invite',
        );
      }
      return null;
    }
    if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'u') {
      final username = uri.pathSegments[1];
      if (RegExp(_sgUsernamePattern).hasMatch(username)) {
        return SgAddInput(
          kind: SgAddInputKind.username,
          value: username,
          source: 'link',
        );
      }
      return null;
    }
    if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'c') {
      final token = uri.pathSegments[1];
      if (RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(token)) {
        return SgAddInput(
          kind: SgAddInputKind.contactLink,
          value: token,
          source: 'link',
        );
      }
      return null;
    }
  }
  return null;
}

/// Gateway operations for profile previews and contact links.
abstract interface class SgContactsApi {
  Future<SgContactPreview> previewProfile(String username);

  Future<SgContactPreview> resolveContactLink(String token);

  Future<SgContactLink> getContactLink({required String accessToken});

  Future<SgContactLink> rotateContactLink({
    required String accessToken,
    required String schedule,
    required String idempotencyKey,
  });

  Future<void> revokeContactLink({required String accessToken});

  void close();
}

class SgGatewayContactsApi implements SgContactsApi {
  SgGatewayContactsApi({
    Uri? baseUri,
    Duration timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _http = SgGatewayHttp(
         baseUri: baseUri,
         timeout: timeout,
         client: client,
       );

  final SgGatewayHttp _http;

  SgContactsException _errorFor(SgGatewayHttpException error) {
    if (error.offline) {
      return const SgContactsException(SgContactsErrorKind.offline);
    }
    if (error.invalidResponse) {
      return const SgContactsException(SgContactsErrorKind.invalidResponse);
    }
    return switch (error.statusCode) {
      429 => SgContactsException(
        SgContactsErrorKind.rateLimited,
        retryAfterSeconds: error.retryAfterSeconds,
      ),
      401 => const SgContactsException(SgContactsErrorKind.unauthorized),
      403 => const SgContactsException(SgContactsErrorKind.permissionDenied),
      404 => const SgContactsException(SgContactsErrorKind.notFound),
      409 => const SgContactsException(SgContactsErrorKind.conflict),
      400 => const SgContactsException(SgContactsErrorKind.rejected),
      _ => const SgContactsException(SgContactsErrorKind.server),
    };
  }

  Future<Map<String, Object?>?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
    String? idempotencyKey,
  }) async {
    try {
      return await _http.send(
        method,
        path,
        token: token,
        body: body,
        idempotencyKey: idempotencyKey,
      );
    } on SgGatewayHttpException catch (error) {
      throw _errorFor(error);
    }
  }

  SgContactPreview _previewFrom(Map<String, Object?>? json) {
    final username = json?['username'];
    final displayName = json?['display_name'];
    if (username is! String ||
        username.isEmpty ||
        displayName is! String ||
        displayName.isEmpty) {
      throw const SgContactsException(SgContactsErrorKind.invalidResponse);
    }
    return SgContactPreview(username: username, displayName: displayName);
  }

  @override
  Future<SgContactPreview> previewProfile(String username) async {
    final json = await _request(
      'GET',
      '/v1/profiles/${Uri.encodeComponent(username)}',
    );
    return _previewFrom(json);
  }

  @override
  Future<SgContactPreview> resolveContactLink(String token) async {
    try {
      final json = await _request(
        'GET',
        '/v1/contacts/${Uri.encodeComponent(token)}',
      );
      return _previewFrom(json);
    } on SgContactsException catch (error) {
      if (error.kind == SgContactsErrorKind.notFound) {
        throw const SgContactsException(SgContactsErrorKind.expired);
      }
      rethrow;
    }
  }

  SgContactLink _linkFrom(Map<String, Object?>? json) {
    if (json == null) {
      throw const SgContactsException(SgContactsErrorKind.invalidResponse);
    }
    final active = json['active'] == true;
    final schedule = json['schedule'];
    final token = json['token'];
    return SgContactLink(
      active: active,
      schedule: schedule is String ? schedule : 'manual',
      rotatedAtMs: json['rotated_at'] is int
          ? (json['rotated_at']! as int) * 1000
          : null,
      expiresAtMs: json['expires_at'] is int
          ? (json['expires_at']! as int) * 1000
          : null,
      token: token is String && token.isNotEmpty ? token : null,
    );
  }

  @override
  Future<SgContactLink> getContactLink({required String accessToken}) async {
    final json = await _request(
      'GET',
      '/v1/accounts/contact-link',
      token: accessToken,
    );
    return _linkFrom(json);
  }

  @override
  Future<SgContactLink> rotateContactLink({
    required String accessToken,
    required String schedule,
    required String idempotencyKey,
  }) async {
    final json = await _request(
      'POST',
      '/v1/accounts/contact-link',
      token: accessToken,
      idempotencyKey: idempotencyKey,
      body: <String, Object?>{'schedule': schedule},
    );
    return _linkFrom(json);
  }

  @override
  Future<void> revokeContactLink({required String accessToken}) async {
    await _request('DELETE', '/v1/accounts/contact-link', token: accessToken);
  }

  @override
  void close() => _http.close();
}

/// Local encrypted contact store. SG:ACC-02
abstract interface class SgContactsStore {
  Future<List<SgContact>> list();

  Future<void> add(SgContact contact);

  Future<void> updateNotes({
    required String username,
    required String? nickname,
    required String? privateNote,
    required int nowMs,
  });

  Future<void> remove(String username);
}

class RuntimeSgContactsStore implements SgContactsStore {
  RuntimeSgContactsStore(this.runtime);

  final SgDatabaseRuntime runtime;

  @override
  Future<List<SgContact>> list() async {
    final db = await runtime.database();
    final rows = await db.listContacts();
    return <SgContact>[
      for (final row in rows)
        SgContact(
          username: row.username,
          displayName: row.displayName,
          source: row.source,
          addedAtMs: row.addedAtMs,
          nickname: row.nickname,
          privateNote: row.privateNote,
          notesUpdatedAtMs: row.notesUpdatedAtMs,
        ),
    ];
  }

  @override
  Future<void> add(SgContact contact) async {
    final db = await runtime.database();
    await db.upsertContact(
      username: contact.username,
      displayName: contact.displayName,
      source: contact.source,
      nowMs: contact.addedAtMs,
    );
  }

  @override
  Future<void> updateNotes({
    required String username,
    required String? nickname,
    required String? privateNote,
    required int nowMs,
  }) async {
    final db = await runtime.database();
    await db.updateContactNotes(
      username: username,
      nickname: nickname,
      privateNote: privateNote,
      nowMs: nowMs,
    );
  }

  @override
  Future<void> remove(String username) async {
    final db = await runtime.database();
    await db.removeContact(username);
  }
}

/// Adds contacts with a safe preview and manages the rotating contact link.
/// SG:ACC-02 SG:ACC-14 SG:GRW-03
class SgContactsService {
  SgContactsService({
    required this.api,
    required this.store,
    int Function()? clockMs,
  }) : _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgContactsApi api;
  final SgContactsStore store;
  final int Function() _clockMs;

  Future<SgContactPreview> preview(SgAddInput input) async {
    return switch (input.kind) {
      SgAddInputKind.username => api.previewProfile(input.value),
      SgAddInputKind.contactLink => api.resolveContactLink(input.value),
    };
  }

  Future<void> addFromPreview(SgContactPreview preview, String source) {
    return store.add(
      SgContact(
        username: preview.username,
        displayName: preview.displayName,
        source: source,
        addedAtMs: _clockMs(),
      ),
    );
  }

  Future<List<SgContact>> contacts() => store.list();

  Future<void> updateNotes({
    required String username,
    required String? nickname,
    required String? privateNote,
  }) => store.updateNotes(
    username: username,
    nickname: nickname,
    privateNote: privateNote,
    nowMs: _clockMs(),
  );

  Future<void> removeContact(String username) => store.remove(username);

  Future<SgContactLink> contactLink({required String accessToken}) =>
      api.getContactLink(accessToken: accessToken);

  Future<SgContactLink> rotateContactLink({
    required String accessToken,
    required String schedule,
    required String idempotencyKey,
  }) => api.rotateContactLink(
    accessToken: accessToken,
    schedule: schedule,
    idempotencyKey: idempotencyKey,
  );

  Future<void> revokeContactLink({required String accessToken}) =>
      api.revokeContactLink(accessToken: accessToken);
}
