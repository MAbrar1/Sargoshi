// @summary Riverpod providers for account lifecycle: gateway API, encrypted data export service and server alert sync (SG:ACC-05, SG:ACC-15, SG:ACC-18, SG:ALR-01, SG:ALR-03, SG:ALR-07).
// SG:ACC-05 — deletion status and requests.
// SG:ACC-15 — data export archive service.
// SG:ACC-18 — inactive account settings.
// SG:ALR-01 SG:ALR-03 SG:ALR-07 — server alert sync.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_account_lifecycle.dart';
import '../../../data/sg_database_runtime.dart';
import '../../security/application/sg_account_security_providers.dart';

/// Gateway client for account lifecycle routes. SG:ACC-05 SG:ACC-15 SG:ACC-18
final sgAccountLifecycleApiProvider = Provider<SgAccountLifecycleApi>((ref) {
  final api = SgGatewayAccountLifecycleApi();
  ref.onDispose(api.close);
  return api;
});

/// Encrypted data export service using the Recovery Kit backup key. SG:ACC-15
final sgDataExportServiceProvider = Provider<SgDataExportService>((ref) {
  final recovery = ref.read(sgRecoveryKeyServiceProvider);
  return SgDataExportService(
    api: ref.read(sgAccountLifecycleApiProvider),
    seal: (phrase, payload) =>
        recovery.sealArchive(phrase: phrase, payload: payload),
  );
});

/// Pulls server alerts into the local alert log. SG:ALR-01 SG:ALR-03 SG:ALR-07
final sgServerAlertSyncProvider =
    Provider<
      Future<List<SgServerAlert>> Function({
        required String accessToken,
        required SgDatabaseRuntime runtime,
      })
    >((ref) {
      final api = ref.read(sgAccountLifecycleApiProvider);
      return ({required accessToken, required runtime}) => sgSyncServerAlerts(
        api: api,
        accessToken: accessToken,
        runtime: runtime,
      );
    });
