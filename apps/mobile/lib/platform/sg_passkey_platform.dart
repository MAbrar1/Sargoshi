// @summary Platform channel for passkeys, FIDO2 security keys and Recovery Kit QR scanning: Credential Manager prompts and Google Code Scanner on Android, faked only in tests.
// SG:ACC-07 — passkey creation and cross-device assertion prompt with fallback.
// SG:ACC-20 — hardware security keys over USB-C or NFC are created and tested through the same Credential Manager boundary.
// SG:ACC-13 — Recovery Kit QR scanning.
import 'package:flutter/services.dart';

/// Platform operations for passkeys, security keys and QR scanning.
abstract interface class SgPasskeyPlatform {
  Future<bool> isAvailable();

  /// Creates a passkey or a cross-platform security key and returns its id.
  Future<String?> createCredential({
    required String name,
    required bool securityKey,
    required String userId,
  });

  /// Prompts for an assertion. An empty [credentialId] picks any passkey and
  /// allows the cross-device QR prompt. Returns null when the person cancels.
  Future<String?> getAssertion({
    required String credentialId,
    required bool securityKey,
  });

  /// Opens the system QR scanner and returns the payload, or null on cancel.
  Future<String?> scanRecoveryQr();
}

/// MethodChannel implementation on `app.sargoshi/platform`.
class MethodChannelSgPasskeyPlatform implements SgPasskeyPlatform {
  const MethodChannelSgPasskeyPlatform();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<bool> isAvailable() async =>
      await _channel.invokeMethod<bool>('isPasskeyAvailable') ?? false;

  @override
  Future<String?> createCredential({
    required String name,
    required bool securityKey,
    required String userId,
  }) {
    return _channel.invokeMethod<String>('createPasskey', <String, Object>{
      'name': name,
      'securityKey': securityKey,
      'userId': userId,
    });
  }

  @override
  Future<String?> getAssertion({
    required String credentialId,
    required bool securityKey,
  }) {
    return _channel.invokeMethod<String>(
      'getPasskeyAssertion',
      <String, Object>{
        'credentialId': credentialId,
        'securityKey': securityKey,
      },
    );
  }

  @override
  Future<String?> scanRecoveryQr() =>
      _channel.invokeMethod<String>('scanRecoveryQr');
}
