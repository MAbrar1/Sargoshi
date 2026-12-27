// @summary Riverpod providers for contacts: gateway contacts API, encrypted contacts store and contacts service.
// SG:ACC-02 — contacts service with safe preview and local encrypted store.
// SG:ACC-14 — rotating contact link management.
// SG:GRW-03 — invite link and card service.
// SG:ACC-11 — encrypted contact-notes sync service.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_contact_notes_sync.dart';
import '../../../data/sg_contacts.dart';
import '../../../data/sg_database_providers.dart';
import '../../security/application/sg_account_security_providers.dart';

class _UnavailableContactsStore implements SgContactsStore {
  @override
  Future<void> add(SgContact contact) async => throw StateError('Contacts store is unavailable');

  @override
  Future<List<SgContact>> list() async => const <SgContact>[];

  @override
  Future<void> updateNotes({
    required String username,
    required String? nickname,
    required String? privateNote,
    required int updatedAtMs,
  }) async => throw StateError('Contacts store is unavailable');

  @override
  Future<void> remove(String username) async => throw StateError('Contacts store is unavailable');
}

final sgContactsApiProvider = Provider<SgContactsApi>((ref) {
  final api = SgGatewayContactsApi();
  ref.onDispose(api.close);
  return api;
});

final sgContactsStoreProvider = Provider<SgContactsStore>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  return runtime == null
      ? _UnavailableContactsStore()
      : RuntimeSgContactsStore(runtime);
});

final sgContactsServiceProvider = Provider<SgContactsService>((ref) {
  return SgContactsService(
    api: ref.read(sgContactsApiProvider),
    store: ref.read(sgContactsStoreProvider),
  );
});

final sgContactNotesBackupApiProvider = Provider<SgContactNotesBackupApi>((ref) {
  final api = SgGatewayContactNotesApi();
  ref.onDispose(api.close);
  return api;
});

/// Encrypted contact-notes sync, or null when the database is unavailable.
/// SG:ACC-11
final sgContactNotesSyncProvider = Provider<SgContactNotesSync?>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null) return null;
  final recovery = ref.read(sgRecoveryKeyServiceProvider);
  return SgContactNotesSync(
    store: ref.read(sgContactsStoreProvider),
    api: ref.read(sgContactNotesBackupApiProvider),
    seal: (phrase, payload) =>
        recovery.sealArchive(phrase: phrase, payload: payload),
    open: (phrase, archive) =>
        recovery.openArchive(phrase: phrase, archive: archive),
  );
});
