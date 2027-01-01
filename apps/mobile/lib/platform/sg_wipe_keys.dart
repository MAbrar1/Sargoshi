// @summary Android host key wipe bridge ACC-16: removes app-lock, registration-lock and recovery credentials from private settings when a remote wipe applies.
// SG:ACC-16 — remote wipe erases local keys while keeping the wiped notice flag.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class SgWipeKeys {
  Future<void> clearLocalKeys();
}

class MethodChannelSgWipeKeys implements SgWipeKeys {
  const MethodChannelSgWipeKeys();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<void> clearLocalKeys() async {
    try {
      await _channel.invokeMethod<void>('clearLocalKeys');
    } on MissingPluginException {
      // Non-Android hosts have no platform keys.
    } on PlatformException {
      // The encrypted database wipe still applies.
    }
  }
}

final sgWipeKeysProvider = Provider<SgWipeKeys>(
  (ref) => const MethodChannelSgWipeKeys(),
);
