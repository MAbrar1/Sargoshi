// @summary Riverpod providers for contacts: gateway contacts API, encrypted contacts store and contacts service.
// SG:ACC-02 — contacts service with safe preview and local encrypted store.
// SG:ACC-14 — rotating contact link management.
// SG:GRW-03 — invite link and card service.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_contacts.dart';
import '../../../data/sg_database_providers.dart';

class _UnavailableContactsStore implements SgContactsStore {
  @override
  Future<void> add(SgContact contact) async => throw StateError('Contacts store is unavailable');

  @override
  Future<List<SgContact>> list() async => const <SgContact>[];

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
