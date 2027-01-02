// @summary Incoming message notification delivery gate: suppresses notifications when every Space of the chat is muted or inside its after-hours window, and dispatches a real Android local notification through the platform channel.
// SG:SPC-01 — Space notification profiles gate incoming message notifications.
// SG:STE-32 — muted and after-hours Spaces suppress notifications; a chat in several Spaces notifies through any Space that allows it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sg_database.dart';
import 'sg_messaging_models.dart';
import 'sg_spaces_models.dart';

/// Longest text placed in a notification body.
const int sgNotificationBodyMax = 140;

/// Local notification bridge for incoming messages. SG:SPC-01 STE-32
abstract interface class SgMessageNotifier {
  Future<void> notifyIncoming({
    required String chatId,
    required String messageId,
    required String title,
    required String body,
  });
}

/// Android host notifier over `app.sargoshi/platform`. Non-Android hosts
/// ignore the call. SG:SPC-01
class MethodChannelSgMessageNotifier implements SgMessageNotifier {
  const MethodChannelSgMessageNotifier();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<void> notifyIncoming({
    required String chatId,
    required String messageId,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('notifyMessage', <String, Object>{
        'id': sgMessageNotificationId(messageId),
        'chatId': chatId,
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Non-Android hosts have no notification service.
    } on PlatformException {
      // A refused notification never blocks storing the message.
    }
  }
}

/// Stable positive notification id for one message id. SG:SPC-01
int sgMessageNotificationId(String messageId) {
  var hash = 0;
  for (final unit in messageId.codeUnits) {
    hash = ((hash * 31) + unit) & 0x3fffffff;
  }
  return hash == 0 ? 1 : hash;
}

/// True when an incoming message in [chatId] may show a notification at
/// [nowMs]. Reads the chat's Spaces, their lock is irrelevant here, and the
/// notification profile decides: muted suppresses every time, after hours
/// suppresses inside its window, all always allows. SG:SPC-01 STE-32
Future<bool> sgChatAllowsNotification(
  SgDatabase db,
  String chatId, {
  required int nowMs,
}) async {
  final links = await (db.select(
    db.chatSpaces,
  )..where((t) => t.chatId.equals(chatId))).get();
  Set<String> spaceIds;
  if (links.isNotEmpty) {
    spaceIds = links.map((link) => link.spaceId).toSet();
  } else {
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    spaceIds = <String>{chat?.spaceId ?? sgPersonalSpaceId};
  }
  final rows = await (db.select(
    db.spaces,
  )..where((t) => t.id.isIn(spaceIds))).get();
  if (rows.isEmpty) return true;
  final spaces = rows
      .map(
        (row) => SgSpace(
          id: row.id,
          name: row.name,
          icon: row.icon,
          color: row.color,
          sortOrder: row.sortOrder,
          builtin: row.builtin,
          locked: row.locked,
          notifyProfile: SgSpaceNotifyProfileWire.fromWire(row.notifyProfile),
          quietStartMin: row.quietStartMin,
          quietEndMin: row.quietEndMin,
          createdAtMs: row.createdAtMs,
          updatedAtMs: row.updatedAtMs,
        ),
      )
      .toList(growable: false);
  return sgSpacesAllowNotification(spaces, nowMs);
}

/// Delivery check and dispatch for one incoming content message. Returns true
/// when a notification was sent. Silent messages, deleted chats and chats
/// whose every Space is quiet at [nowMs] do not notify. SG:SPC-01 STE-32
Future<bool> sgDeliverIncomingNotification({
  required SgDatabase db,
  required SgMessageNotifier notifier,
  required String chatId,
  required SgStoredMessage message,
  required String senderUsername,
  required int nowMs,
}) async {
  if (message.direction != SgMessageDirection.incoming) return false;
  if (message.silent) return false;
  if (message.kind != SgMessageKind.text &&
      message.kind != SgMessageKind.contact &&
      message.kind != SgMessageKind.voice) {
    return false;
  }
  if (message.hidden) return false;
  if (!await sgChatAllowsNotification(db, chatId, nowMs: nowMs)) return false;
  final chat = await (db.select(
    db.chats,
  )..where((t) => t.id.equals(chatId))).getSingleOrNull();
  final title = (chat?.title ?? '').trim().isNotEmpty
      ? chat!.title!.trim()
      : senderUsername;
  final preview = message.kind == SgMessageKind.text
      ? message.body.replaceAll(RegExp(r'\s+'), ' ').trim()
      : '';
  final body = preview.length > sgNotificationBodyMax
      ? preview.substring(0, sgNotificationBodyMax)
      : preview;
  await notifier.notifyIncoming(
    chatId: chatId,
    messageId: message.id,
    title: title,
    body: body,
  );
  return true;
}

final sgMessageNotifierProvider = Provider<SgMessageNotifier>(
  (ref) => const MethodChannelSgMessageNotifier(),
);
