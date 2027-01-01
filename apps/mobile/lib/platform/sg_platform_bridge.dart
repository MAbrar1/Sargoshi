// @summary Platform bridge to the Android host: real device facts and settings over one typed MethodChannel, plus the Riverpod bridge provider.
// SG:ENG-06 — reads RAM, low-RAM flag, SoC strings, SDK and thermal status from the host once off the UI isolate.
// SG:STG-06 — reads and writes persisted setting values for Lite UI mode, tier override, app language and number style.
// SG:STL-01 — app language and number style are loaded once before the first frame.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Preference keys shared with MainActivity.kt.
class SgSettingKeys {
  static const String liteUiMode = 'lite_ui_mode';
  static const String tierOverride = 'tier_override';
  static const String appLanguage = 'app_language';
  static const String numberStyle = 'number_style';
  static const String databaseCheckMode = 'database_check_mode';
  static const String appLockMode = 'app_lock_mode';
  static const String appLockAfter = 'lock_after';
  static const String appLockCredential = 'app_lock_credential';
  static const String appLockFailedAttempts = 'app_lock_failed_attempts';
  static const String appLockNextAttemptMs = 'app_lock_next_attempt_ms';
  static const String regLockEnabled = 'reg_lock_enabled';
  static const String regLockLastConfirmedMs = 'reg_lock_last_confirmed_ms';
  static const String recoveryKitSavedAtMs = 'recovery_kit_saved_at_ms';
  static const String recoveryQuizPassedAtMs = 'recovery_quiz_passed_at_ms';
  static const String recoverySignInAllowed = 'recovery_signin_allowed';

  /// Pending invite target from a Play Install Referrer (`invite:<user>`,
  /// `c:<token>` or `none`). SG:GRW-03
  static const String pendingInvite = 'pending_invite';

  /// Pending ALR-20 wiped notice (`pending` or `none`). SG:ALR-20
  static const String wipedNotice = 'wiped_notice';

  /// STC-11 remote wipe on sign-out (`ask`, `always`, `never`). SG:STC-11
  static const String remoteWipeOnSignOut = 'remote_wipe_on_signout';

  /// STE-04 undo send (`off`, `5s`). SG:STE-04
  static const String undoSend = 'undo_send';

  /// Comma-separated recent mention usernames, newest first. SG:MSG-02
  static const String mentionRecency = 'mention_recency';

  /// SG:ORG-13 — global chat list density (Compact, Comfortable, Cards).
  static const String chatListDensity = 'chat_list_density';

  /// SG:ORG-01 STE-12 — archive stays or unarchives on a new message.
  static const String archivedChats = 'archived_chats';

  /// SG:ORG-05 — remappable swipe actions for the chat list, first-use preview flag.
  static const String chatSwipeActions = 'chat_swipe_actions';
  static const String chatSwipePreviewed = 'chat_swipe_previewed';

  /// SG:ORG-01 STE-13 — chat folders feature state from settings.csv.
  static const String chatFolders = 'chat_folders';

  /// SG:MSG-06 STB-06 — global read receipts default (`on`, `off`).
  static const String readReceipts = 'read_receipts';

  /// SG:MSG-07 STB-07 — typing indicator master switch (`on`, `off`).
  static const String typingIndicator = 'typing_indicator';

  /// SG:MSG-08 STB-08 — link previews on the sender phone (`on`, `off`).
  static const String linkPreviews = 'link_previews';

  /// SG:MSG-33 STB-25 — activity indicators as `typing,recording,media` (`on`/`off`).
  static const String activityIndicators = 'activity_indicators';

  /// SG:MSG-37 STE-42 — show the contact local time in the chat header (`on`, `off`).
  static const String showTheirTime = 'show_their_time';

  /// SG:MSG-34 STB-24 — peek from the chat list without sending a read receipt (`on`, `off`).
  static const String peekWithoutReceipt = 'peek_without_read';

  /// SG:MSG-35 STE-41 — short pause before sending highly forwarded content (`on`, `off`).
  static const String forwardManyPause = 'forward_many_pause';

  /// SG:MSG-25 STE-18 — Threads on or off (`on`, `off`, default `on`).
  static const String threadsEnabled = 'threads_enabled';

  /// SG:MSG-20 STE-06 — rich text on or off (`on`, `off`).
  static const String richText = 'rich_text';

  /// SG:MSG-04 — forward recipient limit while Message Rules arrive in P07B.
  static const String forwardMaxRecipients = 'forward_max_recipients';

  /// SG:MSG-13 STE-15 — global Message info switch (`on`, `off`, default `on`).
  static const String messageInfo = 'message_info';

  /// SG:LOC-13 STL-07 — Pakistani formats (`on`, `off`, default `on`).
  static const String pakistaniFormats = 'pakistani_formats';

  /// SG:EXP-05 — comma-separated recent emoji, newest first.
  static const String emojiRecents = 'emoji_recents';

  /// SG:EXP-05 — remembered skin tone name.
  static const String emojiSkinTone = 'emoji_skin_tone';
}

/// Android PowerManager thermal status values 0..6.
enum SgThermalStatus {
  none,
  light,
  moderate,
  severe,
  critical,
  emergency,
  shutdown,
}

/// Real device facts collected once from the Android host.
class SgDeviceFacts {
  const SgDeviceFacts({
    required this.totalRamBytes,
    required this.isLowRamDevice,
    required this.socManufacturer,
    required this.socModel,
    required this.androidSdkInt,
    required this.thermalStatus,
  });

  final int totalRamBytes;
  final bool isLowRamDevice;
  final String socManufacturer;
  final String socModel;
  final int androidSdkInt;
  final SgThermalStatus thermalStatus;

  /// Serializes device facts for the cached shell startup file. Contains no
  /// identifiers, only RAM, low-RAM flag, SoC names, SDK level and thermal status.
  Map<String, Object> toMap() => <String, Object>{
    'totalRamBytes': totalRamBytes,
    'isLowRamDevice': isLowRamDevice,
    'socManufacturer': socManufacturer,
    'socModel': socModel,
    'androidSdkInt': androidSdkInt,
    'thermalStatus': thermalStatus.index,
  };

  factory SgDeviceFacts.fromMap(Map<Object?, Object?> map) {
    int readInt(String key) {
      final value = map[key];
      if (value is int) return value;
      throw FormatException(
        'Device facts field "$key" must be an int, got $value',
      );
    }

    bool readBool(String key) {
      final value = map[key];
      if (value is bool) return value;
      throw FormatException(
        'Device facts field "$key" must be a bool, got $value',
      );
    }

    String readString(String key) {
      final value = map[key];
      if (value is String) return value;
      throw FormatException(
        'Device facts field "$key" must be a String, got $value',
      );
    }

    final totalRamBytes = readInt('totalRamBytes');
    if (totalRamBytes <= 0) {
      throw const FormatException(
        'Device facts field "totalRamBytes" must be positive',
      );
    }
    final sdk = readInt('androidSdkInt');
    if (sdk <= 0) {
      throw const FormatException(
        'Device facts field "androidSdkInt" must be positive',
      );
    }
    final thermal = readInt('thermalStatus');
    if (thermal < 0 || thermal >= SgThermalStatus.values.length) {
      throw FormatException(
        'Device facts field "thermalStatus" is out of range: $thermal',
      );
    }
    return SgDeviceFacts(
      totalRamBytes: totalRamBytes,
      isLowRamDevice: readBool('isLowRamDevice'),
      socManufacturer: readString('socManufacturer'),
      socModel: readString('socModel'),
      androidSdkInt: sdk,
      thermalStatus: SgThermalStatus.values[thermal],
    );
  }
}

/// App settings loaded before the first frame. Defaults match the blueprint: Lite UI Auto, no tier override.
class SgInitialSettings {
  const SgInitialSettings({
    this.liteUiMode = 'auto',
    this.tierOverride = '',
    this.appLanguage = 'system',
    this.numberStyle = 'western',
    this.databaseCheckMode = 'daily',
    this.appLockMode = 'off',
    this.lockAfter = '1m',
  });

  final String liteUiMode;
  final String tierOverride;
  final String appLanguage;
  final String numberStyle;
  final String databaseCheckMode;
  final String appLockMode;
  final String lockAfter;
}

final sgInitialSettingsProvider = Provider<SgInitialSettings>(
  (ref) => const SgInitialSettings(),
);

/// Crash-loop state returned by the native crash counter at startup.
class SgStartupState {
  const SgStartupState({required this.recentCrashes, required this.safeMode});

  final int recentCrashes;
  final bool safeMode;
}

/// Typed boundary to the Android host so tests can supply their own implementation only in test code.
abstract interface class SgPlatformBridge {
  Future<SgDeviceFacts> readDeviceFacts();
  Future<String?> readSetting(String key);
  Future<void> writeSetting(String key, String value);
  Future<SgStartupState> beginStartup();
  Future<void> markStartupHealthy();
  Future<void> clearCrashHistory();
}

/// Real MethodChannel bridge. The native side does all disk and system reads, not the Dart UI isolate.
class MethodChannelSgPlatformBridge implements SgPlatformBridge {
  const MethodChannelSgPlatformBridge();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<SgDeviceFacts> readDeviceFacts() async {
    final raw = await _channel.invokeMapMethod<Object?, Object?>(
      'readDeviceFacts',
    );
    if (raw == null) {
      throw StateError('The Android host returned no device facts');
    }
    return SgDeviceFacts.fromMap(raw);
  }

  @override
  Future<String?> readSetting(String key) {
    return _channel.invokeMethod<String>('readSetting', <String, Object>{
      'key': key,
    });
  }

  @override
  Future<void> writeSetting(String key, String value) async {
    await _channel.invokeMethod<void>('writeSetting', <String, Object>{
      'key': key,
      'value': value,
    });
  }

  @override
  Future<SgStartupState> beginStartup() async {
    final raw = await _channel.invokeMapMethod<Object?, Object?>(
      'beginStartup',
    );
    final crashes = raw?['recentCrashes'];
    final safeMode = raw?['safeMode'];
    if (crashes is! int || safeMode is! bool) {
      throw StateError('Android host returned an invalid startup state');
    }
    return SgStartupState(recentCrashes: crashes, safeMode: safeMode);
  }

  @override
  Future<void> markStartupHealthy() async {
    await _channel.invokeMethod<void>('markStartupHealthy');
  }

  @override
  Future<void> clearCrashHistory() async {
    await _channel.invokeMethod<void>('clearCrashHistory');
  }
}

final sgPlatformBridgeProvider = Provider<SgPlatformBridge>(
  (ref) => const MethodChannelSgPlatformBridge(),
);
