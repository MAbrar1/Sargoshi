// @summary Riverpod providers for P07A-S06 organisation: repository, burner API, starred, saved, personas, chat info and media gallery controllers.
// SG:ORG-03 ORG-04 PER-01 PER-02 STA-05 STA-06 SCR-031 SCR-032 SCR-037 SCR-038 SCR-039
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_database_providers.dart';
import '../../../data/sg_organisation.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../data/sg_ratchet_sealer.dart';
import '../../../platform/sg_quick_capture.dart';
import '../../profile/application/sg_profile_providers.dart';
import 'sg_organisation_controller.dart';

/// Real organisation repository over the encrypted database. SG:ORG-03 ORG-04 ORG-06 ORG-08 PER-01 PER-02
final sgOrganisationBackendProvider = FutureProvider<SgOrganisationBackend?>((ref) async {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null || !runtime.isStarted) return null;
  final repository = SgOrganisationRepository(openDatabase: runtime.database);
  ref.onDispose(() {
    unawaited(repository.close());
  });
  return repository;
});

/// Real gateway burner client when an account token exists. SG:PER-02
final sgBurnerApiProvider = FutureProvider<SgBurnerApi?>((ref) async {
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (account == null) return null;
  final api = SgGatewayBurnerApi(
    baseUri: sgDefaultGatewayBaseUri(),
    accessToken: account.accessToken,
  );
  ref.onDispose(api.close);
  return api;
});

/// Starred messages controller for SCR-037. SG:ORG-03
final sgStarredControllerProvider = FutureProvider.autoDispose<SgStarredController?>((ref) async {
  final backend = await ref.watch(sgOrganisationBackendProvider.future);
  if (backend == null) return null;
  final controller = SgStarredController(backend: backend);
  await controller.load();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Saved Messages controller for SCR-038. SG:ORG-04
final sgSavedControllerProvider = FutureProvider.autoDispose<SgSavedController?>((ref) async {
  final backend = await ref.watch(sgOrganisationBackendProvider.future);
  if (backend == null) return null;
  final controller = SgSavedController(
    backend: backend,
    capture: const MethodChannelSgQuickCapture(),
  );
  await controller.load();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Personas and burner usernames controller for SCR-039. SG:PER-01 PER-02
final sgPersonasControllerProvider = FutureProvider.autoDispose<SgPersonasController?>((ref) async {
  final backend = await ref.watch(sgOrganisationBackendProvider.future);
  if (backend == null) return null;
  final api = await ref.watch(sgBurnerApiProvider.future);
  final controller = SgPersonasController(backend: backend, api: api);
  await controller.load();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Chat info controller for SCR-031. SG:SCR-031
final sgChatInfoControllerProvider = FutureProvider.autoDispose
    .family<SgChatInfoController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgOrganisationBackendProvider.future);
      if (backend == null) return null;
      final controller = SgChatInfoController(
        backend: backend,
        chatId: chatId,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Chat media gallery controller for SCR-032. SG:SCR-032
final sgMediaGalleryControllerProvider = FutureProvider.autoDispose
    .family<SgMediaGalleryController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgOrganisationBackendProvider.future);
      if (backend == null) return null;
      final controller = SgMediaGalleryController(
        backend: backend,
        chatId: chatId,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });
