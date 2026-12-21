// @summary Dart integration test for the core C ABI: real handshake, 100 messages each way, typed errors and helper vectors (SG:ENG-15).
// SG:ENG-15
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/errors/sg_error.dart';
import 'package:sargoshi/platform/sg_crypto_bridge.dart';

const _aliceQr =
    'sargoshi:verify:v1:6163636f756e742d616c696365:1111111111111111111111111111111111111111111111111111111111111111';
const _bobQr =
    'sargoshi:verify:v1:6163636f756e742d626f62:2222222222222222222222222222222222222222222222222222222222222222';
const _safetyNumber =
    '44224 30553 54871 18996 53828 99204 73926 98412 66331 91150 26015 00492';
const _vaultBlob =
    '5347564b011010101010101010101010101010101000004c00000000020000000100000020';
const _vaultPinKey =
    '77c64dc8bbafde0e956c4b49a275f8e8c373c99188fb18a377cff343cf45c47b';

Uint8List _hexBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const bridge = SgCryptoBridge();

  test('real handshake and 100 messages each way', () async {
    final alice = await bridge.identityCreate();
    final bob = await bridge.identityCreate();
    expect(alice.secretBlob, isNot(equals(bob.secretBlob)));
    expect(alice.publicBlob, isNot(equals(bob.publicBlob)));

    final prekeys = await bridge.prekeysGenerate(
      identitySecretBlob: bob.secretBlob,
      spkId: 3,
      opkStartId: 100,
      opkCount: 100,
    );
    final started = await bridge.sessionStart(
      identitySecretBlob: alice.secretBlob,
      remoteBundle: prekeys.uploadBundle,
    );
    final accepted = await bridge.sessionAccept(
      identitySecretBlob: bob.secretBlob,
      prekeySecretsBlob: prekeys.secretsBlob,
      initialMessage: started.initialMessage,
    );
    expect(accepted.consumedOpkIds, isEmpty);

    var aliceSession = started.sessionBlob;
    var bobSession = accepted.sessionBlob;
    for (var i = 0; i < 100; i++) {
      final fromAlice = Uint8List.fromList('alice message $i'.codeUnits);
      final encrypted = await bridge.sessionEncrypt(
        sessionBlob: aliceSession,
        plaintext: fromAlice,
      );
      aliceSession = encrypted.sessionBlob;
      final decrypted = await bridge.sessionDecrypt(
        sessionBlob: bobSession,
        envelope: encrypted.envelope,
      );
      bobSession = decrypted.sessionBlob;
      expect(decrypted.plaintext, orderedEquals(fromAlice));

      final fromBob = Uint8List.fromList('bob message $i'.codeUnits);
      final reply = await bridge.sessionEncrypt(
        sessionBlob: bobSession,
        plaintext: fromBob,
      );
      bobSession = reply.sessionBlob;
      final replyDecrypted = await bridge.sessionDecrypt(
        sessionBlob: aliceSession,
        envelope: reply.envelope,
      );
      aliceSession = replyDecrypted.sessionBlob;
      expect(replyDecrypted.plaintext, orderedEquals(fromBob));
    }
  });

  test('tampered envelope returns a typed FFI error', () async {
    final alice = await bridge.identityCreate();
    final bob = await bridge.identityCreate();
    final prekeys = await bridge.prekeysGenerate(
      identitySecretBlob: bob.secretBlob,
      spkId: 3,
      opkStartId: 100,
      opkCount: 1,
    );
    final started = await bridge.sessionStart(
      identitySecretBlob: alice.secretBlob,
      remoteBundle: prekeys.uploadBundle,
    );
    final accepted = await bridge.sessionAccept(
      identitySecretBlob: bob.secretBlob,
      prekeySecretsBlob: prekeys.secretsBlob,
      initialMessage: started.initialMessage,
    );
    final encrypted = await bridge.sessionEncrypt(
      sessionBlob: accepted.sessionBlob,
      plaintext: Uint8List.fromList('secret'.codeUnits),
    );
    final tampered = Uint8List.fromList(encrypted.envelope);
    tampered[tampered.length - 1] ^= 0x01;
    try {
      await bridge.sessionDecrypt(
        sessionBlob: started.sessionBlob,
        envelope: tampered,
      );
      fail('tampered envelope must fail');
    } catch (error) {
      expect(error, isA<SgAppError>());
      expect((error as SgAppError).kind, SgErrorKind.ffi);
      expect(error.code, 'ffi.5');
    }
  });

  test('safety number, backup chunk and Vault key helpers match vectors', () async {
    final number = await bridge.safetyNumber(
      localQrPayload: _aliceQr,
      remoteQrPayload: _bobQr,
    );
    expect(number, _safetyNumber);

    final phrase = await bridge.backupPhraseGenerate();
    expect(phrase.split(' ').length, 24);
    final backupKey = await bridge.backupKeyFromPhrase(phrase);
    expect(backupKey.length, 32);
    final nonce = Uint8List(12);
    nonce[11] = 7;
    final chunk = await bridge.backupEncryptChunk(
      key: backupKey,
      nonce: nonce,
      aad: Uint8List.fromList('chunk-1'.codeUnits),
      plaintext: Uint8List.fromList('backup data'.codeUnits),
    );
    final plain = await bridge.backupDecryptChunk(
      key: backupKey,
      nonce: nonce,
      aad: Uint8List.fromList('chunk-1'.codeUnits),
      ciphertext: chunk,
    );
    expect(plain, orderedEquals('backup data'.codeUnits));

    final vaultKey = await bridge.vaultKeyDerive(
      pin: Uint8List.fromList('123456'.codeUnits),
      blob: _hexBytes(_vaultBlob),
    );
    expect(vaultKey, orderedEquals(_hexBytes(_vaultPinKey)));
  });
}
