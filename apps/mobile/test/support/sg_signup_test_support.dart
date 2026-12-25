// @summary Test doubles for the sign-up screens and client: recording gateway API, in-memory encrypted-store stand-in and SMS Retriever that emits real SMS bodies.
// SG:ACC-01 SG:ACC-21 SG:SCR-002 SG:SCR-003 SG:SCR-004 SG:SCR-005
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_signup_api.dart';
import 'package:sargoshi/data/sg_signup_models.dart';
import 'package:sargoshi/data/sg_signup_store.dart';
import 'package:sargoshi/features/signup/application/sg_signup_providers.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/platform/sg_sms_retriever.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import 'sg_test_support.dart';

class SentCode {
  const SentCode(this.identifier, this.channel);
  final String identifier;
  final SgSignupChannel channel;
}

class VerifiedCode {
  const VerifiedCode(this.identifier, this.code);
  final String identifier;
  final String code;
}

class RegisteredRequest {
  const RegisteredRequest({
    required this.username,
    required this.displayName,
    required this.registrationToken,
    required this.deviceName,
  });
  final String username;
  final String displayName;
  final String registrationToken;
  final String deviceName;
}

class AgeBandRequest {
  const AgeBandRequest(this.accessToken, this.band);
  final String accessToken;
  final SgAgeBand band;
}

class FakeSignupApi implements SgSignupApi {
  final List<SentCode> sent = <SentCode>[];
  final List<VerifiedCode> verified = <VerifiedCode>[];
  final List<RegisteredRequest> registered = <RegisteredRequest>[];
  final List<AgeBandRequest> ageBands = <AgeBandRequest>[];
  Object? sendError;
  Object? verifyError;
  Object? registerError;
  Object? ageError;
  Completer<void>? sendGate;
  Completer<void>? verifyGate;
  Completer<void>? registerGate;
  Completer<void>? ageGate;
  String registrationToken = 'rt_test_token';
  bool closed = false;

  @override
  Future<void> sendCode({
    required String identifier,
    required SgSignupChannel channel,
  }) async {
    sent.add(SentCode(identifier, channel));
    final gate = sendGate;
    if (gate != null) await gate.future;
    final error = sendError;
    if (error != null) throw error;
  }

  @override
  Future<String> verifyCode({
    required String identifier,
    required String code,
  }) async {
    verified.add(VerifiedCode(identifier, code));
    final gate = verifyGate;
    if (gate != null) await gate.future;
    final error = verifyError;
    if (error != null) throw error;
    return registrationToken;
  }

  @override
  Future<SgSignupAccount> registerAccount({
    required String username,
    required String displayName,
    required String registrationToken,
    required String deviceName,
  }) async {
    registered.add(
      RegisteredRequest(
        username: username,
        displayName: displayName,
        registrationToken: registrationToken,
        deviceName: deviceName,
      ),
    );
    final gate = registerGate;
    if (gate != null) await gate.future;
    final error = registerError;
    if (error != null) throw error;
    return testSignupAccount(username: username, displayName: displayName);
  }

  @override
  Future<void> setAgeBand({
    required String accessToken,
    required SgAgeBand band,
  }) async {
    ageBands.add(AgeBandRequest(accessToken, band));
    final gate = ageGate;
    if (gate != null) await gate.future;
    final error = ageError;
    if (error != null) throw error;
  }

  @override
  void close() {
    closed = true;
  }
}

class FakeSignupStore implements SgSignupStore {
  SgSignupAccount? savedAccount;
  SgAgeProfile? savedProfile;
  Object? saveAccountError;
  Object? saveAgeError;
  int saveAccountCalls = 0;
  int saveAgeCalls = 0;

  @override
  Future<void> saveAccount(
    SgSignupAccount account, {
    required int nowMs,
  }) async {
    saveAccountCalls++;
    final error = saveAccountError;
    if (error != null) throw error;
    savedAccount = account;
  }

  @override
  Future<SgSignupAccount?> loadAccount() async => savedAccount;

  @override
  Future<void> saveAgeProfile(SgAgeProfile profile) async {
    saveAgeCalls++;
    final error = saveAgeError;
    if (error != null) throw error;
    savedProfile = profile;
  }

  @override
  Future<SgAgeProfile?> loadAgeProfile() async => savedProfile;
}

class FakeSmsRetriever implements SgSmsRetriever {
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  int starts = 0;
  int stops = 0;
  bool disposed = false;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Future<String?> start() async {
    starts++;
    return 'FA+9qCX9VSu';
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  void emit(String text) {
    if (!_messages.isClosed) _messages.add(text);
  }

  @override
  void dispose() {
    disposed = true;
    unawaited(_messages.close());
  }
}

SgSignupAccount testSignupAccount({
  String username = 'ali_123',
  String displayName = 'ali_123',
}) {
  return SgSignupAccount(
    username: username,
    displayName: displayName,
    accountId: 'acct-1',
    deviceId: 'dev-1',
    identitySecret: Uint8List.fromList(<int>[1, 2, 3]),
    prekeySecrets: Uint8List.fromList(<int>[4, 5]),
    accessToken: 'at_secret_token',
    refreshToken: 'rf_secret_token',
  );
}

List<Override> sgSignupOverrides({
  required FakeSignupApi api,
  FakeSignupStore? store,
  SgSmsRetriever? smsRetriever,
}) {
  return <Override>[
    sgSignupApiProvider.overrideWithValue(api),
    sgSignupStoreProvider.overrideWithValue(store),
    if (smsRetriever != null)
      sgSmsRetrieverProvider.overrideWithValue(smsRetriever),
    sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
    sgDeviceFactsProvider.overrideWithValue(testT2Facts),
    sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
  ];
}

Widget sgSignupTestApp({
  required Widget home,
  required FakeSignupApi api,
  FakeSignupStore? store,
  SgSmsRetriever? smsRetriever,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
  String themeId = 'dusk',
  List<RouteSettings>? pushedRoutes,
  Map<String, WidgetBuilder>? routes,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return ProviderScope(
    overrides: sgSignupOverrides(
      api: api,
      store: store,
      smsRetriever: smsRetriever,
    ),
    child: SgThemeScope(
      controller: SgThemeController(themeId: themeId, accentId: 'dawn'),
      child: MaterialApp(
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

Finder sgAnyText(String fragment) => find.byWidgetPredicate(
  (widget) =>
      (widget is SgBidiText && widget.text.contains(fragment)) ||
      (widget is Text && (widget.data ?? '').contains(fragment)),
);
