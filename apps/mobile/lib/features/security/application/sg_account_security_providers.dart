// @summary Riverpod providers for account security: recovery key service, account security store, passkey platform and recovery sign-in gateway client.
// SG:ACC-13 — recovery key service and gateway sign-in client for SCR-008.
// SG:ACC-07 — passkey platform for SCR-018.
// SG:ACC-20 — security key platform for SCR-018.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_account_security.dart';
import '../../../platform/sg_passkey_platform.dart';
import '../../../platform/sg_platform_bridge.dart';

final sgAccountSecurityStoreProvider = Provider<SgAccountSecurityStore>((ref) {
  return BridgeSgAccountSecurityStore(ref.read(sgPlatformBridgeProvider));
});

final sgRecoveryKeyServiceProvider = Provider<SgRecoveryKeyService>((ref) {
  return SgRecoveryKeyService();
});

final sgRecoverySignInApiProvider = Provider<SgRecoverySignInApi>((ref) {
  final api = SgGatewayRecoverySignInApi();
  ref.onDispose(api.close);
  return api;
});

final sgPasskeyPlatformProvider = Provider<SgPasskeyPlatform>((ref) {
  return const MethodChannelSgPasskeyPlatform();
});
