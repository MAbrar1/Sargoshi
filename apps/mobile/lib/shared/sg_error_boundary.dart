// @summary Error boundary and CMP-43 error boundary card: catches widget build errors and shows retry and report actions instead of a red screen.
// SG:CMP-43 — error boundary card: inline and full screen variants, radius 16, Retry and Report actions, never a red screen.
// SG:PRF-08 — every wrapped route catches failing widgets, logs a typed error and keeps the rest of the screen alive.
import 'package:material_ui/material_ui.dart';

import '../core/errors/sg_error.dart';
import '../core/logging/sg_log.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'sg_bidi_text.dart';
import 'sg_buttons.dart';
import 'sg_icon.dart';
import 'sg_identity.dart';

enum SgErrorCardVariant { inline, fullScreen }

class SgErrorBoundaryCard extends StatelessWidget {
  const SgErrorBoundaryCard({
    super.key,
    this.variant = SgErrorCardVariant.inline,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.reportLabel,
    required this.onRetry,
    required this.onReport,
    this.icon = 'shield-warning',
    this.semanticLabel,
  });

  final SgErrorCardVariant variant;
  final String title;
  final String message;
  final String retryLabel;
  final String reportLabel;
  final VoidCallback onRetry;
  final VoidCallback onReport;
  final String icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final iconSize = SgTokens.component.alertIcon;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.danger.withValues(alpha: SgTokens.opacity.tint),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: SgIcon(icon, size: iconSize, color: theme.danger),
              ),
            ),
            SizedBox(width: SgTokens.space[3]),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: theme.text,
                      fontWeight: FontWeight.w600,
                    ),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[0]),
                  SgBidiText(
                    message,
                    style: textTheme.bodySmall?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: SgTokens.space[4]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: [
            SgPrimaryButton(
              key: const ValueKey('sg-error-retry'),
              label: retryLabel,
              icon: 'arrow-bend-up-left',
              onPressed: onRetry,
            ),
            SgGhostButton(
              key: const ValueKey('sg-error-report'),
              label: reportLabel,
              onPressed: onReport,
            ),
          ],
        ),
      ],
    );
    final card = SgCard(
      key: const ValueKey('sg-error-card'),
      variant: SgCardVariant.outlined,
      padding: EdgeInsets.all(SgTokens.space[4]),
      semanticLabel: semanticLabel,
      child: content,
    );
    final body = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: SgTokens.component.errorCardMaxWidth,
      ),
      child: card,
    );
    if (variant == SgErrorCardVariant.inline) return body;
    return ColoredBox(
      key: const ValueKey('sg-error-full-screen'),
      color: theme.bg,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(SgTokens.space[5]),
            child: body,
          ),
        ),
      ),
    );
  }
}

class SgErrorBoundary extends StatefulWidget {
  const SgErrorBoundary({
    super.key,
    required this.child,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.reportLabel,
    this.variant = SgErrorCardVariant.inline,
    this.logEvent = 'route',
    this.onError,
    this.onReport,
    this.onRetry,
  });

  final Widget child;
  final String title;
  final String message;
  final String retryLabel;
  final String reportLabel;
  final SgErrorCardVariant variant;
  final String logEvent;
  final ValueChanged<SgAppError>? onError;
  final ValueChanged<SgAppError>? onReport;
  final VoidCallback? onRetry;

  @override
  State<SgErrorBoundary> createState() => _SgErrorBoundaryState();
}

/// Shared registry for ErrorWidget.builder so nested route boundaries restore the previous builder cleanly.
abstract final class _SgErrorBoundaryRegistry {
  static final List<_SgErrorBoundaryState> _states = [];
  static ErrorWidgetBuilder? _original;

  static void register(_SgErrorBoundaryState state) {
    if (_states.isEmpty) _original = ErrorWidget.builder;
    _states.add(state);
    ErrorWidget.builder = _dispatch;
  }

  static void unregister(_SgErrorBoundaryState state) {
    _states.remove(state);
    if (_states.isEmpty) {
      ErrorWidget.builder = _original ?? ErrorWidget.builder;
      _original = null;
    }
  }

  static Widget _dispatch(FlutterErrorDetails details) {
    if (_states.isEmpty) return ErrorWidget(details.exception);
    return _states.last._errorWidget(details);
  }
}

class _SgErrorBoundaryState extends State<SgErrorBoundary> {
  int _generation = 0;
  FlutterErrorDetails? _lastDetails;
  SgAppError? _lastError;

  @override
  void initState() {
    super.initState();
    _SgErrorBoundaryRegistry.register(this);
  }

  @override
  void dispose() {
    _SgErrorBoundaryRegistry.unregister(this);
    super.dispose();
  }

  void _record(SgAppError error) {
    _lastError = error;
    if (widget.onError != null) {
      widget.onError!(error);
    } else {
      SgLog.error(widget.logEvent, error);
    }
  }

  Widget _errorWidget(FlutterErrorDetails details) {
    final error = SgAppError.fromUi(details);
    if (!identical(details, _lastDetails)) {
      _lastDetails = details;
      _record(error);
    }
    return SgErrorBoundaryCard(
      variant: widget.variant,
      title: widget.title,
      message: widget.message,
      retryLabel: widget.retryLabel,
      reportLabel: widget.reportLabel,
      onRetry: _retry,
      onReport: _report,
    );
  }

  void _retry() {
    widget.onRetry?.call();
    if (!mounted) return;
    setState(() => _generation++);
  }

  void _report() {
    final error =
        _lastError ??
        const SgAppError(
          kind: SgErrorKind.ui,
          code: 'ui.build',
          summary: 'Widget build failed',
        );
    if (widget.onReport != null) {
      widget.onReport!(error);
    } else {
      SgLog.report(widget.logEvent, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey('sg-error-boundary-$_generation'),
      child: widget.child,
    );
  }
}

/// Wraps a routed screen in [SgErrorBoundary] with localised title, message, Retry and Report labels.
// SG:PRF-08 — every route page sits in an error boundary, so a failing screen shows a retry card.
class SgRouteErrorBoundary extends StatelessWidget {
  const SgRouteErrorBoundary({
    super.key,
    required this.child,
    this.logEvent = 'route',
    this.variant = SgErrorCardVariant.inline,
    this.onError,
    this.onReport,
    this.onRetry,
  });

  final Widget child;
  final String logEvent;
  final SgErrorCardVariant variant;
  final ValueChanged<SgAppError>? onError;
  final ValueChanged<SgAppError>? onReport;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgErrorBoundary(
      logEvent: logEvent,
      variant: variant,
      title: l10n.errorBoundaryTitle,
      message: l10n.errorBoundaryMessage,
      retryLabel: l10n.actionRetry,
      reportLabel: l10n.actionReport,
      onError: onError,
      onReport: onReport,
      onRetry: onRetry,
      child: child,
    );
  }
}

/// Route type for every pushed Sargoshi screen. Its page builder is always wrapped in [SgRouteErrorBoundary].
// SG:PRF-08 — use this route for every screen so error containment holds beyond the home route.
class SgErrorRoute<T> extends MaterialPageRoute<T> {
  SgErrorRoute({
    required WidgetBuilder builder,
    super.settings,
    super.fullscreenDialog,
    super.maintainState,
    this.logEvent = 'route',
    this.variant = SgErrorCardVariant.inline,
    this.onError,
    this.onReport,
    this.onRetry,
  }) : super(
         builder: (context) => SgRouteErrorBoundary(
           logEvent: logEvent,
           variant: variant,
           onError: onError,
           onReport: onReport,
           onRetry: onRetry,
           child: Builder(builder: builder),
         ),
       );

  final String logEvent;
  final SgErrorCardVariant variant;
  final ValueChanged<SgAppError>? onError;
  final ValueChanged<SgAppError>? onReport;
  final VoidCallback? onRetry;
}
