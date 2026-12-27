// @summary Shared account lifecycle chrome and state helpers: screen scaffold with RTL title, loading skeleton, error, offline, permission denied and empty panels.
// SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../data/sg_gateway_http.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';

/// Screen-level state for lifecycle screens.
enum SgLifecycleViewState {
  loading,
  ready,
  empty,
  error,
  offline,
  permissionDenied,
}

/// Maps gateway and storage errors to screen states.
SgLifecycleViewState sgLifecycleStateForError(Object error) {
  if (error is SgGatewayHttpException) {
    if (error.offline) return SgLifecycleViewState.offline;
    if (error.statusCode == 403) return SgLifecycleViewState.permissionDenied;
  }
  if (error is PermissionDeniedException) {
    return SgLifecycleViewState.permissionDenied;
  }
  return SgLifecycleViewState.error;
}

/// Standard lifecycle screen frame with token colours and a back arrow.
class SgLifecycleScaffold extends StatelessWidget {
  const SgLifecycleScaffold({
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
      body: SafeArea(child: child),
    );
  }
}

/// Loading skeleton panel.
class SgLifecycleLoading extends StatelessWidget {
  const SgLifecycleLoading({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Padding(
        key: const Key('sg-lifecycle-loading'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          children: <Widget>[
            const SgSkeleton(variant: SgSkeletonVariant.card),
            SizedBox(height: SgTokens.space[3]),
            const SgSkeleton(variant: SgSkeletonVariant.listRow),
            SizedBox(height: SgTokens.space[3]),
            const SgSkeleton(variant: SgSkeletonVariant.listRow),
          ],
        ),
      ),
    );
  }
}

/// Error, offline or permission denied panel with a retry action.
class SgLifecycleProblemPanel extends StatelessWidget {
  const SgLifecycleProblemPanel({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return Center(
      key: const Key('sg-lifecycle-problem'),
      child: Padding(
        padding: EdgeInsets.all(SgTokens.space[5]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SgAlertCard(
              level: SgAlertLevel.warning,
              title: title,
              message: message,
            ),
            SizedBox(height: SgTokens.space[3]),
            if (onRetry != null)
              SgTonalButton(
                key: const Key('sg-lifecycle-retry'),
                label: retryLabel ?? l10n.actionRetry,
                icon: 'clock-counter-clockwise',
                onPressed: onRetry,
              ),
          ],
        ),
      ),
    );
  }
}
