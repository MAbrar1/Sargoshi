// @summary Riverpod providers for profile, status and username: encrypted identity store, gateway username client and Android media platform, plus local account, profile and status futures.
// SG:ACC-06 — profile state loaded from the encrypted store.
// SG:ACC-10 — gateway username check and change client.
// SG:ACC-22 — platform bridge for photo, audio, save, share and print.
// SG:EXP-06 — current status provider for the home shell and status sheet.
// SG:ACC-08 — multi-account list and switch store for the account switcher sheet.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_accounts_store.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_identity_api.dart';
import '../../../data/sg_identity_revision.dart';
import '../../../data/sg_identity_store.dart';
import '../../../data/sg_profile_models.dart';
import '../../../platform/sg_identity_platform.dart';

final sgIdentityStoreProvider = Provider<SgIdentityStore?>((ref) {
  // Wake this provider when identity changes or the database finishes its
  // first start, so the cached shell does not start heavy services.
  ref.watch(sgIdentityRevisionProvider);
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null || !runtime.isStarted) return null;
  return RuntimeSgIdentityStore(runtime);
});

final sgIdentityApiProvider = Provider<SgIdentityApi>((ref) {
  final api = SgGatewayIdentityApi();
  ref.onDispose(api.close);
  return api;
});

final sgIdentityPlatformProvider = Provider<SgIdentityPlatform>(
  (ref) => const MethodChannelSgIdentityPlatform(),
);

/// Increments after stored identity changes so dependent providers reload.
final sgIdentityRevisionProvider = StreamProvider<int>((ref) {
  return sgIdentityRevisionStream();
});

/// Loads the signed-up local account, or null before sign-up.
final sgLocalAccountProvider = FutureProvider<SgLocalIdentity?>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(sgIdentityRevisionProvider);
    final store = ref.watch(sgIdentityStoreProvider);
    if (store == null) return null;
    try {
      return await store.loadAccount();
    } on SgIdentityException {
      rethrow;
    } on Object {
      throw const SgIdentityException(SgIdentityErrorKind.server);
    }
  },
);

/// Encrypted accounts store for the switcher. SG:ACC-08
final sgAccountsStoreProvider = Provider<SgAccountsStore?>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null || !runtime.isStarted) return null;
  return RuntimeSgAccountsStore(runtime);
});

/// Every local account on this device, ordered by row id. SG:ACC-08
final sgAccountsProvider = FutureProvider<List<SgLocalIdentity>>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(sgIdentityRevisionProvider);
    final store = ref.watch(sgAccountsStoreProvider);
    if (store == null) return const <SgLocalIdentity>[];
    return store.loadAccounts();
  },
);

/// Loads the saved profile, or safe defaults from the local account.
final sgProfileProvider = FutureProvider<SgProfile?>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sgIdentityRevisionProvider);
  final store = ref.watch(sgIdentityStoreProvider);
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (store == null || account == null) return null;
  try {
    final saved = await store.loadProfile();
    if (saved == null) {
      return SgProfile.defaults(
        username: account.username,
        displayName: account.displayName,
      );
    }
    return saved.copyWith(username: account.username);
  } on SgIdentityException {
    rethrow;
  } on Object {
    throw const SgIdentityException(SgIdentityErrorKind.server);
  }
});

/// Loads the current status row, or null when none is set.
final sgStatusProvider = FutureProvider<SgStatus?>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sgIdentityRevisionProvider);
  final store = ref.watch(sgIdentityStoreProvider);
  if (store == null) return null;
  try {
    return await store.loadStatus();
  } on SgIdentityException {
    rethrow;
  } on Object {
    throw const SgIdentityException(SgIdentityErrorKind.server);
  }
});
