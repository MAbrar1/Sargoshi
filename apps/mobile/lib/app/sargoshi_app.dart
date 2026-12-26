// @summary Root Sargoshi app widget: wires localisation, the theme engine and inherited tokens into the Flutter shell.
// SG:ENG-03 — app shell with generated design tokens.
// SG:ENG-04 — theme engine with animated inherited tokens, contrast guard and schedule hook.
// SG:PRF-01 — shell keeps startup and frame work minimal; budgets live in perf/budgets.json and tools/perf-gate.mjs.
// SG:ENG-07 — English and Urdu localisations, locale resolution and first-frame app title.
// SG:LOC-01 — the selected locale sets text direction for the whole app, including RTL Urdu.
// SG:STL-01 — app language choice is read from the persisted provider.
// SG:PRF-08 — every route page sits in an error boundary with retry and report actions.
// SG:ENG-27 — starts the encrypted database runtime after the first frame and routes to /repair while a repair runs.
// SG:SCR-185 — /repair route opens the database repair progress screen.
// SG:ALR-25 — shows the pending database warning sheet on open.
// SG:STN-15 — propagates the persisted Database check setting to the runtime.
// SG:SCR-155 — /security route opens the Security centre alert list.
// SG:SCR-184 — /safe-mode route opens the Safe mode screen.
// SG:SCR-002 — /signup route opens the sign-up phone or email screen.
// SG:SCR-003 — /signup/verify route opens the one-time code screen.
// SG:SCR-004 — /signup/username route opens the choose username screen.
// SG:SCR-005 — /signup/age route opens the age gate wheel screen.
// SG:SCR-015 — /you/profile route opens the profile and field visibility screen.
// SG:SCR-020 — /you/username route opens the username change screen.
// SG:SCR-202 — /you/card route opens the profile card and share card editor.
// SG:PRV-14 — the app lock gate covers the whole app and locks after the chosen preset.
// SG:SCR-007 — /lock route opens app lock setup and the gate.
// SG:SCR-017 — /security/reglock route opens the registration lock PIN screen.
// SG:SCR-008 — /you/recovery route opens the recovery key screen.
// SG:SCR-018 — /security/passkeys route opens the passkeys and security keys screen.
// SG:ACC-13 — /signin/recovery route opens recovery-key sign-in.
// SG:ACC-12 — /you/devices route opens trusted-device approvals.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/adaptive/sg_lite_ui.dart';
import '../core/l10n/sg_language.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../data/sg_app_lock.dart';
import '../data/sg_database_check_setting.dart';
import '../data/sg_contacts.dart';
import '../data/sg_device_linking.dart';
import '../data/sg_database_runtime.dart';
import '../data/sg_safe_mode.dart';
import '../features/contacts/presentation/add_friend_screen.dart';
import '../features/contacts/presentation/contact_links_screen.dart';
import '../features/contacts/presentation/public_profile_screen.dart';
import '../features/profile/presentation/card_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/profile/presentation/username_screen.dart';
import '../features/repair/database_alert_sheet.dart';
import '../features/lock/presentation/lock_screen.dart';
import '../features/repair/repair_screen.dart';
import '../features/security/presentation/device_detail_screen.dart';
import '../features/security/presentation/device_link_screen.dart';
import '../features/security/presentation/devices_screen.dart';
import '../features/security/presentation/passkey_screen.dart';
import '../features/security/presentation/recovery_key_screen.dart';
import '../features/security/presentation/recovery_signin_screen.dart';
import '../features/security/presentation/registration_lock_screen.dart';
import '../features/signup/presentation/age_gate_screen.dart';
import '../features/signup/presentation/signup_screen.dart';
import '../features/signup/presentation/username_screen.dart';
import '../features/signup/presentation/verify_code_screen.dart';
import '../features/safe_mode/safe_mode_screen.dart';
import '../features/security/security_centre_screen.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/sg_platform_bridge.dart';
import '../shared/sg_error_boundary.dart';
import 'sg_shell.dart';

class SargoshiApp extends ConsumerStatefulWidget {
  const SargoshiApp({
    super.key,
    this.themeId = 'dusk',
    this.accentId = 'dawn',
    this.controller,
    this.databaseRuntime,
    this.initialSafeMode = const SgSafeModeSnapshot.normal(),
    this.deferDatabaseStart = false,
  });

  final String themeId;
  final String accentId;
  final SgThemeController? controller;
  final SgDatabaseRuntime? databaseRuntime;

  /// Safe mode state from the cached shell snapshot for the first frame.
  final SgSafeModeSnapshot initialSafeMode;

  /// When true the boot host starts the runtime after first paint through
  /// instant-start hydration instead of from the app's first post-frame callback.
  final bool deferDatabaseStart;

  @override
  ConsumerState<SargoshiApp> createState() => _SargoshiAppState();
}

class _SargoshiAppState extends ConsumerState<SargoshiApp>
    with WidgetsBindingObserver {
  late final SgThemeController _controller;
  late final bool _ownsController;
  late final SgAppLockController _appLock;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _repairRouteOpen = false;
  bool _alertSheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        SgThemeController(themeId: widget.themeId, accentId: widget.accentId);
    final initial = ref.read(sgInitialSettingsProvider);
    _appLock = SgAppLockController(
      bridge: ref.read(sgPlatformBridgeProvider),
      platform: ref.read(sgAppLockPlatformProvider),
      deriver: ref.read(sgAppLockPinDeriverProvider),
      initialMode: SgAppLockModeWire.fromWire(initial.appLockMode),
      initialLockAfter: SgLockAfterWire.fromWire(initial.lockAfter),
    );
    final runtime = widget.databaseRuntime;
    if (runtime != null) {
      runtime.repairState.addListener(_onRepairState);
      runtime.pendingAlert.addListener(_onPendingAlert);
      if (!widget.deferDatabaseStart) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_startDatabase(runtime));
        });
      }
    }
  }

  Future<void> _startDatabase(SgDatabaseRuntime runtime) async {
    try {
      await runtime.start();
    } on Object {
      // The failure state is exposed through the repair state and the runtime.
    }
    _onPendingAlert();
  }

  void _onRepairState() {
    final state = widget.databaseRuntime?.repairState.value;
    if (state == null || !state.isRepairing || _repairRouteOpen) return;
    _repairRouteOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final navigator = _navigatorKey.currentState;
      if (navigator == null) {
        _repairRouteOpen = false;
        return;
      }
      await navigator.pushNamed('/repair');
      _repairRouteOpen = false;
      if (mounted) _onPendingAlert();
    });
  }

  void _onPendingAlert() {
    if (_alertSheetOpen || _repairRouteOpen || !mounted) return;
    final alert = widget.databaseRuntime?.pendingAlert.value;
    if (alert == null) return;
    _alertSheetOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final context = _navigatorKey.currentContext;
      if (context == null || !mounted) {
        _alertSheetOpen = false;
        return;
      }
      try {
        await showSgDatabaseAlertSheet(context, alert);
      } finally {
        _alertSheetOpen = false;
      }
    });
  }

  @override
  void didUpdateWidget(covariant SargoshiApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null &&
        _ownsController &&
        (oldWidget.themeId != widget.themeId ||
            oldWidget.accentId != widget.accentId)) {
      _controller.select(themeId: widget.themeId, accentId: widget.accentId);
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) ref.invalidate(sgSystemLocaleProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLock.handleLifecycle(state);
  }

  @override
  void dispose() {
    widget.databaseRuntime?.repairState.removeListener(_onRepairState);
    widget.databaseRuntime?.pendingAlert.removeListener(_onPendingAlert);
    WidgetsBinding.instance.removeObserver(this);
    _appLock.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(sgResolvedLocaleProvider);
    ref.listen<SgDatabaseCheckMode>(sgDatabaseCheckModeProvider, (
      previous,
      next,
    ) {
      widget.databaseRuntime?.setCheckMode(next);
    });
    ref.listen<SgInitialSettings>(sgInitialSettingsProvider, (_, next) {
      _appLock.syncSettings(
        mode: SgAppLockModeWire.fromWire(next.appLockMode),
        lockAfter: SgLockAfterWire.fromWire(next.lockAfter),
      );
    });
    return SgThemeScope(
      controller: _controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        onGenerateTitle: (context) => SgLocalizations.of(context).appTitle,
        navigatorKey: _navigatorKey,
        routes: <String, WidgetBuilder>{
          '/repair': (_) => const SgRouteErrorBoundary(
            logEvent: 'repair',
            child: SgRepairScreen(),
          ),
          '/lock': (_) => SgRouteErrorBoundary(
            logEvent: 'lock',
            child: SgLockScreen(controller: _appLock, setup: true),
          ),
          '/security/reglock': (_) => const SgRouteErrorBoundary(
            logEvent: 'reglock',
            child: SgRegistrationLockScreen(),
          ),
          '/you/recovery': (_) => const SgRouteErrorBoundary(
            logEvent: 'recovery',
            child: SgRecoveryKeyScreen(),
          ),
          '/signin/recovery': (_) => const SgRouteErrorBoundary(
            logEvent: 'recovery_signin',
            child: SgRecoverySignInScreen(),
          ),
          '/you/devices': (_) => const SgRouteErrorBoundary(
            logEvent: 'devices',
            child: SgDevicesScreen(),
          ),
          '/you/devices/link': (_) => const SgRouteErrorBoundary(
            logEvent: 'device_link',
            child: SgDeviceLinkScreen(),
          ),
          '/add': (_) => const SgRouteErrorBoundary(
            logEvent: 'contacts_add',
            child: SgAddFriendScreen(),
          ),
          '/you/links': (_) => const SgRouteErrorBoundary(
            logEvent: 'contact_links',
            child: SgContactLinksScreen(),
          ),
          '/security/passkeys': (_) => const SgRouteErrorBoundary(
            logEvent: 'passkeys',
            child: SgPasskeyScreen(),
          ),
          '/security': (_) => const SgRouteErrorBoundary(
            logEvent: 'security',
            child: SgSecurityCentreScreen(),
          ),
          '/safe-mode': (_) => const SgRouteErrorBoundary(
            logEvent: 'safe_mode',
            child: SgSafeModeScreen(),
          ),
          '/signup': (_) => const SgRouteErrorBoundary(
            logEvent: 'signup',
            child: SgSignupScreen(),
          ),
          '/signup/verify': (_) => const SgRouteErrorBoundary(
            logEvent: 'signup_verify',
            child: SgVerifyCodeScreen(),
          ),
          '/signup/username': (_) => const SgRouteErrorBoundary(
            logEvent: 'signup_username',
            child: SgUsernameScreen(),
          ),
          '/signup/age': (_) => const SgRouteErrorBoundary(
            logEvent: 'signup_age',
            child: SgAgeGateScreen(),
          ),
          '/you/profile': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_profile',
            child: SgProfileScreen(),
          ),
          '/you/username': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_username',
            child: SgUsernameChangeScreen(),
          ),
          '/you/card': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_card',
            child: SgProfileCardScreen(),
          ),
        },
        onGenerateRoute: (settings) {
          final name = sgNormalizeDeepLinkRoute(settings.name ?? '');
          if (name == null) return null;
          if (name == '/add' || name.startsWith('/add?')) {
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'contacts_add_deep_link',
              builder: (_) => SgAddFriendScreen(
                initialInput: name == '/add'
                    ? null
                    : 'https://sargoshi.app$name',
              ),
            );
          }
          const contactPrefix = '/c/';
          if (name.startsWith(contactPrefix) &&
              name.length > contactPrefix.length) {
            final token = name.substring(contactPrefix.length);
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'contact_link_deep_link',
              builder: (_) => SgAddFriendScreen(
                initialInput: 'https://sargoshi.app/c/$token',
              ),
            );
          }
          const profilePrefix = '/u/';
          if (name.startsWith(profilePrefix) &&
              name.length > profilePrefix.length) {
            final username = Uri.decodeComponent(
              name.substring(profilePrefix.length),
            );
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'public_profile',
              builder: (_) => SgPublicProfileScreen(username: username),
            );
          }
          const prefix = '/you/devices/';
          if (name.startsWith(prefix) && name.length > prefix.length) {
            final id = Uri.decodeComponent(name.substring(prefix.length));
            final initial = settings.arguments is SgDeviceRecord
                ? settings.arguments! as SgDeviceRecord
                : null;
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'device_detail',
              builder: (_) =>
                  SgDeviceDetailScreen(deviceId: id, initial: initial),
            );
          }
          return null;
        },
        theme: SgThemeData.resolve(
          themeId: _controller.themeId,
          accentId: _controller.accentId,
        ).themeData,
        themeAnimationDuration: SgTokens.motion.standard,
        builder: (context, child) => SgThemeSurface(
          controller: _controller,
          child: SgLiteProfileBinder(child: child ?? const SizedBox.shrink()),
        ),
        home: SgRouteErrorBoundary(
          logEvent: 'home',
          child: ListenableBuilder(
            listenable: _appLock,
            builder: (context, _) => _appLock.locked
                ? SgLockScreen(controller: _appLock)
                : SgShell(initialSafeMode: widget.initialSafeMode),
          ),
        ),
      ),
    );
  }
}
