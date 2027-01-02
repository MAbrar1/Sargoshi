// @summary Riverpod providers for messaging: real sealed outbox repository, chat controllers and waiting-queue controller.
// SG:MSG-02 — mention candidates come from saved contacts; recents come from the platform bridge.
// SG:MSG-09 — production outbox uses the real HTTP relay sender and sealed ratchet envelopes.
// SG:NET-06 — queue controller provider for /chats/queue.
// SG:SCR-027 SG:SCR-034 — controllers for the reaction picker and queue screens.
// SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13 — chat list, folders and archived controllers.
// SG:MSG-08 — chat controllers use the real HTTP link preview fetcher on the sender phone.
// SG:MSG-10 — search backend and controllers for the in-chat sheet and the global search overlay.
// SG:ORG-01 SG:ORG-07 SG:MSG-05 — encrypted chat state and draft sync over the backup blob endpoint.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 — chat controllers receive the organisation backend for stars, pins, labels, personas and Saved Messages.
// SG:MSG-22 SG:MSG-36 — advanced search backend and controller for SCR-046.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_chat_list_repository.dart';
import '../../../data/sg_chat_state_sync.dart';
import '../../../data/sg_conversation_signals.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_messaging_repository.dart';
import '../../../data/sg_outbox_delivery.dart';
import '../../../data/sg_ratchet_sealer.dart';
import '../../../core/l10n/sg_pakistani_formats.dart';
import '../../../data/sg_search_repository.dart';
import '../../../data/sg_transport.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../security/application/sg_account_security_providers.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../data/sg_chat_management_repository.dart';
import '../../../data/sg_expression_repository.dart';
import 'sg_chat_management_controller.dart';
import '../../../data/sg_message_structure_repository.dart';
import '../../../data/sg_rule_queries.dart';
import '../../../data/sg_rules_repository.dart';
import 'sg_chat_controller.dart';
import 'sg_expression_controller.dart';
import 'sg_message_structure_controller.dart';
import 'sg_chat_list_controller.dart';
import 'sg_rules_controller.dart';
import 'sg_advanced_search_controller.dart';
import 'sg_search_controller.dart';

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
    bridge: ref.watch(sgPlatformBridgeProvider),
    selfUsername: account.username,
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
      final organisation = runtime != null && runtime.isStarted
          ? SgOrganisationRepository(openDatabase: runtime.database)
          : null;
      final rules = runtime != null && runtime.isStarted
          ? SgRulesRepository(openDatabase: runtime.database)
          : null;
      final structure = runtime != null && runtime.isStarted
          ? SgMessageStructureRepository(openDatabase: runtime.database)
          : null;
      final controller = SgChatController(
        chatId: chatId,
        backend: backend,
        bridge: bridge,
        mentionStore: BridgeMentionRecencyStore(bridge),
        mentionCandidates: candidates,
        previewFetcher: HttpLinkPreviewFetcher(),
        organisation: organisation,
        rules: rules,
        structure: structure,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Real chat list backend over the encrypted database. SG:PRF-04
final sgChatListBackendProvider = FutureProvider<SgChatListBackend?>((
  ref,
) async {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (runtime == null || !runtime.isStarted || account == null) return null;
  final repository = SgChatListRepository(openDatabase: runtime.database);
  ref.onDispose(() {
    unawaited(repository.close());
  });
  return repository;
});

/// Organisation repository for labels in the chat list. SG:ORG-08
final sgChatListOrganisationProvider = Provider<SgOrganisationBackend?>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null || !runtime.isStarted) return null;
  final repository = SgOrganisationRepository(openDatabase: runtime.database);
  ref.onDispose(() {
    unawaited(repository.close());
  });
  return repository;
});

/// Encrypted chat-state sync over the existing backup blob endpoint, or null
/// before sign-in or database start. SG:ORG-01 SG:ORG-07 SG:MSG-05
final sgChatStateSyncProvider = Provider<SgChatStateSync?>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  if (runtime == null || !runtime.isStarted) return null;
  final api = SgGatewayChatStateApi();
  ref.onDispose(api.close);
  final recovery = ref.read(sgRecoveryKeyServiceProvider);
  return SgChatStateSync(
    openDatabase: runtime.database,
    api: api,
    seal: (phrase, payload) =>
        recovery.sealArchive(phrase: phrase, payload: payload),
    open: (phrase, archive) =>
        recovery.openArchive(phrase: phrase, archive: archive),
  );
});

Future<void> Function()? _chatSyncCallback(Ref ref) {
  final runtime = ref.read(sgDatabaseRuntimeProvider);
  final sync = ref.read(sgChatStateSyncProvider);
  if (runtime == null || !runtime.isStarted || sync == null) return null;
  return () async {
    final account = await ref.read(sgLocalAccountProvider.future);
    if (account == null) return;
    final db = await runtime.database();
    final phrase = await db.recoveryPhrase();
    if (phrase == null || phrase.isEmpty) return;
    await sync.sync(accessToken: account.accessToken, phrase: phrase);
  };
}

/// Chat list controller for /chats. SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13
final sgChatListControllerProvider =
    FutureProvider.autoDispose<SgChatListController?>((ref) async {
      final backend = await ref.watch(sgChatListBackendProvider.future);
      if (backend == null) return null;
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      final controller = SgChatListController(
        backend: backend,
        bridge: ref.watch(sgPlatformBridgeProvider),
        onSync: _chatSyncCallback(ref),
        organisation: ref.watch(sgChatListOrganisationProvider),
        peekLoader: runtime != null && runtime.isStarted
            ? (chatId) async {
                final db = await runtime.database();
                return sgPeekLatestMessage(db, chatId);
              }
            : null,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Archived chats controller for /chats/archived. SG:SCR-036 ORG-01
final sgArchivedChatsControllerProvider =
    FutureProvider.autoDispose<SgChatListController?>((ref) async {
      final backend = await ref.watch(sgChatListBackendProvider.future);
      if (backend == null) return null;
      final controller = SgChatListController(
        backend: backend,
        bridge: ref.watch(sgPlatformBridgeProvider),
        archivedMode: true,
        onSync: _chatSyncCallback(ref),
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Real local FTS5 search backend over the encrypted database. SG:MSG-10
final sgSearchBackendProvider = FutureProvider<SgSearchBackend?>((ref) async {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (runtime == null || !runtime.isStarted || account == null) return null;
  final repository = SgSearchRepository(openDatabase: runtime.database);
  ref.onDispose(() {
    unawaited(repository.close());
  });
  return repository;
});

/// Global search controller for /search. SG:MSG-10 SG:SCR-030
final sgGlobalSearchControllerProvider =
    FutureProvider.autoDispose<SgSearchController?>((ref) async {
      final backend = await ref.watch(sgSearchBackendProvider.future);
      if (backend == null) return null;
      final controller = SgSearchController(backend: backend);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// In-chat search controller for SCR-029. SG:MSG-10 SG:SCR-029
final sgChatSearchControllerProvider = FutureProvider.autoDispose
    .family<SgSearchController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgSearchBackendProvider.future);
      if (backend == null) return null;
      final controller = SgSearchController(backend: backend, chatId: chatId);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Advanced search backend over the encrypted database. SG:MSG-22
final sgAdvancedSearchBackendProvider =
    FutureProvider<SgAdvancedSearchBackend?>((ref) async {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      final account = await ref.watch(sgLocalAccountProvider.future);
      if (runtime == null || !runtime.isStarted || account == null) return null;
      final repository = SgSearchRepository(openDatabase: runtime.database);
      ref.onDispose(() {
        unawaited(repository.close());
      });
      return repository;
    });

/// Advanced search controller for the SCR-046 overlay. SG:MSG-22 SG:SCR-046
final sgAdvancedSearchControllerProvider =
    FutureProvider.autoDispose<SgAdvancedSearchController?>((ref) async {
      final backend = await ref.watch(sgAdvancedSearchBackendProvider.future);
      if (backend == null) return null;
      final bridge = ref.watch(sgPlatformBridgeProvider);
      final controller = SgAdvancedSearchController(
        backend: backend,
        pakistaniFormats: await sgReadPakistaniFormats(bridge),
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Controller for the waiting-to-send queue /chats/queue. SG:NET-06
final sgWaitingQueueProvider =
    FutureProvider.autoDispose<SgWaitingQueueController?>((ref) async {
      final backend = await ref.watch(sgChatBackendProvider.future);
      if (backend == null) return null;
      final controller = SgWaitingQueueController(backend: backend);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Real rules backend over the encrypted database. SG:RSL-01 SG:RSL-02 SG:RSL-04
final sgRulesBackendProvider = FutureProvider<SgRulesBackend?>((ref) async {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  final account = await ref.watch(sgLocalAccountProvider.future);
  if (runtime == null || !runtime.isStarted || account == null) return null;
  return SgRulesRepository(openDatabase: runtime.database);
});

/// Rules controller for SCR-040 and the message rules sheet.
/// SG:RSL-01 SG:RSL-02 SG:RSL-03 SG:RSL-04 STE-02 STE-03 SCR-040 SCR-041
final sgRulesControllerProvider = FutureProvider.autoDispose
    .family<SgRulesController?, String>((ref, tag) async {
      final backend = await ref.watch(sgRulesBackendProvider.future);
      if (backend == null) return null;
      final controller = SgRulesController(backend: backend);
      if (tag.startsWith('rules:')) {
        await controller.load(chat: tag.substring('rules:'.length));
      }
      ref.onDispose(controller.dispose);
      return controller;
    });


/// Real structure backend over the encrypted database. SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30
final sgStructureBackendProvider =
    FutureProvider<SgMessageStructureBackend?>((ref) async {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      final account = await ref.watch(sgLocalAccountProvider.future);
      if (runtime == null || !runtime.isStarted || account == null) return null;
      return SgMessageStructureRepository(openDatabase: runtime.database);
    });

/// Structure controller for edit history, Keep consent and message links in
/// one chat. SG:MSG-23 SG:MSG-24 SG:MSG-30 STE-16 STE-17
final sgStructureControllerProvider = FutureProvider.autoDispose
    .family<SgStructureController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgStructureBackendProvider.future);
      if (backend == null) return null;
      final controller = SgStructureController(
        backend: backend,
        chatId: chatId,
      );
      await controller.loadSettings();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Thread controller for SCR-044. Tag format: `chatId|rootMessageId`.
/// SG:MSG-25 SCR-044
final sgThreadControllerProvider = FutureProvider.autoDispose
    .family<SgThreadController?, String>((ref, tag) async {
      final backend = await ref.watch(sgStructureBackendProvider.future);
      if (backend == null) return null;
      final parts = tag.split('|');
      if (parts.length != 2) return null;
      final controller = SgThreadController(
        backend: backend,
        chatId: parts[0],
        rootMessageId: parts[1],
      );
      await controller.load(markRead: true);
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Threads inbox controller for /chats/threads. SG:MSG-25
final sgThreadsInboxControllerProvider =
    FutureProvider.autoDispose<SgThreadsInboxController?>((ref) async {
      final backend = await ref.watch(sgStructureBackendProvider.future);
      if (backend == null) return null;
      final controller = SgThreadsInboxController(backend: backend);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Real expression backend over the encrypted database. SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11
final sgExpressionBackendProvider =
    FutureProvider<SgExpressionBackend?>((ref) async {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      final account = await ref.watch(sgLocalAccountProvider.future);
      if (runtime == null || !runtime.isStarted || account == null) return null;
      return SgExpressionRepository(openDatabase: runtime.database);
    });

/// Collections controller for SCR-045. SG:MSG-26
final sgCollectionsControllerProvider =
    FutureProvider.autoDispose<SgCollectionsController?>((ref) async {
      final backend = await ref.watch(sgExpressionBackendProvider.future);
      if (backend == null) return null;
      final controller = SgCollectionsController(backend: backend);
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Scheduled and repeating controller for SCR-043. SG:MSG-27
final sgScheduledControllerProvider = FutureProvider.autoDispose
    .family<SgScheduledController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgExpressionBackendProvider.future);
      if (backend == null) return null;
      final controller = SgScheduledController(
        backend: backend,
        chatId: chatId,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Expression controller for SCR-052 and SCR-205. SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11
final sgExpressionControllerProvider = FutureProvider.autoDispose
    .family<SgExpressionController?, String>((ref, chatId) async {
      final backend = await ref.watch(sgExpressionBackendProvider.future);
      if (backend == null) return null;
      final controller = SgExpressionController(
        backend: backend,
        chatId: chatId,
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Real chat management backend over the encrypted database.
/// SG:ORG-09 ORG-10 ORG-11 ORG-12 ORG-14 ORG-15
final sgChatManagementBackendProvider =
    FutureProvider<SgChatManagementBackend?>((ref) async {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      final account = await ref.watch(sgLocalAccountProvider.future);
      if (runtime == null || !runtime.isStarted || account == null) return null;
      final repository = SgChatManagementRepository(
        openDatabase: runtime.database,
      );
      ref.onDispose(() {
        unawaited(repository.close());
      });
      return repository;
    });

/// Chat management controller for chat lock, smart folders, mentions and
/// replies, needs-reply markers, bulk actions and clean-up.
/// SG:ORG-09 ORG-10 ORG-11 ORG-12 ORG-14 ORG-15 STE-22 STE-23 STE-24 STE-25 STE-43
final sgChatManagementControllerProvider =
    FutureProvider.autoDispose<SgChatManagementController?>((ref) async {
      final backend = await ref.watch(sgChatManagementBackendProvider.future);
      if (backend == null) return null;
      final account = await ref.watch(sgLocalAccountProvider.future);
      final controller = SgChatManagementController(
        backend: backend,
        username: account?.username ?? 'me',
      );
      await controller.load();
      ref.onDispose(controller.dispose);
      return controller;
    });
