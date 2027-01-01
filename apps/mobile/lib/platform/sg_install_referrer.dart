// @summary Play Install Referrer platform bridge for GRW-03: reads the install referrer once from the Android host so invite links survive install.
// SG:GRW-03 — invite links survive Play Store install and open the add-friend screen.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads the Play Install Referrer string once after install.
abstract interface class SgInstallReferrerPlatform {
  Future<String?> readReferrer();
}

/// Real Android host bridge. Returns null on other platforms, on non-Play
/// installs and when the service is unavailable.
class MethodChannelSgInstallReferrer implements SgInstallReferrerPlatform {
  const MethodChannelSgInstallReferrer();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<String?> readReferrer() async {
    try {
      final value = await _channel.invokeMethod<String>('readInstallReferrer');
      if (value == null) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

final sgInstallReferrerPlatformProvider = Provider<SgInstallReferrerPlatform>(
  (ref) => const MethodChannelSgInstallReferrer(),
);
