// @summary Android notification channel bridge ACC-08: creates one channel per account so notification settings stay separate.
// SG:ACC-08 — per-account notification channels on the Android host.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notification channel id for an account id. SG:ACC-08
String sgAccountNotificationChannelId(String accountId) {
  final safe = accountId.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
  final clipped = safe.length > 48 ? safe.substring(0, 48) : safe;
  return 'sg_account_$clipped';
}

abstract interface class SgNotificationChannels {
  Future<void> ensureAccountChannel({
    required String channelId,
    required String accountName,
    required String description,
  });
}

class MethodChannelSgNotificationChannels implements SgNotificationChannels {
  const MethodChannelSgNotificationChannels();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<void> ensureAccountChannel({
    required String channelId,
    required String accountName,
    required String description,
  }) async {
    try {
      await _channel.invokeMethod<void>('ensureAccountChannel', <String, Object>{
        'channelId': channelId,
        'name': accountName,
        'description': description,
      });
    } on MissingPluginException {
      // Non-Android hosts have no notification channels.
    } on PlatformException {
      // Channel setup must not block account switching.
    }
  }
}

final sgNotificationChannelsProvider = Provider<SgNotificationChannels>(
  (ref) => const MethodChannelSgNotificationChannels(),
);
