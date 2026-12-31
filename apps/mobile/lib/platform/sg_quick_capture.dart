// @summary Platform bridge for share-sheet and home-screen widget quick capture into Saved Messages.
// SG:ORG-04 — reads and clears the pending share-sheet or widget capture from the Android host.
import 'package:flutter/services.dart';

/// Reads the pending share-sheet or widget capture payload. Tests use a fake.
abstract interface class SgQuickCapturePlatform {
  Future<String?> consumeQuickCapture();
}

/// Real MethodChannel bridge to MainActivity. The Android host stores share
/// and widget payloads in private storage until this call clears them.
class MethodChannelSgQuickCapture implements SgQuickCapturePlatform {
  const MethodChannelSgQuickCapture();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<String?> consumeQuickCapture() =>
      _channel.invokeMethod<String>('consumeQuickCapture');
}
