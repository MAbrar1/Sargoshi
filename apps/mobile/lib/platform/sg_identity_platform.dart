// @summary Platform bridge for profile media and share card actions: photo picker, audio name recording and playback, image save, share sheet and print.
// SG:ACC-06 — photo picker backed by the Android document picker, returning bytes off the UI isolate.
// SG:ACC-22 — audio pronunciation recording and share card save, share and print through the Android host.
import 'package:flutter/services.dart';

/// Audio clip recorded for name pronunciation.
class SgRecordedAudio {
  const SgRecordedAudio({required this.path, required this.durationMs});

  final String path;
  final int durationMs;
}

/// Side-effecting platform operations for the profile feature. Tests provide
/// a fake only in test folders.
abstract interface class SgIdentityPlatform {
  Future<Uint8List?> pickPhoto();
  Future<bool> startAudioRecording();
  Future<SgRecordedAudio?> stopAudioRecording();
  Future<void> playAudio(String path);
  Future<void> stopAudio();
  Future<void> deleteAudio(String path);
  Future<String?> saveShareImage(Uint8List png, String filename);
  Future<bool> shareShareImage(Uint8List png, String filename, String text);
  Future<bool> printShareImage(Uint8List png, String title);
}

/// Real MethodChannel bridge to MainActivity; all file and media work happens
/// in the Android host, not on the Dart UI isolate.
class MethodChannelSgIdentityPlatform implements SgIdentityPlatform {
  const MethodChannelSgIdentityPlatform();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<Uint8List?> pickPhoto() async {
    final raw = await _channel.invokeMethod<Uint8List>('pickPhoto');
    return raw == null ? null : Uint8List.fromList(raw);
  }

  @override
  Future<bool> startAudioRecording() async {
    final started = await _channel.invokeMethod<bool>('startAudioRecording');
    return started ?? false;
  }

  @override
  Future<SgRecordedAudio?> stopAudioRecording() async {
    final raw = await _channel.invokeMapMethod<Object?, Object?>(
      'stopAudioRecording',
    );
    if (raw == null) return null;
    final path = raw['path'];
    final durationMs = raw['durationMs'];
    if (path is! String || path.isEmpty || durationMs is! num) return null;
    return SgRecordedAudio(path: path, durationMs: durationMs.toInt());
  }

  @override
  Future<void> playAudio(String path) async {
    await _channel.invokeMethod<void>('playAudio', <String, Object>{
      'path': path,
    });
  }

  @override
  Future<void> stopAudio() async {
    await _channel.invokeMethod<void>('stopAudio');
  }

  @override
  Future<void> deleteAudio(String path) async {
    await _channel.invokeMethod<void>('deleteAudio', <String, Object>{
      'path': path,
    });
  }

  @override
  Future<String?> saveShareImage(Uint8List png, String filename) {
    return _channel.invokeMethod<String>('saveShareImage', <String, Object>{
      'bytes': png,
      'filename': filename,
    });
  }

  @override
  Future<bool> shareShareImage(
    Uint8List png,
    String filename,
    String text,
  ) async {
    final shared = await _channel.invokeMethod<bool>(
      'shareShareImage',
      <String, Object>{'bytes': png, 'filename': filename, 'text': text},
    );
    return shared ?? false;
  }

  @override
  Future<bool> printShareImage(Uint8List png, String title) async {
    final started = await _channel.invokeMethod<bool>(
      'printShareImage',
      <String, Object>{'bytes': png, 'title': title},
    );
    return started ?? false;
  }
}
