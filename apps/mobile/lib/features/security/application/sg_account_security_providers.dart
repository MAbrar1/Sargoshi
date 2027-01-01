// @summary Riverpod providers for account security: recovery key service, stable phrase vault, passkey platform, server passkey client, recovery sign-in client and device-link service.
// SG:ACC-13 — recovery key service and gateway sign-in client for SCR-008.
// SG:ACC-07 — passkey platform and server-verified passkey client for SCR-018.
// SG:ACC-20 — security key platform and server passkey client for SCR-018.
// SG:ACC-12 — device linking service for new-device approval.
// SG:BKP-04 — stable recovery phrase vault in the encrypted database.
// SG:ACC-16 — remote wipe applier reads the pending wipe and clears local data.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_account_security.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_device_linking.dart';
import '../../../data/sg_remote_wipe.dart';
import '../../../platform/sg_crypto_bridge.dart';
import '../../../platform/sg_passkey_platform.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../../platform/sg_wipe_keys.dart';
import '../../profile/application/sg_profile_providers.dart';

final sgAccountSecurityStoreProvider = Provider<SgAccountSecurityStore>((ref) {
  return BridgeSgAccountSecurityStore(ref.read(sgPlatformBridgeProvider));
});

final sgRecoveryKeyServiceProvider = Provider<SgRecoveryKeyService>((ref) {
  return SgRecoveryKeyService();
});

final sgRecoveryKeyVaultProvider = Provider<SgRecoveryKeyVault?>((ref) {
  final runtime = ref.read(sgDatabaseRuntimeProvider);
  return runtime == null ? null : RuntimeSgRecoveryKeyVault(runtime);
});

final sgRecoverySignInApiProvider = Provider<SgRecoverySignInApi>((ref) {
  final api = SgGatewayRecoverySignInApi();
  ref.onDispose(api.close);
  return api;
});

final sgPasskeyPlatformProvider = Provider<SgPasskeyPlatform>((ref) {
  return const MethodChannelSgPasskeyPlatform();
});

final sgPasskeyApiProvider = Provider<SgPasskeyApi>((ref) {
  final api = SgGatewayPasskeyApi();
  ref.onDispose(api.close);
  return api;
});

final sgDeviceLinkApiProvider = Provider<SgDeviceLinkApi>((ref) {
  final api = SgGatewayDeviceLinkApi();
  ref.onDispose(api.close);
  return api;
});

final sgDeviceLinkServiceProvider = Provider<SgDeviceLinkService>((ref) {
  return RuntimeSgDeviceLinkService(
    api: ref.read(sgDeviceLinkApiProvider),
    crypto: const SgCryptoBridge(),
  );
});

/// Applies a pending remote wipe on the next connection, or null before the
/// encrypted database is open. SG:ACC-16
final sgRemoteWipeApplierProvider = Provider<SgRemoteWipeApplier?>((ref) {
  final store = ref.watch(sgAccountsStoreProvider);
  if (store == null) return null;
  return RuntimeSgRemoteWipeApplier(
    deviceLinkService: ref.read(sgDeviceLinkServiceProvider),
    accountsStore: store,
    bridge: ref.read(sgPlatformBridgeProvider),
    wipeKeys: ref.read(sgWipeKeysProvider),
  );
});
