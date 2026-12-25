// @summary Riverpod providers for the registration lock screen: real gateway client and persisted status store.
// SG:ACC-09 — gateway registration lock client and local status store for SCR-017.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_registration_lock.dart';
import '../../../platform/sg_platform_bridge.dart';

final sgRegistrationLockApiProvider = Provider<SgRegistrationLockApi>((ref) {
  final api = SgGatewayRegistrationLockApi();
  ref.onDispose(api.close);
  return api;
});

final sgRegistrationLockStoreProvider = Provider<SgRegistrationLockStore>((
  ref,
) {
  return BridgeSgRegistrationLockStore(ref.read(sgPlatformBridgeProvider));
});
