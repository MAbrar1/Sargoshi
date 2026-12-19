// @summary Error boundary and CMP-43 error boundary card: catches widget build errors and shows retry and report actions instead of a red screen.
// SG:CMP-43 — error boundary card: inline and full screen variants, radius 16, Retry and Report actions, never a red screen.
// SG:PRF-08 — every wrapped route catches failing widgets, logs a typed error and keeps the rest of the screen alive.
import 'package:material_ui/material_ui.dart';

import '../core/errors/sg_error.dart';
import '../core/logging/sg_log.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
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
                color: theme.danger.withValues(alpha: 0.14),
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

class _SgErrorBoundaryState extends State<SgErrorBoundary> {
  int _generation = 0;
  ErrorWidgetBuilder? _previousBuilder;
  late final ErrorWidgetBuilder _builder = _handleErrorWidget;
  FlutterErrorDetails? _lastDetails;
  SgAppError? _lastError;

  @override
  void initState() {
    super.initState();
    _previousBuilder = ErrorWidget.builder;
    ErrorWidget.builder = _builder;
  }

  @override
  void dispose() {
    if (ErrorWidget.builder == _builder) {
      ErrorWidget.builder = _previousBuilder ?? ErrorWidget.builder;
    }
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

  Widget _handleErrorWidget(FlutterErrorDetails details) {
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
