// @summary Platform channel for passkeys, FIDO2 security keys and Recovery Kit QR scanning: Credential Manager prompts use server-created WebAuthn options on Android, faked only in tests.
// SG:ACC-07 — passkey creation and assertion prompts driven by gateway WebAuthn options.
// SG:ACC-20 — hardware security keys over USB-C or NFC use the same Credential Manager boundary.
// SG:ACC-13 — Recovery Kit QR scanning.
import 'package:flutter/services.dart';

/// Platform operations for passkeys, security keys and QR scanning.
abstract interface class SgPasskeyPlatform {
  Future<bool> isAvailable();

  /// Creates a passkey or security key with [requestJson] creation options from
  /// the gateway and returns the registration response JSON, or null on cancel.
  Future<String?> createCredential({
    required String requestJson,
    required bool securityKey,
  });

  /// Prompts for an assertion with [requestJson] request options from the
  /// gateway. Returns the assertion response JSON, or null on cancel.
  Future<String?> getAssertion({
    required String requestJson,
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
    required String requestJson,
    required bool securityKey,
  }) {
    return _channel.invokeMethod<String>('createPasskey', <String, Object>{
      'requestJson': requestJson,
      'securityKey': securityKey,
    });
  }

  @override
  Future<String?> getAssertion({
    required String requestJson,
    required bool securityKey,
  }) {
    return _channel.invokeMethod<String>(
      'getPasskeyAssertion',
      <String, Object>{
        'requestJson': requestJson,
        'securityKey': securityKey,
      },
    );
  }

  @override
  Future<String?> scanRecoveryQr() =>
      _channel.invokeMethod<String>('scanRecoveryQr');
}
