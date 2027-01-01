// @summary Test doubles and app builder for the profile, username, status and card screens: fake encrypted store, gateway API and media platform.
// SG:ACC-06 SG:ACC-10 SG:ACC-22 SG:EXP-06 SG:SCR-015 SG:SCR-020 SG:SCR-201 SG:SCR-202 SG:CMP-34
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_identity_platform.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import 'sg_test_support.dart';

SgLocalIdentity testIdentity({
  String username = 'ali_123',
  String displayName = 'Ali Khan',
  int? usernameChangedAtMs,
  String? reservedUsername,
  int? reservedUntilMs,
  Uint8List? identitySecret,
}) {
  return SgLocalIdentity(
    username: username,
    displayName: displayName,
    accountId: 'acct-1',
    deviceId: 'dev-1',
    accessToken: 'at_secret_token',
    refreshToken: 'rf_secret_token',
    identitySecret:
        identitySecret ?? Uint8List.fromList(<int>[1, 2, 3, 4]),
    usernameChangedAtMs: usernameChangedAtMs,
    reservedUsername: reservedUsername,
    reservedUntilMs: reservedUntilMs,
  );
}

SgProfile testProfile({
  String username = 'ali_123',
  String displayName = 'Ali Khan',
  String bio = 'Quiet conversations only.',
  Uint8List? photo,
  SgVisibility nameVisibility = SgVisibility.contacts,
  SgVisibility photoVisibility = SgVisibility.contacts,
  SgVisibility bioVisibility = SgVisibility.contacts,
  String accentId = 'dawn',
  String bannerId = 'dawn',
  List<SgProfileLink> links = const <SgProfileLink>[],
  String? audioPath,
  int? audioDurationMs,
  SgVisibility audioVisibility = SgVisibility.contacts,
}) {
  return SgProfile(
    displayName: displayName,
    bio: bio,
    username: username,
    photo: photo,
    nameVisibility: nameVisibility,
    photoVisibility: photoVisibility,
    bioVisibility: bioVisibility,
    accentId: accentId,
    bannerId: bannerId,
    links: links,
    audioPath: audioPath,
    audioDurationMs: audioDurationMs,
    audioVisibility: audioVisibility,
    updatedAtMs: 1700000000000,
  );
}

Uint8List testPngBytes() => Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  1,
  2,
  3,
  4,
]);

class FakeIdentityStore implements SgIdentityStore {
  FakeIdentityStore({this.account, this.profile, this.status});

  SgLocalIdentity? account;
  SgProfile? profile;
  SgStatus? status;
  Object? accountError;
  Object? profileError;
  Object? statusError;
  Object? saveProfileError;
  Object? saveStatusError;
  Object? clearStatusError;
  Object? usernameError;
  SgProfile? savedProfile;
  SgStatus? savedStatus;
  String? appliedUsername;
  int? appliedChangedAtMs;
  String? appliedReservedUsername;
  int? appliedReservedUntilMs;
  int saveProfileCalls = 0;
  int saveStatusCalls = 0;
  int clearStatusCalls = 0;
  int applyUsernameCalls = 0;

  @override
  Future<SgLocalIdentity?> loadAccount() async {
    final error = accountError;
    if (error != null) throw error;
    return account;
  }

  @override
  Future<SgProfile?> loadProfile() async {
    final error = profileError;
    if (error != null) throw error;
    return profile;
  }

  @override
  Future<void> saveProfile(SgProfile profile) async {
    saveProfileCalls++;
    final error = saveProfileError;
    if (error != null) throw error;
    savedProfile = profile;
    this.profile = profile;
  }

  @override
  Future<SgStatus?> loadStatus() async {
    final error = statusError;
    if (error != null) throw error;
    return status;
  }

  @override
  Future<void> saveStatus(SgStatus status) async {
    saveStatusCalls++;
    final error = saveStatusError;
    if (error != null) throw error;
    savedStatus = status;
    this.status = status;
  }

  @override
  Future<void> clearStatus() async {
    clearStatusCalls++;
    final error = clearStatusError;
    if (error != null) throw error;
    status = null;
  }

  @override
  Future<void> applyUsernameChange({
    required String username,
    required int changedAtMs,
    required String reservedUsername,
    required int reservedUntilMs,
  }) async {
    applyUsernameCalls++;
    final error = usernameError;
    if (error != null) throw error;
    appliedUsername = username;
    appliedChangedAtMs = changedAtMs;
    appliedReservedUsername = reservedUsername;
    appliedReservedUntilMs = reservedUntilMs;
    final current = account;
    if (current != null) {
      account = SgLocalIdentity(
        username: username,
        displayName: current.displayName,
        accountId: current.accountId,
        deviceId: current.deviceId,
        accessToken: current.accessToken,
        refreshToken: current.refreshToken,
        usernameChangedAtMs: changedAtMs,
        reservedUsername: reservedUsername,
        reservedUntilMs: reservedUntilMs,
      );
    }
  }
}

class FakeIdentityApi implements SgIdentityApi {
  Future<SgUsernameCheck> Function(String username)? onCheck;
  Future<SgUsernameChangeResult> Function(String username)? onChange;
  final List<String> checked = <String>[];
  final List<String> changed = <String>[];
  bool closed = false;

  @override
  Future<SgUsernameCheck> checkUsername({
    required String accessToken,
    required String username,
  }) async {
    checked.add(username);
    final handler = onCheck;
    if (handler != null) return handler(username);
    return SgUsernameCheck(username: username, available: true);
  }

  @override
  Future<SgUsernameChangeResult> changeUsername({
    required String accessToken,
    required String username,
  }) async {
    changed.add(username);
    final handler = onChange;
    if (handler != null) return handler(username);
    final changedAt = 1700000000000;
    return SgUsernameChangeResult(
      username: username,
      changedAtMs: changedAt,
      nextChangeAtMs: changedAt + sgUsernameCooldownMs,
      reservedUsername: 'ali_123',
      reservedUntilMs: changedAt + sgUsernameCooldownMs,
    );
  }

  @override
  void close() {
    closed = true;
  }
}

class FakeIdentityPlatform implements SgIdentityPlatform {
  Uint8List? photoBytes;
  Object? pickError;
  bool startRecordingResult = true;
  Object? startError;
  SgRecordedAudio? recordedAudio;
  Object? playError;
  String? saveResult = 'content://media/external/images/media/1';
  bool shareResult = true;
  bool printResult = true;
  Object? saveError;
  Object? shareError;
  Object? printError;
  final List<String> played = <String>[];
  final List<String> deleted = <String>[];
  final List<String> savedFilenames = <String>[];
  final List<Uint8List> savedBytes = <Uint8List>[];
  final List<String> sharedTexts = <String>[];
  final List<String> printedTitles = <String>[];
  int pickCalls = 0;
  int startRecordingCalls = 0;
  int stopRecordingCalls = 0;
  int stopAudioCalls = 0;

  @override
  Future<Uint8List?> pickPhoto() async {
    pickCalls++;
    final error = pickError;
    if (error != null) throw error;
    return photoBytes;
  }

  @override
  Future<bool> startAudioRecording() async {
    startRecordingCalls++;
    final error = startError;
    if (error != null) throw error;
    return startRecordingResult;
  }

  @override
  Future<SgRecordedAudio?> stopAudioRecording() async {
    stopRecordingCalls++;
    return recordedAudio ??
        const SgRecordedAudio(path: '/data/name.m4a', durationMs: 900);
  }

  @override
  Future<void> playAudio(String path) async {
    final error = playError;
    if (error != null) throw error;
    played.add(path);
  }

  @override
  Future<void> stopAudio() async {
    stopAudioCalls++;
  }

  @override
  Future<void> deleteAudio(String path) async {
    deleted.add(path);
  }

  @override
  Future<String?> saveShareImage(Uint8List png, String filename) async {
    final error = saveError;
    if (error != null) throw error;
    savedFilenames.add(filename);
    savedBytes.add(png);
    return saveResult;
  }

  @override
  Future<bool> shareShareImage(
    Uint8List png,
    String filename,
    String text,
  ) async {
    final error = shareError;
    if (error != null) throw error;
    savedFilenames.add(filename);
    sharedTexts.add(text);
    return shareResult;
  }

  @override
  Future<bool> printShareImage(Uint8List png, String title) async {
    final error = printError;
    if (error != null) throw error;
    printedTitles.add(title);
    return printResult;
  }
}

List<Override> sgProfileOverrides({
  SgLocalIdentity? account,
  SgProfile? profile,
  SgStatus? status,
  FakeIdentityStore? store,
  FakeIdentityApi? api,
  FakeIdentityPlatform? platform,
  Object? accountError,
  Object? profileError,
  Object? statusError,
  Completer<void>? accountGate,
  Completer<void>? profileGate,
  Completer<void>? statusGate,
}) {
  final identityStore =
      store ??
      FakeIdentityStore(account: account, profile: profile, status: status);
  return <Override>[
    sgIdentityStoreProvider.overrideWithValue(identityStore),
    sgIdentityApiProvider.overrideWithValue(api ?? FakeIdentityApi()),
    sgIdentityPlatformProvider.overrideWithValue(
      platform ?? FakeIdentityPlatform(),
    ),
    sgLocalAccountProvider.overrideWith((ref) async {
      if (accountGate != null) await accountGate.future;
      if (accountError != null) throw accountError;
      return account;
    }),
    sgProfileProvider.overrideWith((ref) async {
      if (profileGate != null) await profileGate.future;
      if (profileError != null) throw profileError;
      return profile;
    }),
    sgStatusProvider.overrideWith((ref) async {
      if (statusGate != null) await statusGate.future;
      if (statusError != null) throw statusError;
      return status;
    }),
  ];
}

Widget sgProfileTestApp({
  required Widget home,
  SgLocalIdentity? account,
  SgProfile? profile,
  SgStatus? status,
  FakeIdentityStore? store,
  FakeIdentityApi? api,
  FakeIdentityPlatform? platform,
  Object? accountError,
  Object? profileError,
  Object? statusError,
  Completer<void>? accountGate,
  Completer<void>? profileGate,
  Completer<void>? statusGate,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
  String themeId = 'dusk',
  List<RouteSettings>? pushedRoutes,
  Map<String, WidgetBuilder>? routes,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return ProviderScope(
    key: UniqueKey(),
    overrides: <Override>[
      sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
      sgDeviceFactsProvider.overrideWithValue(testT2Facts),
      sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
      ...sgProfileOverrides(
        account: account,
        profile: profile,
        status: status,
        store: store,
        api: api,
        platform: platform,
        accountError: accountError,
        profileError: profileError,
        statusError: statusError,
        accountGate: accountGate,
        profileGate: profileGate,
        statusGate: statusGate,
      ),
    ],
    child: SgThemeScope(
      controller: SgThemeController(themeId: themeId, accentId: 'dawn'),
      child: MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        theme: resolved.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: textScaler),
          child: child ?? const SizedBox.shrink(),
        ),
        routes: routes ?? const <String, WidgetBuilder>{},
        onGenerateRoute: (settings) {
          pushedRoutes?.add(settings);
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              body: Center(child: Text('route:${settings.name}')),
            ),
          );
        },
        home: KeyedSubtree(key: UniqueKey(), child: home),
      ),
    ),
  );
}

Finder sgProfileText(String fragment) => find.byWidgetPredicate(
  (widget) =>
      (widget is SgBidiText && widget.text.contains(fragment)) ||
      (widget is Text && (widget.data ?? '').contains(fragment)),
);
