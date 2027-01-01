// @summary STC-11 remote wipe on sign-out setting: Ask, Always or Never, persisted in private settings and read by device sign-out flows.
// SG:STC-11 — Remote wipe on sign-out options Ask, Always, Never; default Ask; scope G.
// SG:ACC-16 — sign-out can queue a remote wipe after biometric confirmation.
import '../platform/sg_platform_bridge.dart';

enum SgRemoteWipeOnSignOut { ask, always, never }

extension SgRemoteWipeOnSignOutWire on SgRemoteWipeOnSignOut {
  String get wireValue => switch (this) {
    SgRemoteWipeOnSignOut.ask => 'ask',
    SgRemoteWipeOnSignOut.always => 'always',
    SgRemoteWipeOnSignOut.never => 'never',
  };

  static SgRemoteWipeOnSignOut fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgRemoteWipeSetting.defaultValue;
    for (final option in SgRemoteWipeOnSignOut.values) {
      if (option.wireValue == text) return option;
    }
    return SgRemoteWipeSetting.defaultValue;
  }
}

/// STC-11 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
abstract final class SgRemoteWipeSetting {
  static const String id = 'STC-11';
  static const String groupLetter = 'C';
  static const String labelKey = 'stc11Label';
  static const String scope = 'G';
  static const String featureId = 'ACC-16';
  static const String settingText = 'Remote wipe on sign-out';
  static const String optionsText = 'Ask, Always, Never';
  static const String defaultValueText = 'Ask';
  static const SgRemoteWipeOnSignOut defaultValue = SgRemoteWipeOnSignOut.ask;
  static const List<SgRemoteWipeOnSignOut> options = <SgRemoteWipeOnSignOut>[
    SgRemoteWipeOnSignOut.ask,
    SgRemoteWipeOnSignOut.always,
    SgRemoteWipeOnSignOut.never,
  ];
}

Future<SgRemoteWipeOnSignOut> sgReadRemoteWipeSetting(
  SgPlatformBridge bridge,
) async {
  try {
    final raw = await bridge.readSetting(SgSettingKeys.remoteWipeOnSignOut);
    return SgRemoteWipeOnSignOutWire.fromWire(raw);
  } on Object {
    return SgRemoteWipeSetting.defaultValue;
  }
}

Future<void> sgWriteRemoteWipeSetting(
  SgPlatformBridge bridge,
  SgRemoteWipeOnSignOut value,
) => bridge.writeSetting(SgSettingKeys.remoteWipeOnSignOut, value.wireValue);
