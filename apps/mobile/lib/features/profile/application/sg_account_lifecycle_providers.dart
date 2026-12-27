// @summary Riverpod providers for account lifecycle: gateway API client and service wired to the Recovery Kit seal and encrypted database support directory.
// SG:ACC-05 SG:ACC-15 SG:ACC-18
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_account_lifecycle.dart';
import '../../../data/sg_database_providers.dart';
import '../../security/application/sg_account_security_providers.dart';

final sgAccountLifecycleApiProvider = Provider<SgAccountLifecycleApi>((ref) {
  final api = SgGatewayAccountLifecycleApi();
  ref.onDispose(api.close);
  return api;
});

/// Account lifecycle service, or null when the encrypted runtime is not ready.
final sgAccountLifecycleServiceProvider =
    Provider<SgAccountLifecycleService?>((ref) {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      if (runtime == null) return null;
      final recovery = ref.read(sgRecoveryKeyServiceProvider);
      return SgAccountLifecycleService(
        api: ref.read(sgAccountLifecycleApiProvider),
        seal: (phrase, payload) =>
            recovery.sealArchive(phrase: phrase, payload: payload),
        exportDirectory: runtime.supportDirectory,
      );
    });
