// @summary Outbox delivery worker: strict per-chat FIFO send, idempotent retry with jittered backoff, permanent-failure handling and 30-day undelivered expiry.
// SG:ENG-28 — transport and outbox delivery: idempotent retry, per-chat ordering, offline queue and 30-day "Not delivered" expiry.
// SG:PRF-05 — outbox rows are read from and acknowledged in the encrypted database atomically with the message row.
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'sg_database.dart';
import 'sg_transport.dart';

/// Age after which an unsent outbox entry is marked undelivered.
const int sgOutboxMaxAgeMs = 30 * 24 * 60 * 60 * 1000;

/// Relay destination for one local chat.
class SgOutboxTarget {
  const SgOutboxTarget({required this.username, required this.deviceId});

  final String username;
  final String deviceId;
}

/// Resolves a local chat id to the recipient username and device. The
/// contacts and session layers supply the real resolver.
typedef SgOutboxTargetResolver =
    Future<SgOutboxTarget?> Function(String chatId);

/// Result of one delivery pass.
class SgDeliveryPass {
  const SgDeliveryPass({
    required this.sent,
    required this.deferred,
    required this.failed,
    required this.expired,
    this.waitingForWifi = 0,
    this.lastPermanentStatus,
    this.lastTransientReason,
  });

  final int sent;
  final int deferred;
  final int failed;
  final int expired;

  /// Large items waiting for a Wi-Fi connection. SG:MSG-09
  final int waitingForWifi;

  /// Last permanent HTTP status from a failed send, when one failed.
  final int? lastPermanentStatus;

  /// Last transient failure reason, when one was deferred.
  final String? lastTransientReason;

  bool get didWork =>
      sent > 0 || deferred > 0 || failed > 0 || expired > 0;
}

/// Delivers queued outbox entries. One entry per chat is attempted at a time,
/// oldest first, so sender order is preserved even across retries. Each retry
/// reuses the message id as the idempotency key.
class SgOutboxDelivery {
  SgOutboxDelivery({
    required this.db,
    required this.sender,
    required this.targetResolver,
    int Function()? clockMs,
    this.backoff = const SgBackoffPolicy(),
    Random? random,
    this.isWifi,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final SgDatabase db;
  final SgRelaySender sender;
  final SgOutboxTargetResolver targetResolver;
  final int Function() clockMs;
  final SgBackoffPolicy backoff;
  final Random _random;

  /// Reports whether the current network is Wi-Fi; null treats it as Wi-Fi.
  final bool Function()? isWifi;

  /// Runs one delivery pass over all pending outbox entries.
  Future<SgDeliveryPass> deliverDue() async {
    final now = clockMs();
    var expired = 0;
    var sent = 0;
    var deferred = 0;
    var failed = 0;
    var waitingForWifi = 0;
    int? lastPermanentStatus;
    String? lastTransientReason;
    final entries = await db.pendingOutbox();
    final blockedChats = <String>{};
    final onWifi = isWifi?.call() ?? true;
    for (final entry in entries) {
      if (blockedChats.contains(entry.chatId)) continue;
      if (now - entry.createdAt >= sgOutboxMaxAgeMs) {
        await db.failOutgoingMessage(entry.messageId, nowMs: now);
        expired++;
        continue;
      }
      // Entries for one chat are ordered by sort order and then oldest first.
      // If the oldest entry cannot be sent now, every later entry of that chat
      // waits.
      if (entry.nextAttemptAt > now) {
        blockedChats.add(entry.chatId);
        continue;
      }
      if (entry.wifiOnly && !onWifi) {
        waitingForWifi++;
        blockedChats.add(entry.chatId);
        continue;
      }
      final target = await targetResolver(entry.chatId);
      if (target == null) {
        await _defer(entry, now);
        deferred++;
        lastTransientReason = 'no_target';
        blockedChats.add(entry.chatId);
        continue;
      }
      try {
        await sender.sendEnvelope(
          username: target.username,
          deviceId: target.deviceId,
          messageId: entry.messageId,
          payload: Uint8List.fromList(entry.payload),
        );
        await db.acknowledgeOutgoingMessage(entry.messageId, nowMs: clockMs());
        sent++;
      } on SgPermanentSendError catch (error) {
        await db.failOutgoingMessage(entry.messageId, nowMs: clockMs());
        failed++;
        lastPermanentStatus = error.statusCode;
        blockedChats.add(entry.chatId);
      } on SgTransientSendError catch (error) {
        await _defer(entry, now);
        deferred++;
        lastTransientReason = error.reason;
        blockedChats.add(entry.chatId);
      }
    }
    return SgDeliveryPass(
      sent: sent,
      deferred: deferred,
      failed: failed,
      expired: expired,
      waitingForWifi: waitingForWifi,
      lastPermanentStatus: lastPermanentStatus,
      lastTransientReason: lastTransientReason,
    );
  }

  Future<void> _defer(OutboxEntry entry, int now) async {
    final attempts = entry.attempts + 1;
    final computed = backoff.delayFor(attempts, _random);
    await db.deferOutboxEntry(
      entry.messageId,
      attempts: attempts,
      nextAttemptAt: now + computed.inMilliseconds,
    );
  }

  /// Delivers repeatedly with a short pause until the outbox is empty or
  /// [maxPasses] is reached. Used while the app is foregrounded.
  Future<int> drain({
    int maxPasses = 100,
    Duration idlePause = const Duration(milliseconds: 200),
  }) async {
    var total = 0;
    for (var pass = 0; pass < maxPasses; pass++) {
      final result = await deliverDue();
      total += result.sent;
      if (!result.didWork) break;
      if (result.deferred > 0 || result.expired > 0) {
        await Future<void>.delayed(idlePause);
      }
    }
    return total;
  }
}
