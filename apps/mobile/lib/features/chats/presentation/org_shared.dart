// @summary Shared scaffold and loading, empty, error, offline and permission states for the P07A-S06 organisation and identity screens.
// SG:SCR-037 SG:SCR-038 SG:SCR-039 SG:SCR-031 SG:SCR-032
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';

/// Shared app bar scaffold for every S06 screen. SG:SCR-037 SG:SCR-039
class SgOrgScaffold extends StatelessWidget {
  const SgOrgScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.screenKey,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Key? screenKey;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: screenKey,
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: actions,
      ),
      body: SafeArea(child: child),
    );
  }
}

/// Loading skeleton for S06 screens.
class SgOrgLoading extends StatelessWidget {
  const SgOrgLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SizedBox(height: 8),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SizedBox(height: 8),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

/// Maps organisation status to the shared state panels. SG:SCR-037 SG:SCR-039
class SgOrgStateContent extends StatelessWidget {
  const SgOrgStateContent({
    super.key,
    required this.status,
    required this.onRetry,
    required this.emptyTitle,
    required this.emptyBody,
    this.emptyIcon,
    required this.readyBuilder,
  });

  final SgOrganisationStatus status;
  final VoidCallback onRetry;
  final String emptyTitle;
  final String emptyBody;
  final String? emptyIcon;
  final WidgetBuilder readyBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return switch (status) {
      SgOrganisationStatus.loading => const SgOrgLoading(),
      SgOrganisationStatus.error => SgChatStatePanel(
        title: l10n.orgError,
        actionLabel: l10n.chatsRetry,
        onAction: onRetry,
      ),
      SgOrganisationStatus.offline => SgChatStatePanel(
        title: l10n.orgOffline,
        actionLabel: l10n.chatsRetry,
        onAction: onRetry,
        icon: 'cloud-slash',
      ),
      SgOrganisationStatus.permissionDenied => SgChatStatePanel(
        title: l10n.chatsPermissionDenied,
        icon: 'lock-key',
      ),
      SgOrganisationStatus.empty => SgChatStatePanel(
        title: emptyTitle,
        body: emptyBody,
        icon: emptyIcon ?? 'star',
      ),
      SgOrganisationStatus.ready => readyBuilder(context),
    };
  }
}

/// Empty visual with icon and message used when the list section is empty but
/// the screen still shows its form. SG:SCR-038
class SgOrgInlineEmpty extends StatelessWidget {
  const SgOrgInlineEmpty({
    super.key,
    required this.title,
    required this.message,
    this.icon = 'note-pencil',
  });

  final String title;
  final String message;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Padding(
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon(icon, size: SgTokens.space[6], color: theme.text2),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: theme.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: SgTokens.space[0]),
          SgBidiText(
            message,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: theme.text2),
          ),
        ],
      ),
    );
  }
}
