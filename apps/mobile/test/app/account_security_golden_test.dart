// @summary Golden tests for the P06-S04 screens in dusk and amoled themes: Recovery Kit (SCR-008) and passkeys (SCR-018).
// SG:SCR-008 SG:SCR-018 SG:ACC-13 SG:ACC-20 SG:ACC-03 SG:ACC-04 SG:SCR-011 SG:SCR-012 SG:SCR-013
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_account_security.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/features/security/presentation/device_link_screen.dart';
import 'package:sargoshi/features/security/presentation/devices_screen.dart';
import 'package:sargoshi/features/security/presentation/passkey_screen.dart';
import 'package:sargoshi/features/security/presentation/recovery_key_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_profile_test_support.dart';

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-008 recovery kit golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: SgRecoveryKeyScreen(
            nowMs: () => 1700000000000,
            captureKit: (_) async => Uint8List.fromList(<int>[1]),
          ),
          themeId: themeId,
          overrides: sgSecurityOverrides(
            identityPlatform: FakeIdentityPlatform(),
            store: FakeAccountSecurityStore(
              recovery: const SgRecoveryState(
                kitSavedAtMs: 1,
                quizPassedAtMs: 2,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgRecoveryKeyScreen),
        matchesGoldenFile('goldens/recovery_key_$themeId.png'),
      );
    });

    testWidgets('SCR-018 passkeys golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: SgPasskeyScreen(nowMs: () => 1700000000000),
          themeId: themeId,
          overrides: sgSecurityOverrides(
            passkeyApi: FakePasskeyApi(
              records: const <SgPasskeyRecord>[
                SgPasskeyRecord(
                  id: 'pk-1',
                  name: 'Pixel phone',
                  kind: SgPasskeyKind.passkey,
                  createdAtMs: 1,
                  testedAtMs: 1700000000000,
                ),
                SgPasskeyRecord(
                  id: 'sk-1',
                  name: 'USB key',
                  kind: SgPasskeyKind.securityKey,
                  createdAtMs: 2,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgPasskeyScreen),
        matchesGoldenFile('goldens/passkeys_$themeId.png'),
      );
    });

    testWidgets('SCR-011 devices golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final link = FakeDeviceLinkService()
        ..devices = const <SgDeviceRecord>[
          SgDeviceRecord(
            id: 'dev-me',
            name: 'My phone',
            platform: 'android',
            appVersion: '0.1.0',
            health: 'current',
            isCurrent: true,
            lastActiveAtMs: 1700000000000,
            lastIpClass: 'local_network',
            locationClass: 'home_region',
            createdAtMs: 1680000000000,
          ),
          SgDeviceRecord(
            id: 'dev-tab',
            name: 'Old tablet',
            platform: 'desktop',
            appVersion: '0.1.0',
            health: 'healthy',
            isCurrent: false,
            lastActiveAtMs: 1700000000000,
            lastIpClass: 'local_network',
            locationClass: 'home_region',
            createdAtMs: 1690000000000,
          ),
        ]
        ..approvals = const <SgPendingApproval>[
          SgPendingApproval(
            approvalId: 'approval-1',
            deviceId: 'dev-new',
            deviceName: 'New phone',
            matchCode: '🍎🌙⭐🔥',
            signals: <String>['recent_code_request', 'active_call'],
            createdAtMs: 1,
            expiresAtMs: 2,
            locationClass: 'new_region',
          ),
        ];
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDevicesScreen(),
          themeId: themeId,
          overrides: sgSecurityOverrides(
            account: testIdentity(username: 'trusted'),
            deviceLinkService: link,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgDevicesScreen),
        matchesGoldenFile('goldens/devices_$themeId.png'),
      );
    });

    testWidgets('SCR-012 link device golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final link = FakeDeviceLinkService()
        ..approvals = const <SgPendingApproval>[
          SgPendingApproval(
            approvalId: 'approval-1',
            deviceId: 'dev-new',
            deviceName: 'New phone',
            matchCode: '🍎🌙⭐🔥',
            signals: <String>['recent_code_request'],
            createdAtMs: 1,
            expiresAtMs: 2,
          ),
        ];
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDeviceLinkScreen(),
          themeId: themeId,
          overrides: sgSecurityOverrides(
            account: testIdentity(username: 'trusted'),
            deviceLinkService: link,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgDeviceLinkScreen),
        matchesGoldenFile('goldens/device_link_$themeId.png'),
      );
    });
  }
}
