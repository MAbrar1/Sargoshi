// @summary Quick-tool models for P07B-S02: Peek without read receipt (STB-24), Forwarded many times pause (STE-41), Whisper Send slide gesture state and the platform voice recorder bridge for voice-first replies.
// SG:MSG-17 — hold send and slide up: distance to progress, armed threshold and rising haptic steps.
// SG:MSG-34 STB-24 — Peek without read receipt setting reads and writes the global platform key.
// SG:MSG-35 STE-41 — Forwarded many times pause setting and threshold helpers.
// SG:MSG-38 — voice note recorder bridge returns duration and audio data for a quoted reply.
import 'package:flutter/services.dart';

import '../platform/sg_platform_bridge.dart';

/// STB-24 global setting: Peek without read receipt. SG:MSG-34
abstract final class SgPeekWithoutReceiptSetting {
  static const String id = 'STB-24';
  static const String key = 'peek_without_read';
  static const bool defaultValue = true;
}

/// STE-41 global setting: Forwarded many times pause. SG:MSG-35
abstract final class SgForwardManyPauseSetting {
  static const String id = 'STE-41';
  static const String key = 'forward_many_pause';
  static const bool defaultValue = true;
}

Future<bool> _readOnOff(
  SgPlatformBridge? bridge,
  String key,
  bool fallback,
) async {
  if (bridge == null) return fallback;
  try {
    final raw = await bridge.readSetting(key);
    if (raw == 'on') return true;
    if (raw == 'off') return false;
  } on Object {
    // A missing platform binding keeps the documented default.
  }
  return fallback;
}

Future<void> _writeOnOff(SgPlatformBridge bridge, String key, bool value) =>
    bridge.writeSetting(key, value ? 'on' : 'off');

Future<bool> sgReadPeekWithoutReceipt(SgPlatformBridge? bridge) => _readOnOff(
  bridge,
  SgPeekWithoutReceiptSetting.key,
  SgPeekWithoutReceiptSetting.defaultValue,
);

Future<void> sgWritePeekWithoutReceipt(SgPlatformBridge bridge, bool value) =>
    _writeOnOff(bridge, SgPeekWithoutReceiptSetting.key, value);

Future<bool> sgReadForwardManyPause(SgPlatformBridge? bridge) => _readOnOff(
  bridge,
  SgForwardManyPauseSetting.key,
  SgForwardManyPauseSetting.defaultValue,
);

Future<void> sgWriteForwardManyPause(SgPlatformBridge bridge, bool value) =>
    _writeOnOff(bridge, SgForwardManyPauseSetting.key, value);

/// STE-18 global setting: Threads. SG:MSG-25
abstract final class SgThreadsEnabledSetting {
  static const String id = 'STE-18';
  static const String key = 'threads_enabled';
  static const bool defaultValue = true;
}

Future<bool> sgReadThreadsEnabled(SgPlatformBridge? bridge) => _readOnOff(
  bridge,
  SgThreadsEnabledSetting.key,
  SgThreadsEnabledSetting.defaultValue,
);

Future<void> sgWriteThreadsEnabled(SgPlatformBridge bridge, bool value) =>
    _writeOnOff(bridge, SgThreadsEnabledSetting.key, value);

/// Distance the finger must slide up before Whisper Send arms. SG:MSG-17
const double sgWhisperSlideUpPx = 48;

/// Longest slide distance used for the fade preview progress. SG:MSG-17
const double sgWhisperFullSlidePx = 96;

/// Pause before sending highly forwarded content when STE-41 is On. SG:MSG-35
const Duration sgForwardManyPause = Duration(milliseconds: 1500);

/// Visual state of the Whisper Send hold-and-slide gesture. SG:MSG-17
class SgWhisperGestureState {
  const SgWhisperGestureState({this.active = false, this.dy = 0});

  final bool active;

  /// Upward drag distance in logical pixels (positive means up).
  final double dy;

  /// 0..1 fade preview progress. SG:MSG-17
  double get progress => (dy / sgWhisperFullSlidePx).clamp(0.0, 1.0).toDouble();

  /// True once the slide passed the release threshold. SG:MSG-17
  bool get armed => dy >= sgWhisperSlideUpPx;

  /// Number of rising haptic steps reached (0..3). SG:MSG-17
  int get hapticStep => dy <= 0
      ? 0
      : dy >= sgWhisperFullSlidePx
      ? 3
      : dy >= sgWhisperSlideUpPx
      ? 2
      : 1;

  SgWhisperGestureState copyWith({bool? active, double? dy}) =>
      SgWhisperGestureState(active: active ?? this.active, dy: dy ?? this.dy);
}

/// Soft rising haptic feedback while sliding up. Uses Flutter platform haptics;
/// no plugin is added. SG:MSG-17
Future<void> sgWhisperHapticStep(int step) async {
  switch (step) {
    case 1:
      await HapticFeedback.selectionClick();
    case 2:
      await HapticFeedback.lightImpact();
    case 3:
      await HapticFeedback.mediumImpact();
  }
}

/// One finished voice note recording. SG:MSG-38
class SgRecordedVoice {
  const SgRecordedVoice({required this.base64, required this.durationMs});
  final String base64;
  final int durationMs;
}

/// Recorder backend used by voice-first replies. Production uses the platform
/// channel; widget tests use a test double. SG:MSG-38
abstract interface class SgVoiceRecorderBackend {
  Future<void> start();
  Future<SgRecordedVoice?> stop();
  Future<void> cancel();
  Future<void> play(String base64);
  Future<void> stopPlay();
}

/// Android MediaRecorder and MediaPlayer bridge over the existing
/// `app.sargoshi/platform` audio methods: recording returns base64 bytes, so
/// the UI isolate never reads or writes audio files. SG:MSG-38
class SgPlatformVoiceRecorder implements SgVoiceRecorderBackend {
  SgPlatformVoiceRecorder({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('app.sargoshi/platform');

  final MethodChannel _channel;

  @override
  Future<void> start() async {
    final started = await _channel.invokeMethod<bool>('startAudioRecording');
    if (started != true) {
      throw StateError('Voice recording did not start');
    }
  }

  @override
  Future<SgRecordedVoice?> stop() async {
    final result = await _channel.invokeMapMethod<String, Object?>(
      'stopAudioRecording',
    );
    if (result == null) return null;
    final data = result['base64'];
    final duration = result['durationMs'];
    if (data is! String || data.isEmpty) return null;
    final ms = duration is int ? duration : 0;
    if (ms <= 0) return null;
    return SgRecordedVoice(base64: data, durationMs: ms);
  }

  @override
  Future<void> cancel() async {
    // Stop the recorder and discard the audio; playback is not involved.
    try {
      await _channel.invokeMethod<Object?>('stopAudioRecording');
    } on Object {
      // A recorder that already stopped needs no second stop.
    }
  }

  @override
  Future<void> play(String base64) => _channel.invokeMethod<void>(
    'playVoiceNote',
    <String, Object?>{'base64': base64},
  );

  @override
  Future<void> stopPlay() => _channel.invokeMethod<void>('stopAudio');
}
