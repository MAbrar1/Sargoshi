// @summary Feedback components CMP-23 to CMP-27: bottom sheet, destructive dialog, snackbar, banner and alert card.
// SG:CMP-23 — bottom sheet: modal and standard variants, radius 28, lifts above the keyboard.
// SG:CMP-24 — dialog: confirm destructive actions only, radius 28, maximum width 360.
// SG:CMP-25 — snackbar: one Undo action, five second duration, Undo wins over confirm.
// SG:CMP-26 — banner: info and warning, full width, persistent until acted on.
// SG:CMP-27 — alert card: info, notice, warning and critical levels, 84 or 118 high.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_buttons.dart';
import 'sg_icon.dart';
import 'sg_identity.dart';
import 'sg_pressable.dart';

enum SgBottomSheetVariant { modal, standard }

class SgBottomSheet extends StatelessWidget {
  const SgBottomSheet({
    super.key,
    this.variant = SgBottomSheetVariant.modal,
    required this.child,
    this.title,
    this.onClose,
    this.closeLabel,
    this.semanticLabel,
    this.showHandle = true,
  });

  final SgBottomSheetVariant variant;
  final Widget child;
  final String? title;
  final VoidCallback? onClose;
  final String? closeLabel;
  final String? semanticLabel;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.vertical(
      top: Radius.circular(SgTokens.radius['sheet']!),
    );
    final maxHeight =
        MediaQuery.sizeOf(context).height *
        SgTokens.component.sheetMaxHeightFraction;
    final surface = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          key: const ValueKey('sg-bottom-sheet'),
          decoration: BoxDecoration(
            color: theme.s1,
            border: Border(
              top: BorderSide(
                color: theme.line,
                width: SgTokens.component.controlBorderWidth,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHandle)
                  Padding(
                    padding: EdgeInsets.only(top: SgTokens.space[2]),
                    child: Center(
                      child: SizedBox(
                        key: const ValueKey('sg-bottom-sheet-handle'),
                        width: SgTokens.component.sheetHandleWidth,
                        height: SgTokens.component.sheetHandleHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.s3,
                            borderRadius: BorderRadius.circular(
                              SgTokens.radius['chip']!,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (title != null || onClose != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      SgTokens.space[4],
                      SgTokens.space[2],
                      SgTokens.space[2],
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: title == null
                              ? const SizedBox.shrink()
                              : SgBidiText(
                                  title!,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: theme.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  direction: Directionality.of(context),
                                ),
                        ),
                        if (onClose != null)
                          SgPressable(
                            key: const ValueKey('sg-bottom-sheet-close'),
                            onTap: onClose,
                            semanticLabel: closeLabel,
                            borderRadius: BorderRadius.circular(
                              SgTokens.target.min,
                            ),
                            builder: (context, state) {
                              final focused = state == SgPressableState.focused;
                              return SizedBox.square(
                                dimension: SgTokens.target.min,
                                child: Center(
                                  child: DecoratedBox(
                                    key: focused
                                        ? const ValueKey('sg-focus-ring')
                                        : null,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: focused
                                          ? Border.all(
                                              color: theme.accentFill,
                                              width: SgTokens
                                                  .component
                                                  .focusRingWidth,
                                            )
                                          : null,
                                    ),
                                    child: SizedBox.square(
                                      dimension: SgTokens.space[6],
                                      child: Center(
                                        child: Text(
                                          '×',
                                          style: textTheme.titleLarge?.copyWith(
                                            color: theme.text2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      SgTokens.space[4],
                      SgTokens.space[2],
                      SgTokens.space[4],
                      SgTokens.space[4],
                    ),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return surface;
    return Semantics(label: semantics, container: true, child: surface);
  }
}

Future<T?> showSgBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: builder(sheetContext),
    ),
  );
}

class SgDialog extends StatelessWidget {
  const SgDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    this.onConfirm,
    this.onCancel,
    this.semanticLabel,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final surface = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: SgTokens.component.dialogMaxWidth),
      child: DecoratedBox(
        key: const ValueKey('sg-dialog'),
        decoration: BoxDecoration(
          color: theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['sheet']!),
          border: Border.all(
            color: theme.line,
            width: SgTokens.component.controlBorderWidth,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(SgTokens.space[5]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SgBidiText(
                title,
                style: textTheme.titleMedium?.copyWith(
                  color: theme.text,
                  fontWeight: FontWeight.w600,
                ),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                message,
                style: textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[4]),
              Wrap(
                spacing: SgTokens.space[2],
                runSpacing: SgTokens.space[2],
                children: [
                  SgGhostButton(
                    key: const ValueKey('sg-dialog-cancel'),
                    label: cancelLabel,
                    onPressed: onCancel,
                  ),
                  SgTonalButton(
                    key: const ValueKey('sg-dialog-confirm'),
                    label: confirmLabel,
                    variant: SgTonalButtonVariant.danger,
                    onPressed: onConfirm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final content = Semantics(
      label: semanticLabel,
      container: true,
      child: surface,
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: SgTokens.space[4]),
      child: content,
    );
  }
}

Future<bool> showSgDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => SgDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return result ?? false;
}

class SgSnackbar extends StatelessWidget {
  const SgSnackbar({
    super.key,
    required this.message,
    required this.undoLabel,
    required this.onUndo,
    this.semanticLabel,
  });

  final String message;
  final String undoLabel;
  final VoidCallback onUndo;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bar = DecoratedBox(
      key: const ValueKey('sg-snackbar'),
      decoration: BoxDecoration(
        color: theme.s2,
        borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
        border: Border.all(
          color: theme.line,
          width: SgTokens.component.controlBorderWidth,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[3],
          vertical: SgTokens.space[1],
        ),
        child: Row(
          children: [
            Expanded(
              child: SgBidiText(
                message,
                style: textTheme.bodySmall?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
            ),
            SizedBox(width: SgTokens.space[2]),
            SgPressable(
              key: const ValueKey('sg-snackbar-undo'),
              onTap: onUndo,
              semanticLabel: undoLabel,
              borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
              builder: (context, state) {
                final focused = state == SgPressableState.focused;
                return ConstrainedBox(
                  constraints: BoxConstraints(minHeight: SgTokens.target.min),
                  child: Center(
                    child: DecoratedBox(
                      key: focused ? const ValueKey('sg-focus-ring') : null,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['button']!,
                        ),
                        border: focused
                            ? Border.all(
                                color: theme.accentFill,
                                width: SgTokens.component.focusRingWidth,
                              )
                            : null,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: SgTokens.space[2],
                        ),
                        child: Text(
                          undoLabel,
                          style: textTheme.labelLarge?.copyWith(
                            color: theme.accentInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return bar;
    return Semantics(label: semantics, container: true, child: bar);
  }
}

void showSgSnackbar(
  BuildContext context, {
  required String message,
  required String undoLabel,
  required VoidCallback onUndo,
  String? semanticLabel,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: Duration(
        milliseconds: SgTokens.component.snackbarDurationMs.round(),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      behavior: SnackBarBehavior.floating,
      content: SgSnackbar(
        message: message,
        undoLabel: undoLabel,
        onUndo: () {
          onUndo();
          messenger.hideCurrentSnackBar();
        },
        semanticLabel: semanticLabel,
      ),
    ),
  );
}

enum SgBannerVariant { info, warning }

class SgBanner extends StatelessWidget {
  const SgBanner({
    super.key,
    this.variant = SgBannerVariant.info,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.dismissLabel,
    this.onDismiss,
    this.icon,
    this.semanticLabel,
  }) : assert(
         actionLabel == null || onAction != null,
         'A banner action needs a callback',
       ),
       assert(
         onDismiss == null || dismissLabel != null,
         'A banner dismiss button needs a label',
       );

  final SgBannerVariant variant;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? dismissLabel;
  final VoidCallback? onDismiss;
  final String? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = variant == SgBannerVariant.info ? theme.info : theme.warning;
    final iconName =
        icon ??
        (variant == SgBannerVariant.info ? 'seal-check' : 'shield-warning');
    final banner = SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        key: const ValueKey('sg-banner'),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: SgTokens.opacity.tint),
          border: Border(
            bottom: BorderSide(
              color: theme.line,
              width: SgTokens.component.controlBorderWidth,
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SgIcon(
                iconName,
                size: SgTokens.component.alertIcon,
                color: accent,
              ),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SgBidiText(
                      message,
                      style: textTheme.bodySmall?.copyWith(color: theme.text),
                      direction: Directionality.of(context),
                    ),
                    if (actionLabel != null || onDismiss != null)
                      Wrap(
                        spacing: SgTokens.space[3],
                        children: [
                          if (actionLabel != null)
                            SgPressable(
                              key: const ValueKey('sg-banner-action'),
                              onTap: onAction,
                              semanticLabel: actionLabel,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['button']!,
                              ),
                              builder: (context, state) {
                                return SizedBox(
                                  height: SgTokens.target.min,
                                  child: Center(
                                    child: Text(
                                      actionLabel!,
                                      style: textTheme.labelLarge?.copyWith(
                                        color: theme.accentInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (onDismiss != null)
                            SgPressable(
                              key: const ValueKey('sg-banner-dismiss'),
                              onTap: onDismiss,
                              semanticLabel: dismissLabel,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['button']!,
                              ),
                              builder: (context, state) => SizedBox(
                                height: SgTokens.target.min,
                                child: Center(
                                  child: Text(
                                    dismissLabel!,
                                    style: textTheme.labelLarge?.copyWith(
                                      color: theme.text2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return banner;
    return Semantics(
      label: semantics,
      container: true,
      liveRegion: true,
      child: banner,
    );
  }
}

enum SgAlertLevel { info, notice, warning, critical }

class SgAlertCard extends StatelessWidget {
  const SgAlertCard({
    super.key,
    required this.level,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.tall = false,
    this.semanticLabel,
  }) : assert(
         actionLabel == null || onAction != null,
         'An alert action needs a callback',
       );

  final SgAlertLevel level;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool tall;
  final String? semanticLabel;

  Color _accent(SgTokenTheme theme) => switch (level) {
    SgAlertLevel.info => theme.info,
    SgAlertLevel.notice => theme.text2,
    SgAlertLevel.warning => theme.warning,
    SgAlertLevel.critical => theme.danger,
  };

  SgCardSeverity get _severity => switch (level) {
    SgAlertLevel.info => SgCardSeverity.info,
    SgAlertLevel.notice => SgCardSeverity.notice,
    SgAlertLevel.warning => SgCardSeverity.warning,
    SgAlertLevel.critical => SgCardSeverity.critical,
  };

  String get _icon => switch (level) {
    SgAlertLevel.info => 'seal-check',
    SgAlertLevel.notice => 'bell',
    SgAlertLevel.warning => 'shield-warning',
    SgAlertLevel.critical => 'siren',
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = _accent(theme);
    final minHeight = tall
        ? SgTokens.component.alertCardTallHeight
        : SgTokens.component.alertCardCompactHeight;
    final innerMinHeight = minHeight - SgTokens.space[3] * 2;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SgBidiText(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          direction: Directionality.of(context),
        ),
        if (message != null && message!.isNotEmpty) ...[
          SizedBox(height: SgTokens.space[0]),
          SgBidiText(
            message!,
            style: textTheme.bodySmall?.copyWith(color: theme.text2),
            maxLines: tall ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            direction: Directionality.of(context),
          ),
        ],
        if (actionLabel != null) ...[
          SizedBox(height: SgTokens.space[1]),
          SgPressable(
            key: const ValueKey('sg-alert-action'),
            onTap: onAction,
            semanticLabel: actionLabel,
            borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
            builder: (context, state) => ConstrainedBox(
              constraints: BoxConstraints(minHeight: SgTokens.target.min),
              child: Center(
                child: Text(
                  actionLabel!,
                  style: textTheme.labelLarge?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: innerMinHeight),
      child: body,
    );
    return Semantics(
      label: semanticLabel,
      container: true,
      child: ConstrainedBox(
        key: const ValueKey('sg-alert-card'),
        constraints: BoxConstraints(minHeight: minHeight),
        child: SgCard(
          variant: SgCardVariant.alert,
          severity: _severity,
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SgIcon(_icon, size: SgTokens.component.alertIcon, color: accent),
              SizedBox(width: SgTokens.space[2]),
              Expanded(child: content),
            ],
          ),
        ),
      ),
    );
  }
}
