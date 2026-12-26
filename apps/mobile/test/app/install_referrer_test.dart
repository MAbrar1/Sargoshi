// @summary Widget tests for GRW-03 deferred invite deep links: a Play Install Referrer or stored pending invite opens the add-friend screen once an account exists.
// SG:GRW-03 SG:ACC-02 SG:SCR-009
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/contacts/application/sg_contacts_providers.dart';
import 'package:sargoshi/features/contacts/presentation/add_friend_screen.dart';
import 'package:sargoshi/platform/sg_install_referrer.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_contacts_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

class _FakeInstallReferrer implements SgInstallReferrerPlatform {
  _FakeInstallReferrer(this.referrer);

  String? referrer;
  int calls = 0;

  @override
  Future<String?> readReferrer() async {
    calls++;
    return referrer;
  }
}

void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  testWidgets(
    'GRW-03 Play Install Referrer opens add friend for a signed-in account',
    (tester) async {
      _bigView(tester);
      final bridge = RecordingPlatformBridge();
      final api = FakeContactsApi();
      final referrer = _FakeInstallReferrer(
        'utm_source%3Dgoogle-play%26invite%3Dsara_k',
      );
      await tester.pumpWidget(
        sgTestScope(
          bridge: bridge,
          overrides: <Override>[
            ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
            sgContactsServiceProvider.overrideWithValue(
              testContactsService(api: api),
            ),
            sgInstallReferrerPlatformProvider.overrideWithValue(referrer),
          ],
          child: const SargoshiApp(),
        ),
      );
      await _settle(tester);
      expect(referrer.calls, 1);
      expect(bridge.writes[SgSettingKeys.pendingInvite], 'none');
      expect(find.byType(SgAddFriendScreen), findsOneWidget);
      expect(api.previewCalls, <String>['sara_k']);
      expect(find.byKey(const Key('sg-add-preview')), findsOneWidget);
    },
  );

  testWidgets(
    'GRW-03 pending invite waits for the first account then opens add friend',
    (tester) async {
      _bigView(tester);
      final bridge = RecordingPlatformBridge(
        settings: <String, String?>{
          SgSettingKeys.pendingInvite: 'invite:ali_123',
        },
      );
      final referrer = _FakeInstallReferrer('invite=sara_k');
      final account = Completer<SgLocalIdentity?>();
      await tester.pumpWidget(
        sgTestScope(
          bridge: bridge,
          overrides: <Override>[
            ...sgSecurityOverrides(
              accountLoader: () => account.future,
            ),
            sgContactsServiceProvider.overrideWithValue(
              testContactsService(api: FakeContactsApi()),
            ),
            sgInstallReferrerPlatformProvider.overrideWithValue(referrer),
          ],
          child: const SargoshiApp(),
        ),
      );
      await _settle(tester);
      expect(referrer.calls, 0);
      expect(find.byType(SgAddFriendScreen), findsNothing);
      expect(
        bridge.settings[SgSettingKeys.pendingInvite],
        'invite:ali_123',
      );

      account.complete(testIdentity(username: 'me_user'));
      await _settle(tester);
      expect(find.byType(SgAddFriendScreen), findsOneWidget);
      expect(bridge.writes[SgSettingKeys.pendingInvite], 'none');
    },
  );
}
