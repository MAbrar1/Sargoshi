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
// SG:GRW-03 — a Play Install Referrer invite link opens /add after sign-up.
// SG:ACC-08 — account switch applies per-account lock settings and notification channels.
// SG:ACC-16 — applies a pending remote wipe on the next connection.
// SG:ALR-20 — shows the wiped notice sheet on the next open.
// SG:SCR-001 — /welcome route opens the three-page welcome screen.
// SG:SCR-006 — /setup route opens secure setup.
// SG:SCR-022 — /you/data-request route opens Request my data.
// SG:SCR-023 — /you/delete route opens Delete account.
// SG:SCR-021 — /security/inactive route opens Inactive account.
// SG:ALR-01 SG:ALR-03 SG:ALR-07 — server alerts open the alert sheet and are saved to the alert log.
// SG:ALR-04 — three wrong app PINs save a local alert and open the reset sheet.
// SG:ALR-12 — the contact links screen warns when the link expires soon.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/adaptive/sg_lite_ui.dart';
import '../core/l10n/sg_language.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../data/sg_account_lifecycle.dart';
import '../data/sg_app_lock.dart';
import '../data/sg_database_check_setting.dart';
import '../data/sg_contacts.dart';
import '../data/sg_device_linking.dart';
import '../data/sg_database_runtime.dart';
import '../data/sg_identity_store.dart';
import '../data/sg_safe_mode.dart';
import '../features/account/application/sg_account_lifecycle_providers.dart';
import '../features/account/presentation/data_request_screen.dart';
import '../features/account/presentation/delete_account_screen.dart';
import '../features/account/presentation/inactive_screen.dart';
import '../features/account/presentation/secure_setup_screen.dart';
import '../features/account/presentation/welcome_screen.dart';
import '../features/contacts/presentation/add_friend_screen.dart';
import '../features/contacts/presentation/contact_links_screen.dart';
import '../features/contacts/presentation/public_profile_screen.dart';
import '../features/profile/application/sg_profile_providers.dart';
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
import '../features/security/application/sg_account_security_providers.dart';
import '../features/security/presentation/registration_lock_screen.dart';
import '../features/security/presentation/security_alert_sheet.dart';
import '../features/security/presentation/wiped_notice_sheet.dart';
import '../features/signup/presentation/age_gate_screen.dart';
import '../features/signup/presentation/signup_screen.dart';
import '../features/signup/presentation/username_screen.dart';
import '../features/signup/presentation/verify_code_screen.dart';
import '../features/safe_mode/safe_mode_screen.dart';
import '../features/security/security_centre_screen.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/sg_install_referrer.dart';
import '../platform/sg_notification_channels.dart';
import '../platform/sg_platform_bridge.dart';
import '../platform/sg_wipe_keys.dart';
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
  bool _installReferrerChecked = false;
  bool _inviteCheckRunning = false;
  bool _inviteRouteOpen = false;
  bool _wipedNoticeShown = false;
  bool _applyingAccountLock = false;
  Timer? _deferredBootstrap;
  String? _activeAccountId;
  String? _lockPersistedSignature;
  String? _wipeCheckedAccountId;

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
    _appLock.addListener(_onAppLockChanged);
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
    if (widget.deferDatabaseStart) {
      // The instant-start host must paint the cached shell before any platform
      // setting read. The referrer and wipe checks run shortly after that paint.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _deferredBootstrap = Timer(const Duration(milliseconds: 250), () {
          if (!mounted) return;
          unawaited(_bootstrapInstallReferrer());
          unawaited(_bootstrapWipedNotice());
        });
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_bootstrapInstallReferrer());
        unawaited(_bootstrapWipedNotice());
      });
    }
  }

  /// Applies per-account lock settings, creates the account notification
  /// channel and checks for a pending remote wipe. SG:ACC-08 SG:ACC-16
  bool _alertSyncRunning = false;

  /// Pulls server alerts into the alert log and opens sheets for new ones.
  /// SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
  Future<void> _syncAccountAlerts(SgLocalIdentity account) async {
    final runtime = widget.databaseRuntime;
    if (runtime == null || _alertSyncRunning) return;
    _alertSyncRunning = true;
    try {
      final added = await ref.read(sgServerAlertSyncProvider)(
        accessToken: account.accessToken,
        runtime: runtime,
      );
      for (final alert in added) {
        if (!mounted || _appLock.locked) return;
        const known = <String>{
          'ALR-01',
          'ALR-03',
          'ALR-07',
          'inactivity_reminder',
        };
        if (!known.contains(alert.alertId)) continue;
        final context = _navigatorKey.currentContext;
        if (context == null || !context.mounted) continue;
        await showSgSecurityAlertSheet(context, alertId: alert.alertId);
      }
    } on Object {
      // Alerts fail silently and retry on the next account load.
    } finally {
      _alertSyncRunning = false;
    }
  }

  /// Saves the ALR-04 local log entry for three wrong gate PINs. SG:ALR-04
  Future<void> _recordWrongPinAlert() async {
    final runtime = widget.databaseRuntime;
    if (runtime == null) return;
    try {
      await sgRecordWrongPinAlert(runtime);
    } on Object {
      // The local alert log must never block the lock gate.
    }
  }

  /// ALR-04 Reset: clears the local lock and account data, then signs out.
  Future<void> _resetAfterWrongPin() async {
    await _appLock.configure(
      mode: SgAppLockMode.off,
      lockAfter: _appLock.lockAfter,
    );
    try {
      await ref.read(sgWipeKeysProvider).clearLocalKeys();
    } on Object {
      // The offline reset still clears the app lock and local data below.
    }
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.appLockMode, SgAppLockMode.off.wireValue);
    final store = ref.read(sgAccountsStoreProvider);
    if (store != null) await store.clearForWipe();
    _activeAccountId = null;
    _wipeCheckedAccountId = null;
    _lockPersistedSignature = null;
    ref.invalidate(sgLocalAccountProvider);
    if (!mounted) return;
    await _navigatorKey.currentState?.pushNamedAndRemoveUntil(
      '/welcome',
      (_) => false,
    );
  }

  Future<void> _onAccountReady(SgLocalIdentity account) async {
    if (!mounted) return;
    final initial = _activeAccountId == null;
    final switched =
        !initial && _activeAccountId != account.accountId;
    final store = ref.read(sgAccountsStoreProvider);
    if (initial && account.lockMode == 'off' && account.lockAfter == '1m') {
      // First load after the schema migration adopts the device-level lock
      // setting for the existing account instead of clearing it.
      if (store != null) {
        unawaited(
          store.updateActiveLockSettings(
            lockMode: _appLock.mode.wireValue,
            lockAfter: _appLock.lockAfter.wireValue,
          ),
        );
      }
      _lockPersistedSignature =
          '${_appLock.mode.wireValue}|${_appLock.lockAfter.wireValue}';
    } else if (initial || switched) {
      _applyingAccountLock = true;
      _appLock.syncSettings(
        mode: SgAppLockModeWire.fromWire(account.lockMode),
        lockAfter: SgLockAfterWire.fromWire(account.lockAfter),
      );
      _applyingAccountLock = false;
      _lockPersistedSignature =
          '${_appLock.mode.wireValue}|${_appLock.lockAfter.wireValue}';
    }
    _activeAccountId = account.accountId;
    try {
      await ref
          .read(sgNotificationChannelsProvider)
          .ensureAccountChannel(
            channelId: sgAccountNotificationChannelId(account.accountId),
            accountName: account.displayName,
          );
    } on Object {
      // Channel setup must not block the shell.
    }
    if (_wipeCheckedAccountId != account.accountId) {
      _wipeCheckedAccountId = account.accountId;
      final applier = ref.read(sgRemoteWipeApplierProvider);
      if (applier != null) {
        unawaited(() async {
          try {
            final applied = await applier.applyIfPending(account);
            if (applied && mounted) unawaited(_bootstrapWipedNotice());
          } on Object {
            // Offline or server errors retry on the next connection.
          }
        }());
      }
    }
    if (initial || switched) unawaited(_syncAccountAlerts(account));
    unawaited(_maybeOpenPendingInvite());
  }

  /// Shows ALR-20 once when the platform flag is pending and the app is
  /// unlocked. SG:ALR-20
  Future<void> _bootstrapWipedNotice() async {
    if (_wipedNoticeShown || _appLock.locked || !mounted) return;
    try {
      final applier = ref.read(sgRemoteWipeApplierProvider);
      if (applier != null && await applier.finishInterruptedWipe()) {
        if (!mounted) return;
      }
      final bridge = ref.read(sgPlatformBridgeProvider);
      final state = await bridge.readSetting(SgSettingKeys.wipedNotice);
      if (state != 'pending' || !mounted || _appLock.locked) return;
      _wipedNoticeShown = true;
      await bridge.writeSetting(SgSettingKeys.wipedNotice, 'none');
      final context = _navigatorKey.currentContext;
      if (context == null || !context.mounted || !mounted) {
        _wipedNoticeShown = false;
        return;
      }
      await showSgWipedNoticeSheet(context);
    } on Object {
      _wipedNoticeShown = false;
    }
  }

  /// Reads the Play Install Referrer once and keeps a valid invite pending
  /// until the user has an account and the app is unlocked. SG:GRW-03
  Future<void> _bootstrapInstallReferrer() async {
    if (_installReferrerChecked) return;
    _installReferrerChecked = true;
    try {
      final bridge = ref.read(sgPlatformBridgeProvider);
      var pending = await bridge.readSetting(SgSettingKeys.pendingInvite);
      if (pending == null || pending.isEmpty || pending == 'none') {
        final raw = await ref
            .read(sgInstallReferrerPlatformProvider)
            .readReferrer();
        final input = raw == null ? null : sgParseInstallReferrer(raw);
        if (input != null) {
          final value = sgPendingInviteValue(input);
          await bridge.writeSetting(SgSettingKeys.pendingInvite, value);
          pending = value;
        }
      }
      if (sgParsePendingInvite(pending) != null) {
        unawaited(_maybeOpenPendingInvite());
      }
    } on Object {
      // Deferred deep links are best effort and never block startup.
    }
  }

  void _onAppLockChanged() {
    if (_appLock.locked) return;
    unawaited(_maybeOpenPendingInvite());
    unawaited(_bootstrapWipedNotice());
    if (_activeAccountId != null && !_applyingAccountLock) {
      final signature =
          '${_appLock.mode.wireValue}|${_appLock.lockAfter.wireValue}';
      if (signature != _lockPersistedSignature) {
        _lockPersistedSignature = signature;
        final store = ref.read(sgAccountsStoreProvider);
        if (store != null) {
          unawaited(
            store.updateActiveLockSettings(
              lockMode: _appLock.mode.wireValue,
              lockAfter: _appLock.lockAfter.wireValue,
            ),
          );
        }
      }
    }
  }

  Future<void> _maybeOpenPendingInvite() async {
    if (_inviteCheckRunning || _inviteRouteOpen || !mounted) return;
    if (_appLock.locked) return;
    _inviteCheckRunning = true;
    try {
      final bridge = ref.read(sgPlatformBridgeProvider);
      final pending = await bridge.readSetting(SgSettingKeys.pendingInvite);
      final input = sgParsePendingInvite(pending);
      if (input == null) return;
      final account = await ref.read(sgLocalAccountProvider.future);
      if (account == null || !mounted || _appLock.locked) return;
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;
      _inviteRouteOpen = true;
      await bridge.writeSetting(SgSettingKeys.pendingInvite, 'none');
      await navigator.pushNamed(sgRouteForInviteInput(input));
    } on Object {
      // Keep the pending invite if navigation could not open.
    } finally {
      _inviteRouteOpen = false;
      _inviteCheckRunning = false;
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
    _deferredBootstrap?.cancel();
    widget.databaseRuntime?.repairState.removeListener(_onRepairState);
    widget.databaseRuntime?.pendingAlert.removeListener(_onPendingAlert);
    _appLock.removeListener(_onAppLockChanged);
    WidgetsBinding.instance.removeObserver(this);
    _appLock.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(sgResolvedLocaleProvider);
    ref.listen(sgLocalAccountProvider, (previous, next) {
      final account = next.asData?.value;
      if (account != null) {
        unawaited(_onAccountReady(account));
        return;
      }
      if (previous?.asData?.value != null) {
        _activeAccountId = null;
        _wipeCheckedAccountId = null;
      }
    });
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
          '/welcome': (_) => const SgRouteErrorBoundary(
            logEvent: 'welcome',
            child: SgWelcomeScreen(),
          ),
          '/setup': (_) => const SgRouteErrorBoundary(
            logEvent: 'setup',
            child: SgSecureSetupScreen(),
          ),
          '/you/data-request': (_) => const SgRouteErrorBoundary(
            logEvent: 'data_request',
            child: SgDataRequestScreen(),
          ),
          '/you/delete': (_) => const SgRouteErrorBoundary(
            logEvent: 'delete_account',
            child: SgDeleteAccountScreen(),
          ),
          '/security/inactive': (_) => const SgRouteErrorBoundary(
            logEvent: 'inactive_account',
            child: SgInactiveAccountScreen(),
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
                ? SgLockScreen(
                    controller: _appLock,
                    onWrongPinLimit: _recordWrongPinAlert,
                    onResetAfterWrongPin: _resetAfterWrongPin,
                  )
                : SgShell(initialSafeMode: widget.initialSafeMode),
          ),
        ),
      ),
    );
  }
}
