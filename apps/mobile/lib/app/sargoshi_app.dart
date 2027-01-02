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
// SG:SCR-001 — /welcome route opens the three-page welcome flow.
// SG:SCR-006 — /setup route opens Secure setup.
// SG:SCR-021 — /security/inactive route opens the inactive account manager.
// SG:SCR-022 — /you/data-request route opens Request my data.
// SG:SCR-023 — /you/delete route opens Delete account.
// SG:ALR-04 — three wrong app PINs record a saved alert entry.
// SG:JNY-01 — first-run welcome and secure setup routes.
// SG:SCR-034 — /chats/queue route opens the waiting-to-send queue screen.
// SG:SCR-027 — /chats/{chatId} route opens the chat with the reaction picker sheet.
// SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13 — /chats opens the chat list.
// SG:SCR-035 — /chats/folders route opens the folders manager.
// SG:SCR-036 — /chats/archived route opens archived chats.
// SG:MSG-10 — /search route opens the global search overlay.
// SG:SCR-030 — /search route opens the global search overlay.
// SG:SCR-037 — /chats/starred route opens the Starred messages screen.
// SG:SCR-038 — /chats/saved route opens Saved Messages.
// SG:SCR-039 — /you/personas route opens the Personas manager.
// SG:SCR-031 — /chats/{chatId}/info route opens chat info.
// SG:SCR-032 — /chats/{chatId}/media route opens the chat media gallery.
// SG:SCR-040 — /chats/{chatId}/rules route opens the message rules screen.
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
import '../data/sg_identity_store.dart';
import '../data/sg_safe_mode.dart';
import '../features/chats/presentation/archived_screen.dart';
import '../features/chats/presentation/chat_list_screen.dart';
import '../features/chats/presentation/chat_info_screen.dart';
import '../features/chats/presentation/message_rules_screen.dart';
import '../features/chats/presentation/chat_screen.dart';
import '../features/chats/presentation/message_link_screen.dart';
import '../features/chats/presentation/thread_screen.dart';
import '../features/chats/presentation/cleanup_screen.dart';
import '../features/chats/presentation/collections_screen.dart';
import '../features/chats/presentation/scheduled_screen.dart';
import '../features/chats/presentation/smart_folders_screen.dart';
import '../features/chats/presentation/threads_inbox_screen.dart';
import '../features/chats/presentation/folders_screen.dart';
import '../features/chats/presentation/media_gallery_screen.dart';
import '../features/chats/presentation/personas_screen.dart';
import '../features/chats/presentation/saved_screen.dart';
import '../features/chats/presentation/starred_screen.dart';
import '../features/chats/presentation/queue_screen.dart';
import '../features/chats/presentation/search_screen.dart';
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
import '../features/security/presentation/wiped_notice_sheet.dart';
import '../features/signup/presentation/age_gate_screen.dart';
import '../features/signup/presentation/signup_screen.dart';
import '../features/signup/presentation/username_screen.dart';
import '../features/signup/presentation/verify_code_screen.dart';
import '../features/safe_mode/safe_mode_screen.dart';
import '../features/security/security_centre_screen.dart';
import '../features/lifecycle/presentation/data_request_screen.dart';
import '../features/lifecycle/presentation/delete_account_screen.dart';
import '../features/lifecycle/presentation/inactive_account_screen.dart';
import '../features/lifecycle/presentation/secure_setup_screen.dart';
import '../features/lifecycle/presentation/welcome_screen.dart';
import '../data/sg_lifecycle_alerts.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/sg_install_referrer.dart';
import '../platform/sg_notification_channels.dart';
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
      onThirdFailure: () {
        final runtime = widget.databaseRuntime;
        if (runtime == null || !runtime.isStarted) return;
        unawaited(sgRecordLifecycleAlert(runtime, 'ALR-04'));
      },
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
      final l10n = await SgLocalizations.delegate.load(
        ref.read(sgResolvedLocaleProvider),
      );
      await ref
          .read(sgNotificationChannelsProvider)
          .ensureAccountChannel(
            channelId: sgAccountNotificationChannelId(account.accountId),
            accountName: account.displayName,
            description: l10n.notificationChannelDescription,
          );
    } on Object {
      // Channel setup must not block the shell.
    }
    await _maybeApplyRemoteWipe(account);
    unawaited(_maybeOpenPendingInvite());
  }

  /// Checks once per account activation; a failed check clears the marker so
  /// the next resume or account load retries it. SG:ACC-16
  Future<void> _maybeApplyRemoteWipe(SgLocalIdentity account) async {
    if (_wipeCheckedAccountId == account.accountId) return;
    final applier = ref.read(sgRemoteWipeApplierProvider);
    if (applier == null) return;
    try {
      final applied = await applier.applyIfPending(account);
      _wipeCheckedAccountId = account.accountId;
      if (applied && mounted) unawaited(_bootstrapWipedNotice());
    } on Object {
      // Offline or server errors retry on the next connection or resume.
      _wipeCheckedAccountId = null;
    }
  }

  /// Shows ALR-20 once when the platform flag is pending and the app is
  /// unlocked. SG:ALR-20
  Future<void> _bootstrapWipedNotice() async {
    if (_wipedNoticeShown || _appLock.locked || !mounted) return;
    try {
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
      try {
        await navigator.pushNamed(sgRouteForInviteInput(input));
      } on Object {
        await bridge.writeSetting(
          SgSettingKeys.pendingInvite,
          sgPendingInviteValue(input),
        );
        rethrow;
      }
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
    if (state == AppLifecycleState.resumed) {
      _wipeCheckedAccountId = null;
      final account = ref.read(sgLocalAccountProvider).asData?.value;
      if (account != null) unawaited(_maybeApplyRemoteWipe(account));
    }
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
          '/chats': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats',
            child: SgChatListScreen(),
          ),
          '/chats/folders': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_folders',
            child: SgFoldersScreen(),
          ),
          '/chats/archived': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_archived',
            child: SgArchivedScreen(),
          ),
          '/chats/starred': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_starred',
            child: SgStarredScreen(),
          ),
          '/chats/saved': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_saved',
            child: SgSavedScreen(),
          ),
          '/you/personas': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_personas',
            child: SgPersonasScreen(),
          ),
          '/chats/queue': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_queue',
            child: SgWaitingQueueScreen(),
          ),
          '/chats/threads': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_threads',
            child: SgThreadsInboxScreen(),
          ),
          '/chats/collections': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_collections',
            child: SgCollectionsScreen(),
          ),
          '/chats/folders/smart': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_smart_folders',
            child: SgSmartFoldersScreen(),
          ),
          '/settings/chats/cleanup': (_) => const SgRouteErrorBoundary(
            logEvent: 'chats_cleanup',
            child: SgCleanupScreen(),
          ),
          '/search': (_) => const SgRouteErrorBoundary(
            logEvent: 'search',
            child: SgGlobalSearchScreen(),
          ),
          '/repair': (_) => const SgRouteErrorBoundary(
            logEvent: 'repair',
            child: SgRepairScreen(),
          ),
          '/welcome': (_) => const SgRouteErrorBoundary(
            logEvent: 'welcome',
            child: SgWelcomeScreen(),
          ),
          '/setup': (_) => const SgRouteErrorBoundary(
            logEvent: 'setup',
            child: SgSecureSetupScreen(),
          ),
          '/security/inactive': (_) => const SgRouteErrorBoundary(
            logEvent: 'security_inactive',
            child: SgInactiveAccountScreen(),
          ),
          '/you/data-request': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_data_request',
            child: SgDataRequestScreen(),
          ),
          '/you/delete': (_) => const SgRouteErrorBoundary(
            logEvent: 'you_delete',
            child: SgDeleteAccountScreen(),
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
          final queryIndex = name.indexOf('?');
          final routePath = queryIndex < 0
              ? name
              : name.substring(0, queryIndex);
          final routeQuery = queryIndex < 0
              ? const <String, String>{}
              : Uri.splitQueryString(name.substring(queryIndex + 1));
          const messageLinkPrefix = '/m/';
          if (routePath.startsWith(messageLinkPrefix) &&
              routePath.length > messageLinkPrefix.length) {
            final token = Uri.decodeComponent(
              routePath.substring(messageLinkPrefix.length),
            );
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'message_link',
              builder: (_) => SgMessageLinkScreen(token: token),
            );
          }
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
          if (routePath.startsWith(contactPrefix) &&
              routePath.length > contactPrefix.length) {
            final token = routePath.substring(contactPrefix.length);
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'contact_link_deep_link',
              builder: (_) => SgAddFriendScreen(
                initialInput: 'https://sargoshi.app/c/$token',
              ),
            );
          }
          const collectionPrefix = '/collections/';
          if (routePath.startsWith(collectionPrefix) &&
              routePath.length > collectionPrefix.length) {
            final token = Uri.decodeComponent(
              routePath.substring(collectionPrefix.length),
            );
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'shared_collection',
              builder: (_) => SgCollectionsScreen(sharedToken: token),
            );
          }
          const profilePrefix = '/u/';
          if (routePath.startsWith(profilePrefix) &&
              routePath.length > profilePrefix.length) {
            final username = Uri.decodeComponent(
              routePath.substring(profilePrefix.length),
            );
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'public_profile',
              builder: (_) => SgPublicProfileScreen(username: username),
            );
          }
          const chatPrefix = '/chats/';
          if (routePath.startsWith(chatPrefix) &&
              routePath.length > chatPrefix.length) {
            final rest = routePath.substring(chatPrefix.length);
            final slash = rest.indexOf('/');
            if (slash > 0) {
              final chatId = Uri.decodeComponent(rest.substring(0, slash));
              final sub = rest.substring(slash + 1);
              if (sub == 'info') {
                return SgErrorRoute<void>(
                  settings: settings,
                  logEvent: 'chat_info',
                  builder: (_) => SgChatInfoScreen(chatId: chatId),
                );
              }
              if (sub == 'media') {
                return SgErrorRoute<void>(
                  settings: settings,
                  logEvent: 'chat_media',
                  builder: (_) => SgMediaGalleryScreen(chatId: chatId),
                );
              }
              if (sub == 'rules') {
                return SgErrorRoute<void>(
                  settings: settings,
                  logEvent: 'chat_rules',
                  builder: (_) => SgMessageRulesScreen(chatId: chatId),
                );
              }
              if (sub == 'scheduled') {
                return SgErrorRoute<void>(
                  settings: settings,
                  logEvent: 'chat_scheduled',
                  builder: (_) => SgScheduledScreen(chatId: chatId),
                );
              }
              const threadPrefix = 'thread/';
              if (sub.startsWith(threadPrefix) &&
                  sub.length > threadPrefix.length) {
                final rootId = Uri.decodeComponent(
                  sub.substring(threadPrefix.length),
                );
                return SgErrorRoute<void>(
                  settings: settings,
                  logEvent: 'chat_thread_view',
                  builder: (_) => SgThreadScreen(
                    chatId: chatId,
                    rootMessageId: rootId,
                  ),
                );
              }
              return null;
            }
          }
          if (routePath.startsWith(chatPrefix) &&
              routePath.length > chatPrefix.length &&
              routePath != '/chats/queue' &&
              routePath != '/chats/folders' &&
              routePath != '/chats/archived' &&
              routePath != '/chats/starred' &&
              routePath != '/chats/saved' &&
              routePath != '/chats/threads' &&
              routePath != '/chats/collections' &&
              routePath != '/chats/folders/smart') {
            final chatId = Uri.decodeComponent(
              routePath.substring(chatPrefix.length),
            );
            return SgErrorRoute<void>(
              settings: settings,
              logEvent: 'chat_thread',
              builder: (_) => SgChatScreen(
                chatId: chatId,
                initialMessageId: routeQuery['msg'],
              ),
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
