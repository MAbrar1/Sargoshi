// @summary Shared sign-up chrome and state panels: skeleton loading, empty hint, error with retry, offline and permission-denied cards using tokens.
// SG:SCR-002 SG:SCR-003 SG:SCR-004 SG:SCR-005
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../domain/sg_signup_state.dart';

class SgSignupScaffold extends StatelessWidget {
  const SgSignupScaffold({
    super.key,
    required this.title,
    required this.child,
    this.scaffoldKey,
  });

  final String title;
  final Widget child;
  final Key? scaffoldKey;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        title: SgBidiText(title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[child],
          ),
        ),
      ),
    );
  }
}

class SgSignupStatePanel extends StatelessWidget {
  const SgSignupStatePanel({
    super.key,
    required this.status,
    required this.message,
    required this.onRetry,
    this.retryLabel,
  });

  final SgSignupViewStatus status;
  final String message;
  final VoidCallback onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final retry = retryLabel ?? l10n.signupRetry;
    switch (status) {
      case SgSignupViewStatus.ready:
      case SgSignupViewStatus.empty:
        return const SizedBox.shrink();
      case SgSignupViewStatus.loading:
        return Semantics(
          label: l10n.signupLoading,
          liveRegion: true,
          child: Column(
            key: const Key('sg-signup-loading'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SgSkeleton(
                variant: SgSkeletonVariant.card,
                animate: false,
              ),
              SizedBox(height: SgTokens.space[3]),
              const SgSkeleton(
                variant: SgSkeletonVariant.listRow,
                animate: false,
              ),
              SizedBox(height: SgTokens.space[3]),
              const SgSkeleton(
                variant: SgSkeletonVariant.listRow,
                animate: false,
              ),
            ],
          ),
        );
      case SgSignupViewStatus.error:
        return _panel(
          keyName: 'sg-signup-error',
          level: SgAlertLevel.critical,
          title: l10n.signupErrorTitle,
          message: message,
          retryLabel: retry,
        );
      case SgSignupViewStatus.offline:
        return _panel(
          keyName: 'sg-signup-offline',
          level: SgAlertLevel.warning,
          title: l10n.signupOfflineTitle,
          message: message.isEmpty ? l10n.signupOffline : message,
          retryLabel: retry,
        );
      case SgSignupViewStatus.permissionDenied:
        return _panel(
          keyName: 'sg-signup-permission',
          level: SgAlertLevel.warning,
          title: l10n.signupPermissionTitle,
          message: message.isEmpty ? l10n.signupPermissionDenied : message,
          retryLabel: retry,
        );
    }
  }

  Widget _panel({
    required String keyName,
    required SgAlertLevel level,
    required String title,
    required String message,
    required String retryLabel,
  }) {
    return Column(
      key: Key(keyName),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(level: level, title: title, message: message, tall: true),
        SizedBox(height: SgTokens.space[3]),
        SgTonalButton(
          key: const Key('sg-signup-retry'),
          label: retryLabel,
          icon: 'clock-counter-clockwise',
          onPressed: onRetry,
        ),
      ],
    );
  }
}

class SgSignupEmptyHint extends StatelessWidget {
  const SgSignupEmptyHint({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final theme = Theme.of(context);
    return Container(
      key: const Key('sg-signup-empty'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(color: sg.line),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SgBidiText(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: sg.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            message,
            style: theme.textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
        ],
      ),
    );
  }
}

SgSignupViewStatus sgSignupStatusFor(SgSignupException error) {
  return switch (error.kind) {
    SgSignupErrorKind.offline => SgSignupViewStatus.offline,
    SgSignupErrorKind.permissionDenied => SgSignupViewStatus.permissionDenied,
    _ => SgSignupViewStatus.error,
  };
}

String sgSignupMessageFor(
  SgSignupException error,
  SgLocalizations l10n, {
  required String fallback,
  bool voice = false,
}) {
  return switch (error.kind) {
    SgSignupErrorKind.offline => l10n.signupOffline,
    SgSignupErrorKind.permissionDenied => l10n.signupPermissionDenied,
    SgSignupErrorKind.rateLimited => l10n.signupRateLimited,
    SgSignupErrorKind.deliveryFailed =>
      voice ? l10n.signupVoiceUnavailable : fallback,
    SgSignupErrorKind.notConfigured =>
      voice ? l10n.signupVoiceUnavailable : l10n.signupServerError,
    SgSignupErrorKind.channelInvalid => l10n.signupServerError,
    SgSignupErrorKind.server => l10n.signupServerError,
    SgSignupErrorKind.invalidResponse => l10n.signupServerError,
    _ => fallback,
  };
}
