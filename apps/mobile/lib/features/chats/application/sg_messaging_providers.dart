// @summary Riverpod providers for messaging: real sealed outbox repository, chat controllers and waiting-queue controller.
// SG:MSG-02 — mention candidates come from saved contacts; recents come from the platform bridge.
// SG:MSG-09 — production outbox uses the real HTTP relay sender and sealed ratchet envelopes.
// SG:NET-06 — queue controller provider for /chats/queue.
// SG:SCR-027 SG:SCR-034 — controllers for the reaction picker and queue screens.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_database_providers.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_messaging_repository.dart';
import '../../../data/sg_outbox_delivery.dart';
import '../../../data/sg_ratchet_sealer.dart';
import '../../../data/sg_transport.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../profile/application/sg_profile_providers.dart';
import 'sg_chat_controller.dart';

/// Real messaging backend, or null before sign-in or database start.
final sgChatBackendProvider = FutureProvider<SgChatBackend?>((ref) async {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (runtime == null || !runtime.isStarted || account == null) return null;
  final identity = account.identitySecret;
  if (identity == null || identity.isEmpty) return null;
  final db = await runtime.database();
  final row = await db.localAccount();
  if (row == null) return null;
  final baseUri = sgDefaultGatewayBaseUri();
  final directory = SgGatewayKeyDirectory(
    baseUri: baseUri,
    accessToken: account.accessToken,
  );
  final sealer = SgRatchetEnvelopeSealer(
    identitySecretBlob: identity,
    prekeySecretsBlob: Uint8List.fromList(row.prekeySecrets),
    sessionStore: DbMessageSessionStore(runtime.database),
    bundleFetcher: directory,
  );
  final sender = SgHttpRelaySender(
    baseUri: baseUri,
    accessToken: account.accessToken,
  );
  final repository = SgMessagingRepository(
    openDatabase: runtime.database,
    sender: sender,
    targetResolver: (chatId) async {
      try {
        final deviceId = await directory.firstDeviceId(chatId);
        if (deviceId == null) return null;
        return SgOutboxTarget(username: chatId, deviceId: deviceId);
      } on Object {
        return null;
      }
    },
    sealer: sealer,
    isWifi: () => true,
  );
  ref.onDispose(() {
    unawaited(repository.close());
    directory.close();
  });
  return repository;
});

/// Controller for one chat conversation. SG:MSG-02 SG:MSG-03 SG:MSG-18
final sgChatControllerProvider = FutureProvider.autoDispose
    .family<SgChatController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgChatBackendProvider.future);
      if (backend == null) return null;
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      var candidates = <String>[];
      if (runtime != null && runtime.isStarted) {
        final db = await runtime.database();
        candidates = (await db.listContacts())
            .map((contact) => contact.username)
            .toList(growable: false);
      }
      final bridge = ref.watch(sgPlatformBridgeProvider);
      final controller = SgChatController(
        chatId: chatId,
        backend: backend,
        bridge: bridge,
        mentionStore: BridgeMentionRecencyStore(bridge),
        mentionCandidates: candidates,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Controller for the waiting-to-send queue /chats/queue. SG:NET-06
final sgWaitingQueueProvider = FutureProvider.autoDispose<SgWaitingQueueController?>((ref) async {
      final backend = await ref.watch(sgChatBackendProvider.future);
      if (backend == null) return null;
      final controller = SgWaitingQueueController(backend: backend);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });
