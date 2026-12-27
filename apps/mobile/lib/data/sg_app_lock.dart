// @summary App lock PRV-14 and settings STC-01/STC-02: lock modes, lock-after presets, Argon2id PIN verifier, attempt delays and a persisted controller.
// SG:PRV-14 — app lock with PIN or biometrics with PIN fallback, lock-after presets, attempt delays and lock state that survives process death.
// SG:STC-01 — setting STC-01 App lock options Off, PIN, Biometrics; default Off; scope G and D.
// SG:STC-02 — setting STC-02 Lock after options Immediately, 1 min, 5 min, 30 min; default 1 min; scope D.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/sg_app_lock_platform.dart';
import '../platform/sg_crypto_bridge.dart';
import '../platform/sg_platform_bridge.dart';

/// App lock PIN length in digits.
const int sgAppLockPinLength = 6;

/// Wrong PINs allowed before the first attempt delay.
const int sgAppLockAttemptsBeforeDelay = 5;

/// Lock mode for the whole app (STC-01).
enum SgAppLockMode { off, pin, biometrics }

extension SgAppLockModeWire on SgAppLockMode {
  String get wireValue => switch (this) {
    SgAppLockMode.off => 'off',
    SgAppLockMode.pin => 'pin',
    SgAppLockMode.biometrics => 'biometrics',
  };

  static SgAppLockMode fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgAppLockSetting.defaultMode;
    for (final mode in SgAppLockMode.values) {
      if (mode.wireValue == text) return mode;
    }
    throw FormatException('Unknown app lock mode: "$value"');
  }
}

/// Quick lock timer presets (STC-02).
enum SgLockAfter { immediately, oneMinute, fiveMinutes, thirtyMinutes }

extension SgLockAfterWire on SgLockAfter {
  String get wireValue => switch (this) {
    SgLockAfter.immediately => 'immediately',
    SgLockAfter.oneMinute => '1m',
    SgLockAfter.fiveMinutes => '5m',
    SgLockAfter.thirtyMinutes => '30m',
  };

  Duration get duration => switch (this) {
    SgLockAfter.immediately => Duration.zero,
    SgLockAfter.oneMinute => const Duration(minutes: 1),
    SgLockAfter.fiveMinutes => const Duration(minutes: 5),
    SgLockAfter.thirtyMinutes => const Duration(minutes: 30),
  };

  static SgLockAfter fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgLockAfterSetting.defaultLockAfter;
    for (final preset in SgLockAfter.values) {
      if (preset.wireValue == text) return preset;
    }
    throw FormatException('Unknown lock after value: "$value"');
  }
}

/// STC-01 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
abstract final class SgAppLockSetting {
  static const String id = 'STC-01';
  static const String groupLetter = 'C';
  static const String labelKey = 'appLockModeLabel';
  static const String scope = 'G, D';
  static const String featureId = 'PRV-14';
  static const String settingText = 'App lock';
  static const String optionsText = 'Off, PIN, Biometrics';
  static const String defaultValueText = 'Off (suggested at setup)';
  static const SgAppLockMode defaultMode = SgAppLockMode.off;
  static const List<SgAppLockMode> options = <SgAppLockMode>[
    SgAppLockMode.off,
    SgAppLockMode.pin,
    SgAppLockMode.biometrics,
  ];
}

/// STC-02 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
abstract final class SgLockAfterSetting {
  static const String id = 'STC-02';
  static const String groupLetter = 'C';
  static const String labelKey = 'appLockAfterLabel';
  static const String scope = 'D';
  static const String featureId = 'PRV-14';
  static const String settingText = 'Lock after';
  static const String optionsText = 'Immediately, 1 min, 5 min, 30 min';
  static const String defaultValueText = '1 min';
  static const SgLockAfter defaultLockAfter = SgLockAfter.oneMinute;
  static const List<SgLockAfter> options = <SgLockAfter>[
    SgLockAfter.immediately,
    SgLockAfter.oneMinute,
    SgLockAfter.fiveMinutes,
    SgLockAfter.thirtyMinutes,
  ];
}

/// A PIN is exactly six ASCII digits.
bool sgIsValidAppLockPin(String pin) =>
    RegExp(r'^[0-9]{6}$').hasMatch(pin);

/// Delay in seconds after [failedAttempts] wrong PINs. The first four wrong
/// tries have no delay; from the fifth the delay starts at 30 s and doubles up
/// to a five minute cap.
int sgAppLockDelaySeconds(int failedAttempts) {
  if (failedAttempts < sgAppLockAttemptsBeforeDelay) return 0;
  final steps = failedAttempts - sgAppLockAttemptsBeforeDelay;
  final exponent = steps > 4 ? 4 : steps;
  final delay = 30 * (1 << exponent);
  return delay > 300 ? 300 : delay;
}

/// Derives a 32-byte verifier from a PIN and a 37-byte KDF blob.
typedef SgAppLockPinDeriver =
    Future<Uint8List> Function(Uint8List pin, Uint8List blob);

/// Default deriver: Argon2id inside the Rust core on a worker isolate.
Future<Uint8List> sgDefaultAppLockPinDeriver(
  Uint8List pin,
  Uint8List blob,
) {
  return const SgCryptoBridge().vaultKeyDerive(pin: pin, blob: blob);
}

const int _kdfMemoryKib = 19456;
const int _kdfTimeCost = 2;
const int _kdfParallelism = 1;
const int _kdfOutputLength = 32;

/// Builds the 37-byte Argon2id KDF blob (`SGVK`, version 1, 16-byte salt and
/// four big-endian parameters) for the app lock verifier. The app lock uses
/// its own random salt and verifier, separate from the Vault credential.
Uint8List sgAppLockKdfBlob(Uint8List salt16) {
  if (salt16.length != 16) {
    throw ArgumentError.value(salt16.length, 'salt16', 'must be 16 bytes');
  }
  final builder = BytesBuilder(copy: false)
    ..add(<int>[0x53, 0x47, 0x56, 0x4b, 0x01])
    ..add(salt16);
  final header = ByteData(16)
    ..setUint32(0, _kdfMemoryKib)
    ..setUint32(4, _kdfTimeCost)
    ..setUint32(8, _kdfParallelism)
    ..setUint32(12, _kdfOutputLength);
  builder.add(header.buffer.asUint8List());
  return builder.takeBytes();
}

/// Random 16-byte salt from the operating system generator.
Uint8List sgRandomAppLockSalt() {
  final random = Random.secure();
  return Uint8List.fromList(
    List<int>.generate(16, (_) => random.nextInt(256)),
  );
}

String sgBytesToHex(Uint8List bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

Uint8List? sgHexToBytes(String? value) {
  if (value == null) return null;
  final text = value.trim();
  if (text.isEmpty || text.length.isOdd) return null;
  final out = Uint8List(text.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    final byte = int.tryParse(text.substring(i * 2, i * 2 + 2), radix: 16);
    if (byte == null) return null;
    out[i] = byte;
  }
  return out;
}

bool sgConstantTimeEquals(Uint8List left, Uint8List right) {
  if (left.length != right.length) return false;
  var diff = 0;
  for (var i = 0; i < left.length; i++) {
    diff |= left[i] ^ right[i];
  }
  return diff == 0;
}

String _encodeCredential(Uint8List salt, Uint8List verifier) =>
    'v1:${sgBytesToHex(salt)}:${sgBytesToHex(verifier)}';

({Uint8List salt, Uint8List verifier})? _decodeCredential(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  if (parts.length != 3 || parts[0] != 'v1') return null;
  final salt = sgHexToBytes(parts[1]);
  final verifier = sgHexToBytes(parts[2]);
  if (salt == null || salt.length != 16) return null;
  if (verifier == null || verifier.length != 32) return null;
  return (salt: salt, verifier: verifier);
}

enum SgAppLockErrorKind { invalidPin, biometricUnavailable, storage }

class SgAppLockException implements Exception {
  const SgAppLockException(this.kind);

  final SgAppLockErrorKind kind;

  @override
  String toString() => 'SgAppLockException(${kind.name})';
}

final sgAppLockPlatformProvider = Provider<SgAppLockPlatform>(
  (ref) => const MethodChannelSgAppLockPlatform(),
);

final sgAppLockPinDeriverProvider = Provider<SgAppLockPinDeriver>(
  (ref) => sgDefaultAppLockPinDeriver,
);

/// Owns the app lock state for the whole app. The lock is on at process start
/// whenever a lock mode is stored, so it survives process death.
class SgAppLockController extends ChangeNotifier {
  SgAppLockController({
    required this.bridge,
    required this.platform,
    SgAppLockMode initialMode = SgAppLockMode.off,
    SgLockAfter initialLockAfter = SgLockAfter.oneMinute,
    SgAppLockPinDeriver? deriver,
    int Function()? clockMs,
    this.onThirdFailure,
  }) : _mode = initialMode,
       _lockAfter = initialLockAfter,
       _deriver = deriver ?? sgDefaultAppLockPinDeriver,
       _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _locked = initialMode != SgAppLockMode.off;
    _needsHydration = _locked;
    _loadingCredential = _locked;
  }

  final SgPlatformBridge bridge;
  final SgAppLockPlatform platform;
  final SgAppLockPinDeriver _deriver;
  final int Function() _clockMs;

  /// Called once when a third wrong PIN is recorded. SG:ALR-04
  final VoidCallback? onThirdFailure;

  SgAppLockMode _mode;
  SgLockAfter _lockAfter;
  bool _locked = false;
  bool _needsHydration = false;
  bool _loadingCredential = false;
  bool _credentialError = false;
  Uint8List? _salt;
  Uint8List? _verifier;
  int _failedAttempts = 0;
  int _nextAttemptAtMs = 0;
  int? _backgroundAtMs;
  Future<void>? _hydration;

  SgAppLockMode get mode => _mode;
  SgLockAfter get lockAfter => _lockAfter;
  bool get locked => _locked;
  bool get loadingCredential => _loadingCredential;
  bool get credentialError => _credentialError;
  int get failedAttempts => _failedAttempts;
  int get nextAttemptAtMs => _nextAttemptAtMs;

  /// Completes when the stored credential is loaded. Only pending started by
  /// [syncSettings] when the lock turns on.
  Future<void> get ready => _hydration ?? Future<void>.value();

  /// Starts loading the stored credential when the initial lock mode is on.
  Future<void> start() {
    if (_needsHydration && _hydration == null) {
      _needsHydration = false;
      _hydration = _hydrate();
    }
    return ready;
  }

  Future<void> _hydrate() async {
    final wasLoading = _loadingCredential;
    _loadingCredential = true;
    _credentialError = false;
    if (!wasLoading) notifyListeners();
    try {
      final credentialRaw = await bridge.readSetting(
        SgSettingKeys.appLockCredential,
      );
      final failedRaw = await bridge.readSetting(
        SgSettingKeys.appLockFailedAttempts,
      );
      final nextRaw = await bridge.readSetting(
        SgSettingKeys.appLockNextAttemptMs,
      );
      final credential = _decodeCredential(credentialRaw);
      _failedAttempts = int.tryParse(failedRaw ?? '') ?? 0;
      _nextAttemptAtMs = int.tryParse(nextRaw ?? '') ?? 0;
      if (_mode != SgAppLockMode.off && credential == null) {
        // No usable credential exists, so there is nothing to verify.
        _mode = SgAppLockMode.off;
        _locked = false;
        _salt = null;
        _verifier = null;
        _loadingCredential = false;
      } else if (credential != null) {
        _salt = credential.salt;
        _verifier = credential.verifier;
      }
    } on Object {
      _credentialError = true;
    } finally {
      _loadingCredential = false;
      notifyListeners();
    }
  }

  /// Retries loading the stored credential after a load error.
  Future<void> retryLoad() async {
    _hydration = _hydrate();
    await _hydration;
  }

  /// Applies settings hydrated after the first frame. A change from Off to a
  /// lock mode locks the app and loads the stored credential.
  void syncSettings({
    required SgAppLockMode mode,
    required SgLockAfter lockAfter,
  }) {
    if (mode == _mode) {
      if (lockAfter != _lockAfter) {
        _lockAfter = lockAfter;
        notifyListeners();
      }
      return;
    }
    _mode = mode;
    _lockAfter = lockAfter;
    if (mode == SgAppLockMode.off) {
      _locked = false;
      _loadingCredential = false;
      _credentialError = false;
      _salt = null;
      _verifier = null;
      _failedAttempts = 0;
      _nextAttemptAtMs = 0;
      notifyListeners();
      return;
    }
    _locked = true;
    _hydration = _hydrate();
    notifyListeners();
  }

  /// Saves a new lock mode, lock-after preset and PIN verifier. With mode Off
  /// the PIN is not needed and the credential is not used again.
  Future<void> configure({
    required SgAppLockMode mode,
    required SgLockAfter lockAfter,
    String? pin,
  }) async {
    if (mode == SgAppLockMode.off) {
      try {
        await bridge.writeSetting(
          SgSettingKeys.appLockAfter,
          lockAfter.wireValue,
        );
        await bridge.writeSetting(
          SgSettingKeys.appLockMode,
          SgAppLockMode.off.wireValue,
        );
        await bridge.writeSetting(SgSettingKeys.appLockFailedAttempts, '0');
        await bridge.writeSetting(SgSettingKeys.appLockNextAttemptMs, '0');
      } on Object {
        throw const SgAppLockException(SgAppLockErrorKind.storage);
      }
      _mode = SgAppLockMode.off;
      _lockAfter = lockAfter;
      _locked = false;
      _loadingCredential = false;
      _credentialError = false;
      _salt = null;
      _verifier = null;
      _failedAttempts = 0;
      _nextAttemptAtMs = 0;
      notifyListeners();
      return;
    }
    final normalized = pin ?? '';
    if (!sgIsValidAppLockPin(normalized)) {
      throw const SgAppLockException(SgAppLockErrorKind.invalidPin);
    }
    if (mode == SgAppLockMode.biometrics &&
        !await _isBiometricAvailable()) {
      throw const SgAppLockException(SgAppLockErrorKind.biometricUnavailable);
    }
    final salt = sgRandomAppLockSalt();
    final Uint8List verifier;
    try {
      verifier = await _deriver(
        Uint8List.fromList(utf8.encode(normalized)),
        sgAppLockKdfBlob(salt),
      );
    } on Object {
      throw const SgAppLockException(SgAppLockErrorKind.storage);
    }
    try {
      await bridge.writeSetting(
        SgSettingKeys.appLockAfter,
        lockAfter.wireValue,
      );
      await bridge.writeSetting(
        SgSettingKeys.appLockCredential,
        _encodeCredential(salt, verifier),
      );
      await bridge.writeSetting(SgSettingKeys.appLockFailedAttempts, '0');
      await bridge.writeSetting(SgSettingKeys.appLockNextAttemptMs, '0');
      await bridge.writeSetting(SgSettingKeys.appLockMode, mode.wireValue);
    } on Object {
      throw const SgAppLockException(SgAppLockErrorKind.storage);
    }
    _mode = mode;
    _lockAfter = lockAfter;
    _locked = false;
    _loadingCredential = false;
    _credentialError = false;
    _salt = salt;
    _verifier = verifier;
    _failedAttempts = 0;
    _nextAttemptAtMs = 0;
    notifyListeners();
  }

  Future<bool> _isBiometricAvailable() async {
    try {
      return await platform.isBiometricAvailable();
    } on Object {
      return false;
    }
  }

  /// Seconds left in the attempt delay, or zero when a PIN can be tried.
  int delayRemainingSeconds([int? nowMs]) {
    final now = nowMs ?? _clockMs();
    if (_nextAttemptAtMs <= now) return 0;
    return ((_nextAttemptAtMs - now) / 1000).ceil();
  }

  /// Tries to unlock with [pin]. Returns true on success and records attempt
  /// delays that survive process death.
  Future<bool> unlockWithPin(String pin) async {
    if (!_locked) return true;
    await ready;
    if (_credentialError) return false;
    final now = _clockMs();
    if (now < _nextAttemptAtMs) {
      notifyListeners();
      return false;
    }
    final salt = _salt;
    final expected = _verifier;
    if (!sgIsValidAppLockPin(pin) || salt == null || expected == null) {
      await _recordFailure(now);
      return false;
    }
    final Uint8List derived;
    try {
      derived = await _deriver(
        Uint8List.fromList(utf8.encode(pin)),
        sgAppLockKdfBlob(salt),
      );
    } on Object {
      throw const SgAppLockException(SgAppLockErrorKind.storage);
    }
    if (sgConstantTimeEquals(derived, expected)) {
      _failedAttempts = 0;
      _nextAttemptAtMs = 0;
      _locked = false;
      await _persistAttempts();
      notifyListeners();
      return true;
    }
    await _recordFailure(now);
    return false;
  }

  Future<void> _recordFailure(int nowMs) async {
    _failedAttempts++;
    final delay = sgAppLockDelaySeconds(_failedAttempts);
    _nextAttemptAtMs = delay > 0 ? nowMs + delay * 1000 : 0;
    await _persistAttempts();
    if (_failedAttempts == 3) onThirdFailure?.call();
    notifyListeners();
  }

  Future<void> _persistAttempts() async {
    try {
      await bridge.writeSetting(
        SgSettingKeys.appLockFailedAttempts,
        '$_failedAttempts',
      );
      await bridge.writeSetting(
        SgSettingKeys.appLockNextAttemptMs,
        '$_nextAttemptAtMs',
      );
    } on Object {
      // The in-memory delay still applies for this session.
    }
  }

  /// Unlocks with the platform biometric prompt. Only valid in biometrics
  /// mode; the PIN keypad stays available as the fallback.
  Future<bool> unlockWithBiometric({
    required String reason,
    required String fallbackLabel,
  }) async {
    if (!_locked) return true;
    if (_mode != SgAppLockMode.biometrics) return false;
    await ready;
    if (_credentialError || _nextAttemptAtMs > _clockMs()) return false;
    bool ok;
    try {
      ok = await platform.authenticateBiometric(
        reason: reason,
        fallbackLabel: fallbackLabel,
      );
    } on Object {
      ok = false;
    }
    if (!ok) return false;
    _failedAttempts = 0;
    _nextAttemptAtMs = 0;
    _locked = false;
    await _persistAttempts();
    notifyListeners();
    return true;
  }

  /// Locks the app now when a lock mode is on.
  void lockNow() {
    if (_mode == SgAppLockMode.off || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// Applies the lock-after preset when the app leaves and returns.
  void handleLifecycle(AppLifecycleState state) {
    if (_mode == SgAppLockMode.off) return;
    final now = _clockMs();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundAtMs ??= now;
      if (_lockAfter == SgLockAfter.immediately && !_locked) {
        _locked = true;
        notifyListeners();
      }
      return;
    }
    if (state == AppLifecycleState.resumed) {
      final since = _backgroundAtMs;
      _backgroundAtMs = null;
      if (since == null || _locked) return;
      final delayMs = _lockAfter.duration.inMilliseconds;
      if (delayMs == 0 || now - since >= delayMs) {
        _locked = true;
        notifyListeners();
      }
    }
  }
}
