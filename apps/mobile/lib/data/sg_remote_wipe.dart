// @summary Remote wipe applier ACC-16: reads a pending signed wipe on the next connection, acknowledges it with a signed receipt, erases local data and leaves the ALR-20 notice.
// SG:ACC-16 — remote wipe applies on the next connection after the undo window and returns a signed receipt.
// SG:ALR-20 — after the wipe, the next open shows the signed-out-and-wiped notice.
import '../platform/sg_platform_bridge.dart';
import '../platform/sg_wipe_keys.dart';
import 'sg_accounts_store.dart';
import 'sg_device_linking.dart';
import 'sg_identity_store.dart';

abstract interface class SgRemoteWipeApplier {
  Future<bool> applyIfPending(SgLocalIdentity account);
}

class RuntimeSgRemoteWipeApplier implements SgRemoteWipeApplier {
  RuntimeSgRemoteWipeApplier({
    required this.deviceLinkService,
    required this.accountsStore,
    required this.bridge,
    required this.wipeKeys,
  });

  final SgDeviceLinkService deviceLinkService;
  final SgAccountsStore accountsStore;
  final SgPlatformBridge bridge;
  final SgWipeKeys wipeKeys;

  @override
  Future<bool> applyIfPending(SgLocalIdentity account) async {
    final identitySecret = account.identitySecret;
    if (identitySecret == null || identitySecret.isEmpty) return false;
    final wipe = await deviceLinkService.pendingWipe(
      accessToken: account.accessToken,
    );
    if (wipe == null || !wipe.undoExpired) return false;
    await deviceLinkService.acknowledgeWipe(
      accessToken: account.accessToken,
      identitySecret: identitySecret,
      wipeId: wipe.wipeId,
      deviceId: account.deviceId,
    );
    await accountsStore.clearForWipe();
    await wipeKeys.clearLocalKeys();
    await bridge.writeSetting(SgSettingKeys.wipedNotice, 'pending');
    await bridge.writeSetting(SgSettingKeys.pendingInvite, 'none');
    return true;
  }
}
