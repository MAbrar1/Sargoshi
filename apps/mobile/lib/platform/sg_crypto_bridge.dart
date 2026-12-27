// @summary Typed Dart bindings to the Sargoshi Rust core over a C ABI, with typed errors and all calls on worker isolates (SG:ENG-15).
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../core/errors/sg_error.dart';

typedef _IdentityCreateNative = Uint32 Function(
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _IdentityCreateDart = int Function(
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _PrekeysGenerateNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Uint32,
  Uint32,
  Uint32,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _PrekeysGenerateDart = int Function(
  Pointer<Uint8>,
  int,
  int,
  int,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SessionStartNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SessionStartDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SessionAcceptNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SessionAcceptDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SessionEncryptNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SessionEncryptDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SessionDecryptNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SessionDecryptDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SingleOutputNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SingleOutputDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _SafetyNumberNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _SafetyNumberDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _NoInputSingleOutputNative = Uint32 Function(
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _NoInputSingleOutputDart = int Function(
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _VerifyMessageNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
);
typedef _VerifyMessageDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
);

typedef _TwoInputSingleOutputNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _TwoInputSingleOutputDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _ArchiveCreateNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _ArchiveCreateDart = int Function(
  Pointer<Uint8>,
  int,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _ChunkNative = Uint32 Function(
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Uint8>,
  Uint64,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);
typedef _ChunkDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<Uint64>,
);

typedef _FreeNative = Void Function(Pointer<Uint8>, Uint64);
typedef _FreeDart = void Function(Pointer<Uint8>, int);

/// A new identity: keep the secret blob in encrypted storage and publish the public blob.
class SgCryptoIdentity {
  const SgCryptoIdentity({required this.secretBlob, required this.publicBlob});

  final Uint8List secretBlob;
  final Uint8List publicBlob;
}

/// Prekey generation output: persisted prekey secrets and the public upload bundle.
class SgCryptoPrekeys {
  const SgCryptoPrekeys({
    required this.secretsBlob,
    required this.uploadBundle,
  });

  final Uint8List secretsBlob;
  final Uint8List uploadBundle;
}

/// Initiator session start output: updated session blob and initial message.
class SgCryptoSessionStart {
  const SgCryptoSessionStart({
    required this.sessionBlob,
    required this.initialMessage,
  });

  final Uint8List sessionBlob;
  final Uint8List initialMessage;
}

/// Responder session accept output: updated session blob and consumed one-time prekey ids.
class SgCryptoSessionAccept {
  const SgCryptoSessionAccept({
    required this.sessionBlob,
    required this.consumedOpkIds,
  });

  final Uint8List sessionBlob;
  final List<int> consumedOpkIds;
}

/// One encrypted envelope and the next serialized session state.
class SgCryptoEncrypted {
  const SgCryptoEncrypted({required this.sessionBlob, required this.envelope});

  final Uint8List sessionBlob;
  final Uint8List envelope;
}

/// One decrypted plaintext and the next serialized session state.
class SgCryptoDecrypted {
  const SgCryptoDecrypted({required this.sessionBlob, required this.plaintext});

  final Uint8List sessionBlob;
  final Uint8List plaintext;
}

/// Resolves the native library path: Android app libraries use the bundled name;
/// host tests and local runs use `SG_FFI_LIBRARY` or the build script output.
String _libraryPath() {
  if (Platform.isAndroid) return 'libsg_ffi.so';
  final override = Platform.environment['SG_FFI_LIBRARY'];
  if (override != null && override.isNotEmpty) return override;
  return 'build/native/host/libsg_ffi.so';
}

DynamicLibrary? _cachedLibrary;

DynamicLibrary _openLibrary() {
  return _cachedLibrary ??= DynamicLibrary.open(_libraryPath());
}

class _InputBuffer {
  _InputBuffer(Uint8List bytes)
    : length = bytes.length,
      pointer = bytes.isEmpty
          ? nullptr
          : (calloc.allocate<Uint8>(bytes.length)
              ..asTypedList(bytes.length).setAll(0, bytes));

  final Pointer<Uint8> pointer;
  final int length;

  void dispose() {
    if (pointer != nullptr) calloc.free(pointer);
  }
}

Uint8List _takeBytes(
  DynamicLibrary library,
  Pointer<Uint8> pointer,
  int length,
) {
  final freeFn = library.lookupFunction<_FreeNative, _FreeDart>('sg_free');
  final bytes = pointer == nullptr || length == 0
      ? Uint8List(0)
      : Uint8List.fromList(pointer.asTypedList(length));
  freeFn(pointer, length);
  return bytes;
}

class _OutPointer {
  final Pointer<Pointer<Uint8>> pointer = calloc.allocate<Pointer<Uint8>>(
    sizeOf<Pointer<Uint8>>(),
  );
  final Pointer<Uint64> length = calloc.allocate<Uint64>(sizeOf<Uint64>());

  void dispose() {
    calloc.free(pointer);
    calloc.free(length);
  }
}

Uint8List _readOut(DynamicLibrary library, _OutPointer out) {
  final bytes = _takeBytes(library, out.pointer.value, out.length.value);
  out.pointer.value = nullptr;
  out.length.value = 0;
  return bytes;
}

SgAppError _ffiError(int code) => SgAppError(
  kind: SgErrorKind.ffi,
  code: 'ffi.$code',
  summary: 'Sargoshi core call failed with code $code',
);

List<Object?> _identityCreateRaw() {
  final library = _openLibrary();
  final fn = library.lookupFunction<_IdentityCreateNative, _IdentityCreateDart>(
    'sg_identity_create',
  );
  final secret = _OutPointer();
  final public = _OutPointer();
  try {
    final status = fn(
      secret.pointer,
      secret.length,
      public.pointer,
      public.length,
    );
    if (status != 0) return <Object?>[status];
    final secretBytes = _readOut(library, secret);
    final publicBytes = _readOut(library, public);
    return <Object?>[0, secretBytes, publicBytes];
  } finally {
    secret.dispose();
    public.dispose();
  }
}

List<Object?> _prekeysGenerateRaw(
  Uint8List identitySecret,
  int spkId,
  int opkStartId,
  int opkCount,
) {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_PrekeysGenerateNative, _PrekeysGenerateDart>(
        'sg_prekeys_generate',
      );
  final input = _InputBuffer(identitySecret);
  final secret = _OutPointer();
  final bundle = _OutPointer();
  try {
    final status = fn(
      input.pointer,
      input.length,
      spkId,
      opkStartId,
      opkCount,
      secret.pointer,
      secret.length,
      bundle.pointer,
      bundle.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, secret), _readOut(library, bundle)];
  } finally {
    input.dispose();
    secret.dispose();
    bundle.dispose();
  }
}

List<Object?> _sessionStartRaw(
  Uint8List identitySecret,
  Uint8List remoteBundle,
) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SessionStartNative, _SessionStartDart>(
    'sg_session_start',
  );
  final identity = _InputBuffer(identitySecret);
  final remote = _InputBuffer(remoteBundle);
  final session = _OutPointer();
  final initial = _OutPointer();
  try {
    final status = fn(
      identity.pointer,
      identity.length,
      remote.pointer,
      remote.length,
      session.pointer,
      session.length,
      initial.pointer,
      initial.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, session), _readOut(library, initial)];
  } finally {
    identity.dispose();
    remote.dispose();
    session.dispose();
    initial.dispose();
  }
}

List<Object?> _sessionAcceptRaw(
  Uint8List identitySecret,
  Uint8List prekeySecrets,
  Uint8List initialMessage,
) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SessionAcceptNative, _SessionAcceptDart>(
    'sg_session_accept',
  );
  final identity = _InputBuffer(identitySecret);
  final prekeys = _InputBuffer(prekeySecrets);
  final initial = _InputBuffer(initialMessage);
  final session = _OutPointer();
  final consumed = _OutPointer();
  try {
    final status = fn(
      identity.pointer,
      identity.length,
      prekeys.pointer,
      prekeys.length,
      initial.pointer,
      initial.length,
      session.pointer,
      session.length,
      consumed.pointer,
      consumed.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[
      0,
      _readOut(library, session),
      _readOut(library, consumed),
    ];
  } finally {
    identity.dispose();
    prekeys.dispose();
    initial.dispose();
    session.dispose();
    consumed.dispose();
  }
}

List<Object?> _sessionEncryptRaw(Uint8List sessionBlob, Uint8List plaintext) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SessionEncryptNative, _SessionEncryptDart>(
    'sg_session_encrypt',
  );
  final session = _InputBuffer(sessionBlob);
  final plain = _InputBuffer(plaintext);
  final nextSession = _OutPointer();
  final envelope = _OutPointer();
  try {
    final status = fn(
      session.pointer,
      session.length,
      plain.pointer,
      plain.length,
      nextSession.pointer,
      nextSession.length,
      envelope.pointer,
      envelope.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[
      0,
      _readOut(library, nextSession),
      _readOut(library, envelope),
    ];
  } finally {
    session.dispose();
    plain.dispose();
    nextSession.dispose();
    envelope.dispose();
  }
}

List<Object?> _sessionDecryptRaw(Uint8List sessionBlob, Uint8List envelope) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SessionDecryptNative, _SessionDecryptDart>(
    'sg_session_decrypt',
  );
  final session = _InputBuffer(sessionBlob);
  final envelopeInput = _InputBuffer(envelope);
  final nextSession = _OutPointer();
  final plaintext = _OutPointer();
  try {
    final status = fn(
      session.pointer,
      session.length,
      envelopeInput.pointer,
      envelopeInput.length,
      nextSession.pointer,
      nextSession.length,
      plaintext.pointer,
      plaintext.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[
      0,
      _readOut(library, nextSession),
      _readOut(library, plaintext),
    ];
  } finally {
    session.dispose();
    envelopeInput.dispose();
    nextSession.dispose();
    plaintext.dispose();
  }
}

List<Object?> _safetyNumberRaw(Uint8List localQr, Uint8List remoteQr) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SafetyNumberNative, _SafetyNumberDart>(
    'sg_safety_number',
  );
  final local = _InputBuffer(localQr);
  final remote = _InputBuffer(remoteQr);
  final out = _OutPointer();
  try {
    final status = fn(
      local.pointer,
      local.length,
      remote.pointer,
      remote.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, String.fromCharCodes(_readOut(library, out))];
  } finally {
    local.dispose();
    remote.dispose();
    out.dispose();
  }
}

List<Object?> _backupPhraseGenerateRaw() {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_NoInputSingleOutputNative, _NoInputSingleOutputDart>(
        'sg_backup_phrase_generate',
      );
  final out = _OutPointer();
  try {
    final status = fn(out.pointer, out.length);
    if (status != 0) return <Object?>[status];
    return <Object?>[0, String.fromCharCodes(_readOut(library, out))];
  } finally {
    out.dispose();
  }
}

List<Object?> _backupWordListRaw() {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_NoInputSingleOutputNative, _NoInputSingleOutputDart>(
        'sg_backup_wordlist',
      );
  final out = _OutPointer();
  try {
    final status = fn(out.pointer, out.length);
    if (status != 0) return <Object?>[status];
    return <Object?>[0, String.fromCharCodes(_readOut(library, out))];
  } finally {
    out.dispose();
  }
}

List<Object?> _backupKeyFromPhraseRaw(Uint8List phrase) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SingleOutputNative, _SingleOutputDart>(
    'sg_backup_key_from_phrase',
  );
  final input = _InputBuffer(phrase);
  final out = _OutPointer();
  try {
    final status = fn(input.pointer, input.length, out.pointer, out.length);
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    input.dispose();
    out.dispose();
  }
}

List<Object?> _vaultKeyDeriveRaw(Uint8List pin, Uint8List blob) {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_TwoInputSingleOutputNative, _TwoInputSingleOutputDart>(
        'sg_vault_key_derive',
      );
  final pinInput = _InputBuffer(pin);
  final blobInput = _InputBuffer(blob);
  final out = _OutPointer();
  try {
    final status = fn(
      pinInput.pointer,
      pinInput.length,
      blobInput.pointer,
      blobInput.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    pinInput.dispose();
    blobInput.dispose();
    out.dispose();
  }
}

List<Object?> _twoInputSingleOutputRaw(
  String symbol,
  Uint8List first,
  Uint8List second,
) {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_TwoInputSingleOutputNative, _TwoInputSingleOutputDart>(
        symbol,
      );
  final firstInput = _InputBuffer(first);
  final secondInput = _InputBuffer(second);
  final out = _OutPointer();
  try {
    final status = fn(
      firstInput.pointer,
      firstInput.length,
      secondInput.pointer,
      secondInput.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    firstInput.dispose();
    secondInput.dispose();
    out.dispose();
  }
}

List<Object?> _verifyMessageRaw(
  Uint8List publicKey,
  Uint8List message,
  Uint8List signature,
) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_VerifyMessageNative, _VerifyMessageDart>(
    'sg_verify_message',
  );
  final keyInput = _InputBuffer(publicKey);
  final messageInput = _InputBuffer(message);
  final signatureInput = _InputBuffer(signature);
  try {
    final status = fn(
      keyInput.pointer,
      keyInput.length,
      messageInput.pointer,
      messageInput.length,
      signatureInput.pointer,
      signatureInput.length,
    );
    return <Object?>[status];
  } finally {
    keyInput.dispose();
    messageInput.dispose();
    signatureInput.dispose();
  }
}

List<Object?> _singleOutputRaw(String symbol, Uint8List input) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_SingleOutputNative, _SingleOutputDart>(
    symbol,
  );
  final source = _InputBuffer(input);
  final out = _OutPointer();
  try {
    final status = fn(
      source.pointer,
      source.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    source.dispose();
    out.dispose();
  }
}

List<Object?> _backupArchiveCreateRaw(
  Uint8List key,
  int counter,
  Uint8List payload,
) {
  final library = _openLibrary();
  final fn = library
      .lookupFunction<_ArchiveCreateNative, _ArchiveCreateDart>(
        'sg_backup_archive_create',
      );
  final keyInput = _InputBuffer(key);
  final payloadInput = _InputBuffer(payload);
  final out = _OutPointer();
  try {
    final status = fn(
      keyInput.pointer,
      keyInput.length,
      counter,
      payloadInput.pointer,
      payloadInput.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    keyInput.dispose();
    payloadInput.dispose();
    out.dispose();
  }
}

List<Object?> _backupChunkRaw(
  String symbol,
  Uint8List key,
  Uint8List nonce,
  Uint8List aad,
  Uint8List data,
) {
  final library = _openLibrary();
  final fn = library.lookupFunction<_ChunkNative, _ChunkDart>(symbol);
  final keyInput = _InputBuffer(key);
  final nonceInput = _InputBuffer(nonce);
  final aadInput = _InputBuffer(aad);
  final dataInput = _InputBuffer(data);
  final out = _OutPointer();
  try {
    final status = fn(
      keyInput.pointer,
      keyInput.length,
      nonceInput.pointer,
      nonceInput.length,
      aadInput.pointer,
      aadInput.length,
      dataInput.pointer,
      dataInput.length,
      out.pointer,
      out.length,
    );
    if (status != 0) return <Object?>[status];
    return <Object?>[0, _readOut(library, out)];
  } finally {
    keyInput.dispose();
    nonceInput.dispose();
    aadInput.dispose();
    dataInput.dispose();
    out.dispose();
  }
}

/// Typed bindings to the Sargoshi Rust core. Every method runs the FFI call on
/// a worker isolate so the UI isolate never does crypto or large parsing.
/// Synchronous safety number call used inside worker isolates. Callers on the
/// UI isolate must use [SgCryptoBridge.safetyNumber] instead, which isolates
/// the native call itself.
String sgSafetyNumberSync(String localQrPayload, String remoteQrPayload) {
  final raw = _safetyNumberRaw(
    Uint8List.fromList(localQrPayload.codeUnits),
    Uint8List.fromList(remoteQrPayload.codeUnits),
  );
  final status = raw.first;
  if (status is int && status != 0) throw _ffiError(status);
  return raw[1] as String;
}

class SgCryptoBridge {
  const SgCryptoBridge();

  Future<SgCryptoIdentity> identityCreate() async {
    final raw = await Isolate.run(_identityCreateRaw);
    _throwIfFailed(raw);
    return SgCryptoIdentity(
      secretBlob: raw[1] as Uint8List,
      publicBlob: raw[2] as Uint8List,
    );
  }

  Future<SgCryptoPrekeys> prekeysGenerate({
    required Uint8List identitySecretBlob,
    required int spkId,
    required int opkStartId,
    required int opkCount,
  }) async {
    final identity = Uint8List.fromList(identitySecretBlob);
    final raw = await Isolate.run(
      () => _prekeysGenerateRaw(identity, spkId, opkStartId, opkCount),
    );
    _throwIfFailed(raw);
    return SgCryptoPrekeys(
      secretsBlob: raw[1] as Uint8List,
      uploadBundle: raw[2] as Uint8List,
    );
  }

  Future<SgCryptoSessionStart> sessionStart({
    required Uint8List identitySecretBlob,
    required Uint8List remoteBundle,
  }) async {
    final identity = Uint8List.fromList(identitySecretBlob);
    final bundle = Uint8List.fromList(remoteBundle);
    final raw = await Isolate.run(() => _sessionStartRaw(identity, bundle));
    _throwIfFailed(raw);
    return SgCryptoSessionStart(
      sessionBlob: raw[1] as Uint8List,
      initialMessage: raw[2] as Uint8List,
    );
  }

  Future<SgCryptoSessionAccept> sessionAccept({
    required Uint8List identitySecretBlob,
    required Uint8List prekeySecretsBlob,
    required Uint8List initialMessage,
  }) async {
    final identity = Uint8List.fromList(identitySecretBlob);
    final prekeys = Uint8List.fromList(prekeySecretsBlob);
    final initial = Uint8List.fromList(initialMessage);
    final raw = await Isolate.run(
      () => _sessionAcceptRaw(identity, prekeys, initial),
    );
    _throwIfFailed(raw);
    final consumedBytes = raw[2] as Uint8List;
    final ids = <int>[];
    for (var offset = 0; offset + 4 <= consumedBytes.length; offset += 4) {
      final view = ByteData.sublistView(consumedBytes, offset, offset + 4);
      ids.add(view.getUint32(0));
    }
    return SgCryptoSessionAccept(
      sessionBlob: raw[1] as Uint8List,
      consumedOpkIds: ids,
    );
  }

  Future<SgCryptoEncrypted> sessionEncrypt({
    required Uint8List sessionBlob,
    required Uint8List plaintext,
  }) async {
    final session = Uint8List.fromList(sessionBlob);
    final data = Uint8List.fromList(plaintext);
    final raw = await Isolate.run(() => _sessionEncryptRaw(session, data));
    _throwIfFailed(raw);
    return SgCryptoEncrypted(
      sessionBlob: raw[1] as Uint8List,
      envelope: raw[2] as Uint8List,
    );
  }

  Future<SgCryptoDecrypted> sessionDecrypt({
    required Uint8List sessionBlob,
    required Uint8List envelope,
  }) async {
    final session = Uint8List.fromList(sessionBlob);
    final data = Uint8List.fromList(envelope);
    final raw = await Isolate.run(() => _sessionDecryptRaw(session, data));
    _throwIfFailed(raw);
    return SgCryptoDecrypted(
      sessionBlob: raw[1] as Uint8List,
      plaintext: raw[2] as Uint8List,
    );
  }

  Future<String> safetyNumber({
    required String localQrPayload,
    required String remoteQrPayload,
  }) async {
    final local = Uint8List.fromList(localQrPayload.codeUnits);
    final remote = Uint8List.fromList(remoteQrPayload.codeUnits);
    final raw = await Isolate.run(() => _safetyNumberRaw(local, remote));
    _throwIfFailed(raw);
    return raw[1] as String;
  }

  Future<String> backupPhraseGenerate() async {
    final raw = await Isolate.run(_backupPhraseGenerateRaw);
    _throwIfFailed(raw);
    return raw[1] as String;
  }

  Future<List<String>> backupWordList() async {
    final raw = await Isolate.run(_backupWordListRaw);
    _throwIfFailed(raw);
    final text = raw[1] as String;
    final words = text.split(' ');
    if (words.length != 2048) {
      throw StateError('Recovery word list is incomplete');
    }
    return words;
  }

  Future<Uint8List> backupKeyFromPhrase(String phrase) async {
    final bytes = Uint8List.fromList(phrase.codeUnits);
    final raw = await Isolate.run(() => _backupKeyFromPhraseRaw(bytes));
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> backupEncryptChunk({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List plaintext,
  }) async {
    final k = Uint8List.fromList(key);
    final n = Uint8List.fromList(nonce);
    final a = Uint8List.fromList(aad);
    final p = Uint8List.fromList(plaintext);
    final raw = await Isolate.run(
      () => _backupChunkRaw('sg_backup_encrypt_chunk', k, n, a, p),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> backupDecryptChunk({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List aad,
    required Uint8List ciphertext,
  }) async {
    final k = Uint8List.fromList(key);
    final n = Uint8List.fromList(nonce);
    final a = Uint8List.fromList(aad);
    final c = Uint8List.fromList(ciphertext);
    final raw = await Isolate.run(
      () => _backupChunkRaw('sg_backup_decrypt_chunk', k, n, a, c),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> signMessage({
    required Uint8List identitySecretBlob,
    required Uint8List message,
  }) async {
    final secret = Uint8List.fromList(identitySecretBlob);
    final data = Uint8List.fromList(message);
    final raw = await Isolate.run(
      () => _twoInputSingleOutputRaw('sg_sign_message', secret, data),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  /// Verifies an Ed25519 signature with a raw 32-byte public key.
  Future<bool> verifyMessage({
    required Uint8List publicKey,
    required Uint8List message,
    required Uint8List signature,
  }) async {
    final key = Uint8List.fromList(publicKey);
    final data = Uint8List.fromList(message);
    final sig = Uint8List.fromList(signature);
    final raw = await Isolate.run(() => _verifyMessageRaw(key, data, sig));
    return raw.first == 0;
  }

  /// Extracts the Ed25519 identity signing key from an encoded `SGKB` bundle.
  Future<Uint8List> bundleSigningKey(Uint8List bundle) async {
    final bytes = Uint8List.fromList(bundle);
    final raw = await Isolate.run(
      () => _singleOutputRaw('sg_bundle_signing_key', bytes),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> backupArchiveCreate({
    required Uint8List key,
    required int counter,
    required Uint8List payload,
  }) async {
    final k = Uint8List.fromList(key);
    final p = Uint8List.fromList(payload);
    final raw = await Isolate.run(
      () => _backupArchiveCreateRaw(k, counter, p),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> backupArchiveRestore({
    required Uint8List key,
    required Uint8List archive,
  }) async {
    final k = Uint8List.fromList(key);
    final a = Uint8List.fromList(archive);
    final raw = await Isolate.run(
      () => _twoInputSingleOutputRaw('sg_backup_archive_restore', k, a),
    );
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  Future<Uint8List> vaultKeyDerive({
    required Uint8List pin,
    required Uint8List blob,
  }) async {
    final p = Uint8List.fromList(pin);
    final b = Uint8List.fromList(blob);
    final raw = await Isolate.run(() => _vaultKeyDeriveRaw(p, b));
    _throwIfFailed(raw);
    return raw[1] as Uint8List;
  }

  void _throwIfFailed(List<Object?> raw) {
    final status = raw.first;
    if (status is int && status != 0) throw _ffiError(status);
  }
}
