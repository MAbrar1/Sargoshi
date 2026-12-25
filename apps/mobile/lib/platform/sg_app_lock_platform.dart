// @summary App lock biometric platform boundary: availability check and BiometricPrompt authentication over the Android platform channel.
// SG:PRV-14 — real Android BiometricPrompt with PIN fallback; tests supply their own implementation only in test code.
import 'package:flutter/services.dart';

/// Platform biometric operations for the app lock. Tests use their own
/// implementation only in test folders.
abstract interface class SgAppLockPlatform {
  Future<bool> isBiometricAvailable();

  Future<bool> authenticateBiometric({
    required String reason,
    required String fallbackLabel,
  });
}

class MethodChannelSgAppLockPlatform implements SgAppLockPlatform {
  const MethodChannelSgAppLockPlatform();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isBiometricAvailable') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticateBiometric({
    required String reason,
    required String fallbackLabel,
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'authenticateBiometric',
            <String, Object>{
              'reason': reason,
              'fallbackLabel': fallbackLabel,
            },
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
