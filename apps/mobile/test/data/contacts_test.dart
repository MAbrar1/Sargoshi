// @summary Data tests for P06-S05 contacts: input parsing, gateway profile preview and contact link requests over HTTP, and service contact add.
// SG:ACC-02 SG:ACC-14 SG:GRW-03 SG:STA-04
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_contacts.dart';

import '../support/sg_contacts_test_support.dart';

void main() {
  test('ACC-02 parses username, QR, invite, profile and contact links', () {
    final username = sgParseAddInput('@Ali_123');
    expect(username?.kind, SgAddInputKind.username);
    expect(username?.value, 'ali_123');

    final qr = sgParseAddInput('sargoshi://u/ali_123', source: 'qr');
    expect(qr?.kind, SgAddInputKind.username);
    expect(qr?.source, 'qr');

    final invite = sgParseAddInput('https://sargoshi.app/add?invite=sara_k');
    expect(invite?.kind, SgAddInputKind.username);
    expect(invite?.value, 'sara_k');
    expect(invite?.source, 'invite');

    final profile = sgParseAddInput('https://sargoshi.app/u/ali_123');
    expect(profile?.kind, SgAddInputKind.username);

    final contact = sgParseAddInput(
      'https://sargoshi.app/c/validtoken1234567890',
    );
    expect(contact?.kind, SgAddInputKind.contactLink);
    expect(contact?.value, 'validtoken1234567890');

    expect(sgParseAddInput('not a link'), isNull);
    expect(sgParseAddInput('https://sargoshi.app/c/short'), isNull);
    expect(sgParseAddInput('ab'), isNull);
    expect(sgInviteLink('ali_123'), 'https://sargoshi.app/add?invite=ali_123');
    expect(sgPublicProfileUrl('ali_123'), 'https://sargoshi.app/u/ali_123');
    expect(sgAddQrPayload('ali_123'), 'sargoshi://u/ali_123');

    final schemeInvite = sgParseAddInput('sargoshi://add?invite=sara_k');
    expect(schemeInvite?.kind, SgAddInputKind.username);
    expect(schemeInvite?.value, 'sara_k');
    expect(schemeInvite?.source, 'invite');
    final schemeLink = sgParseAddInput('sargoshi://c/validtoken1234567890');
    expect(schemeLink?.kind, SgAddInputKind.contactLink);
    expect(schemeLink?.value, 'validtoken1234567890');
    expect(
      sgNormalizeDeepLinkRoute('/add?invite=sara_k'),
      '/add?invite=sara_k',
    );
    expect(sgNormalizeDeepLinkRoute('sargoshi://u/ali_123'), '/u/ali_123');
    expect(
      sgNormalizeDeepLinkRoute('sargoshi://add?invite=sara_k'),
      '/add?invite=sara_k',
    );
    expect(
      sgNormalizeDeepLinkRoute('sargoshi://c/validtoken1234567890'),
      '/c/validtoken1234567890',
    );
    expect(
      sgNormalizeDeepLinkRoute('https://sargoshi.app/u/ali_123'),
      '/u/ali_123',
    );
    expect(sgNormalizeDeepLinkRoute('sargoshi://device-link/v1'), isNull);
    expect(sgNormalizeDeepLinkRoute('other://u/ali_123'), isNull);
    expect(sgNormalizeDeepLinkRoute(''), isNull);
  });

  test(
    'ACC-14 GRW-03 STA-04 gateway contacts client calls real HTTP routes',
    () async {
      final requests = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        final path = request.uri.path;
        requests.add('${request.method} $path');
        if (path == '/v1/profiles/ali_123') {
          request.response.write(
            jsonEncode(<String, Object?>{
              'username': 'ali_123',
              'display_name': 'Ali Raza',
            }),
          );
        } else if (path == '/v1/contacts/expiredtoken1234567890') {
          request.response.statusCode = 404;
        } else if (path == '/v1/contacts/validtoken1234567890') {
          request.response.write(
            jsonEncode(<String, Object?>{
              'username': 'ali_123',
              'display_name': 'Ali Raza',
            }),
          );
        } else if (path == '/v1/accounts/contact-link' &&
            request.method == 'GET') {
          expect(request.headers.value('authorization'), 'Bearer at_token');
          request.response.write(
            jsonEncode(<String, Object?>{
              'active': true,
              'schedule': 'weekly',
              'rotated_at': 100,
              'expires_at': 604900,
              'token': 'validtoken1234567890',
            }),
          );
        } else if (path == '/v1/accounts/contact-link' &&
            request.method == 'POST') {
          expect(request.headers.value('authorization'), 'Bearer at_token');
          expect(request.headers.value('idempotency-key'), 'idem-1');
          final body = jsonDecode(
            await utf8.decoder.bind(request).join(),
          ) as Map<String, Object?>;
          expect(body['schedule'], 'monthly');
          request.response.statusCode = 201;
          request.response.write(
            jsonEncode(<String, Object?>{
              'generation': 2,
              'active': true,
              'schedule': 'monthly',
              'rotated_at': 200,
              'expires_at': 2592200,
              'token': 'newtoken1234567890ab',
            }),
          );
        } else if (path == '/v1/accounts/contact-link' &&
            request.method == 'DELETE') {
          expect(request.headers.value('authorization'), 'Bearer at_token');
          request.response.statusCode = 204;
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });
      final api = SgGatewayContactsApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(api.close);

      final preview = await api.previewProfile('ali_123');
      expect(preview.displayName, 'Ali Raza');
      final resolved = await api.resolveContactLink('validtoken1234567890');
      expect(resolved.username, 'ali_123');
      await expectLater(
        api.resolveContactLink('expiredtoken1234567890'),
        throwsA(
          isA<SgContactsException>().having(
            (error) => error.kind,
            'kind',
            SgContactsErrorKind.expired,
          ),
        ),
      );

      final link = await api.getContactLink(accessToken: 'at_token');
      expect(link.active, isTrue);
      expect(link.schedule, 'weekly');
      expect(link.url, 'https://sargoshi.app/c/validtoken1234567890');
      final rotated = await api.rotateContactLink(
        accessToken: 'at_token',
        schedule: 'monthly',
        idempotencyKey: 'idem-1',
      );
      expect(rotated.schedule, 'monthly');
      expect(rotated.token, 'newtoken1234567890ab');
      await api.revokeContactLink(accessToken: 'at_token');

      expect(requests, contains('GET /v1/profiles/ali_123'));
      expect(requests, contains('GET /v1/contacts/validtoken1234567890'));
      expect(requests, contains('POST /v1/accounts/contact-link'));
      expect(requests, contains('DELETE /v1/accounts/contact-link'));
    },
  );

  test(
    'GRW-03 Play Install Referrer keeps invite targets through install',
    () async {
      final encoded = sgParseInstallReferrer(
        'utm_source%3Dgoogle-play%26invite%3Dsara_k',
      )!;
      expect(encoded.kind, SgAddInputKind.username);
      expect(encoded.value, 'sara_k');
      expect(encoded.source, 'invite');

      final plain = sgParseInstallReferrer('invite=ali_123')!;
      expect(plain.value, 'ali_123');

      final fullUrl = sgParseInstallReferrer(
        Uri.encodeQueryComponent('https://sargoshi.app/add?invite=sara_k'),
      )!;
      expect(fullUrl.kind, SgAddInputKind.username);
      expect(fullUrl.value, 'sara_k');

      final linked = sgParseInstallReferrer(
        'link=${Uri.encodeQueryComponent('https://sargoshi.app/c/validtoken1234567890')}',
      )!;
      expect(linked.kind, SgAddInputKind.contactLink);
      expect(linked.value, 'validtoken1234567890');

      expect(sgParseInstallReferrer('utm_source=google-play'), isNull);
      expect(sgParseInstallReferrer('invite=bad name'), isNull);

      expect(sgPendingInviteValue(encoded), 'invite:sara_k');
      expect(sgPendingInviteValue(linked), 'c:validtoken1234567890');
      expect(sgParsePendingInvite('invite:sara_k')!.value, 'sara_k');
      expect(sgParsePendingInvite('c:validtoken1234567890')!.kind,
          SgAddInputKind.contactLink);
      expect(sgParsePendingInvite('none'), isNull);
      expect(sgParsePendingInvite('invite:bad name'), isNull);
      expect(sgRouteForInviteInput(encoded), '/add?invite=sara_k');
      expect(sgRouteForInviteInput(linked), '/c/validtoken1234567890');
      expect(
        sgNormalizeDeepLinkRoute(sgRouteForInviteInput(encoded)),
        '/add?invite=sara_k',
      );
    },
  );

  test(
    'ACC-02 contacts service previews, stores and removes contacts',
    () async {
      final store = FakeContactsStore();
      final service = testContactsService(store: store);
      final input = sgParseAddInput('https://sargoshi.app/u/sara_k')!;
      final preview = await service.preview(input);
      await service.addFromPreview(preview, input.source);
      expect(store.contacts.single.username, 'sara_k');
      expect(store.contacts.single.addedAtMs, 1700000000000);
      expect((await service.contacts()).single.displayName, 'Sara Khan');
      await service.removeContact('sara_k');
      expect(await service.contacts(), isEmpty);
    },
  );
}
