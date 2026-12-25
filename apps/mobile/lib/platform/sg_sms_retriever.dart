// @summary Android SMS Retriever bridge: starts the Play services one-tap SMS receiver without SMS permission, returns the app hash and streams incoming verification messages.
// SG:ACC-01 — auto-fill the one-time code from an SMS without asking for SMS permission.
import 'dart:async';

import 'package:flutter/services.dart';

/// Platform boundary for the Android SMS Retriever API. Tests provide their
/// own implementation only in test directories.
abstract interface class SgSmsRetriever {
  Stream<String> get messages;
  Future<String?> start();
  Future<void> stop();
  void dispose();
}

class MethodChannelSgSmsRetriever implements SgSmsRetriever {
  static const MethodChannel _channel = MethodChannel(
    'app.sargoshi/sms_retriever',
  );
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  bool _handlerSet = false;

  void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'smsCodeReceived') {
        final text = call.arguments;
        if (text is String && text.isNotEmpty) _messages.add(text);
      }
      return null;
    });
  }

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Future<String?> start() async {
    _ensureHandler();
    try {
      return await _channel.invokeMethod<String>('startSmsRetriever');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stopSmsRetriever');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_messages.close());
  }
}
