// @summary Message rules screen SCR-040 at /chats/{chatId}/rules: chat rules, mutual agreement, default rule template (STE-03), editable rule templates (RSL-04), share/import and the honesty sheet (SCR-041).
// SG:SCR-040 — message rules screen at /chats/{chatId}/rules.
// SG:RSL-02 — chat rules toggles for export, auto-download, AI and forwarding with a pinned count and mutual agreement.
// SG:RSL-03 — honesty sheet button.
// SG:RSL-04 — template edit, name, share as a theme-style file, import and per-Space assignment.
// SG:STE-02 — chat rule toggles match the four chat rule options.
// SG:STE-03 — default rule template selector for new chats.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_rules_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_rules_controller.dart';
import 'chat_list_widgets.dart';
import 'rules_widgets.dart';

/// Spaces a template can be assigned to. SG:RSL-04
const List<String> sgRuleTemplateSpaces = <String>['personal', 'work', 'family'];

class SgMessageRulesScreen extends ConsumerStatefulWidget {
  const SgMessageRulesScreen({
    super.key,
    required this.chatId,
    this.messageId,
    this.controller,
  });

  final String chatId;
  final String? messageId;
  final SgRulesController? controller;

  @override
  ConsumerState<SgMessageRulesScreen> createState() =>
      _SgMessageRulesScreenState();
}

class _SgMessageRulesScreenState extends ConsumerState<SgMessageRulesScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicit = widget.controller;
    if (explicit != null) {
      return _RulesBody(
        chatId: widget.chatId,
        controller: explicit,
        onRetry: () => unawaited(explicit.load()),
      );
    }
    final tag = 'rules:${widget.chatId}';
    final async = ref.watch(sgRulesControllerProvider(tag));
    return async.when(
      loading: () => _RulesScaffold(
        screenKey: const ValueKey('sg-rules-screen'),
        title: l10n.rulesTitle,
        child: const _RulesLoading(),
      ),
      error: (error, stack) => _RulesScaffold(
        screenKey: const ValueKey('sg-rules-screen'),
        title: l10n.rulesTitle,
        child: SgChatStatePanel(
          title: l10n.rulesError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgRulesControllerProvider(tag)),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _RulesScaffold(
            screenKey: const ValueKey('sg-rules-screen'),
            title: l10n.rulesTitle,
            child: SgChatStatePanel(
              title: l10n.rulesPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _RulesBody(
          chatId: widget.chatId,
          controller: controller,
          onRetry: () => ref.invalidate(sgRulesControllerProvider(tag)),
        );
      },
    );
  }
}

class _RulesBody extends StatelessWidget {
  const _RulesBody({
    required this.chatId,
    required this.controller,
    required this.onRetry,
  });

  final String chatId;
  final SgRulesController controller;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        return _RulesScaffold(
          screenKey: const ValueKey('sg-rules-screen'),
          title: l10n.rulesTitle,
          actions: [
            SgPressable(
              key: const ValueKey('sg-rules-honesty'),
              onTap: () => unawaited(showSgRuleHonestySheet(context)),
              semanticLabel: l10n.rulesHonestyButton,
              minWidth: SgTokens.target.min,
              minHeight: SgTokens.target.min,
              builder: (context, state) => Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: SgIcon(
                  'shield-check',
                  size: SgTokens.space[5],
                  color: theme.text,
                ),
              ),
            ),
          ],
          child: switch (status) {
            SgRulesStatus.loading => const _RulesLoading(),
            SgRulesStatus.error => SgChatStatePanel(
              title: l10n.rulesError,
              actionLabel: l10n.chatsRetry,
              onAction: onRetry,
            ),
            SgRulesStatus.offline => SgChatStatePanel(
              title: l10n.rulesOffline,
              actionLabel: l10n.chatsRetry,
              onAction: onRetry,
              icon: 'cloud-slash',
            ),
            SgRulesStatus.permissionDenied => SgChatStatePanel(
              title: l10n.rulesPermissionDenied,
              icon: 'lock-key',
            ),
            SgRulesStatus.ready => _ready(context, l10n, theme),
          },
        );
      },
    );
  }

  Widget _ready(BuildContext context, SgLocalizations l10n, SgTokenTheme theme) {
    final chatRule =
        controller.chatRule ?? SgChatRule(chatId: chatId, updatedAtMs: 0);
    final templates = controller.templates;
    return SingleChildScrollView(
      key: const ValueKey('sg-rules-list'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        if (chatRule.activeCount == 0)
          _RulesInlineEmpty(
            key: const ValueKey('sg-rules-empty'),
            title: l10n.rulesEmptyTitle,
            message: l10n.rulesEmptyBody,
            icon: 'shield-check',
          ),
        SgBidiText(
          l10n.rulesChatSection,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgRuleToggleRow(
          toggleKey: 'sg-rule-export',
          label: l10n.rulesBlockExport,
          stopLine: l10n.ruleStopExport,
          value: chatRule.blockExport,
          onChanged: (value) =>
              unawaited(controller.toggleChatRule('export', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-rule-auto-download',
          label: l10n.rulesBlockAutoDownload,
          stopLine: l10n.ruleStopAutoDownload,
          value: chatRule.blockAutoDownload,
          onChanged: (value) =>
              unawaited(controller.toggleChatRule('auto_download', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-rule-ai',
          label: l10n.rulesBlockAi,
          stopLine: l10n.ruleStopAiChat,
          value: chatRule.blockAi,
          onChanged: (value) =>
              unawaited(controller.toggleChatRule('ai', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-rule-forwarding',
          label: l10n.rulesBlockForwarding,
          stopLine: l10n.ruleStopForwardChat,
          value: chatRule.blockForwarding,
          onChanged: (value) =>
              unawaited(controller.toggleChatRule('forwarding', value)),
        ),
        SgToggle(
          key: const ValueKey('sg-rule-mutual'),
          value: chatRule.mutualAgreement,
          explanation: l10n.rulesMutualAgreementHint,
          semanticLabel: l10n.rulesMutualAgreement,
          onChanged: (value) =>
              unawaited(controller.setMutualAgreement(value)),
        ),
        if (chatRule.mutualAgreement)
          SgToggle(
            key: const ValueKey('sg-rule-agreed'),
            value: chatRule.agreedByOther,
            explanation: l10n.rulesAgreedByOther,
            semanticLabel: l10n.rulesAgreedByOther,
            onChanged: (value) =>
                unawaited(controller.setAgreedByOther(value)),
          ),
        if (controller.mutualAgreementErrorCode != null)
          Padding(
            padding: EdgeInsets.only(bottom: SgTokens.space[1]),
            child: SgBanner(
              key: const ValueKey('sg-rules-mutual-error'),
              variant: SgBannerVariant.warning,
              message: l10n.rulesMutualAgreementNeeded,
            ),
          ),
        Divider(color: theme.line),
        SgBidiText(
          l10n.rulesTemplatesSection,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        for (final template in templates)
          Container(
            key: ValueKey('sg-template-row-${template.id}'),
            margin: EdgeInsets.only(bottom: SgTokens.space[1]),
            padding: EdgeInsets.all(SgTokens.space[2]),
            decoration: BoxDecoration(
              color: chatRule.templateId == template.id ? theme.s2 : theme.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(
                color: chatRule.templateId == template.id
                    ? theme.accentFill
                    : theme.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SgBidiText(
                        sgRuleTemplateLabel(l10n, template),
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: theme.text),
                      ),
                    ),
                    SgPressable(
                      key: ValueKey('sg-template-apply-${template.id}'),
                      onTap: () => unawaited(
                        controller.applyTemplateToChat(template),
                      ),
                      semanticLabel: l10n.rulesTemplatesApply,
                      minWidth: SgTokens.target.min,
                      minHeight: SgTokens.target.min,
                      builder: (context, state) => Padding(
                        padding: EdgeInsets.all(SgTokens.space[1]),
                        child: SgIcon(
                          'seal-check',
                          size: SgTokens.space[5],
                          color: chatRule.templateId == template.id
                              ? theme.accentFill
                              : theme.text2,
                        ),
                      ),
                    ),
                    SgPressable(
                      key: ValueKey('sg-template-edit-${template.id}'),
                      onTap: () => unawaited(_editTemplate(context, template)),
                      semanticLabel: l10n.rulesTemplatesEdit,
                      minWidth: SgTokens.target.min,
                      minHeight: SgTokens.target.min,
                      builder: (context, state) => Padding(
                        padding: EdgeInsets.all(SgTokens.space[1]),
                        child: SgIcon(
                          'pencil-simple',
                          size: SgTokens.space[5],
                          color: theme.text,
                        ),
                      ),
                    ),
                  ],
                ),
                if (template.spaceId != null)
                  SgBidiText(
                    '${l10n.rulesTemplatesAssignSpace}: ${template.spaceId}',
                    key: ValueKey('sg-template-space-${template.id}'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: theme.text2,
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(height: SgTokens.space[1]),
        SgTonalButton(
          key: const ValueKey('sg-rules-share-import'),
          icon: 'share-network',
          label: l10n.rulesTemplatesShare,
          onPressed: () => unawaited(_shareImport(context)),
        ),
        Divider(color: theme.line),
        SgBidiText(
          l10n.rulesDefaultTemplate,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            SgChip(
              key: const ValueKey('sg-default-template-none'),
              label: l10n.rulesDefaultTemplateNone,
              variant: SgChipVariant.filter,
              selected: controller.defaultTemplateId == null,
              onSelected: (_) => unawaited(controller.setDefaultTemplate(null)),
            ),
            for (final template in templates)
              SgChip(
                key: ValueKey('sg-default-template-${template.id}'),
                label: sgRuleTemplateLabel(l10n, template),
                variant: SgChipVariant.filter,
                selected: controller.defaultTemplateId == template.id,
                onSelected: (_) =>
                    unawaited(controller.setDefaultTemplate(template.id)),
              ),
          ],
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const ValueKey('sg-rules-honesty-button'),
          icon: 'shield-check',
          label: l10n.rulesHonestyButton,
          onPressed: () => unawaited(showSgRuleHonestySheet(context)),
        ),
        ],
      ),
    );
  }

  Future<void> _editTemplate(
    BuildContext context,
    SgRuleTemplate template,
  ) {
    final l10n = SgLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.85,
        child: SgBottomSheet(
          title: l10n.rulesTemplatesEdit,
          onClose: () => Navigator.of(sheetContext).pop(),
          closeLabel: l10n.chatMenuClose,
          child: _TemplateEditorSheet(
            controller: controller,
            template: template,
          ),
        ),
      ),
    );
  }

  Future<void> _shareImport(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.85,
        child: SgBottomSheet(
          title: l10n.rulesTemplatesShare,
          onClose: () => Navigator.of(sheetContext).pop(),
          closeLabel: l10n.chatMenuClose,
          child: _ShareImportSheet(controller: controller),
        ),
      ),
    );
  }
}

class _TemplateEditorSheet extends StatefulWidget {
  const _TemplateEditorSheet({
    required this.controller,
    required this.template,
  });

  final SgRulesController controller;
  final SgRuleTemplate template;

  @override
  State<_TemplateEditorSheet> createState() => _TemplateEditorSheetState();
}

class _TemplateEditorSheetState extends State<_TemplateEditorSheet> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.template.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final controller = widget.controller;
    final template = widget.template;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final current = controller.templateById(template.id) ?? template;
        return SingleChildScrollView(
          key: ValueKey('sg-template-editor-${template.id}'),
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgTextField(
                key: const ValueKey('sg-template-name'),
                controller: _name,
                hintText: l10n.rulesTemplatesName,
                semanticLabel: l10n.rulesTemplatesName,
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  SgChip(
                    key: const ValueKey('sg-template-space-none'),
                    label: l10n.rulesTemplatesSpaceNone,
                    variant: SgChipVariant.filter,
                    selected: current.spaceId == null,
                    onSelected: (_) => unawaited(
                      controller.assignTemplateToSpace(template.id, null),
                    ),
                  ),
                  for (final space in sgRuleTemplateSpaces)
                    SgChip(
                      key: ValueKey('sg-template-space-$space'),
                      label: space,
                      variant: SgChipVariant.filter,
                      selected: current.spaceId == space,
                      onSelected: (_) => unawaited(
                        controller.assignTemplateToSpace(template.id, space),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgTonalButton(
                key: const ValueKey('sg-template-save'),
                label: l10n.rulesTemplatesSave,
                onPressed: () => unawaited(
                  controller.saveTemplate(
                    current.copyWith(
                      name: _name.text.trim().isEmpty
                          ? current.name
                          : _name.text.trim(),
                      updatedAtMs: controller.clockMs(),
                    ),
                  ),
                ),
              ),
              if (!template.builtin) ...[
                SizedBox(height: SgTokens.space[1]),
                SgTonalButton(
                  key: const ValueKey('sg-template-delete'),
                  label: l10n.rulesTemplatesDelete,
                  onPressed: () {
                    unawaited(controller.deleteTemplate(template.id));
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ShareImportSheet extends StatefulWidget {
  const _ShareImportSheet({required this.controller});

  final SgRulesController controller;

  @override
  State<_ShareImportSheet> createState() => _ShareImportSheetState();
}

class _ShareImportSheetState extends State<_ShareImportSheet> {
  late final TextEditingController _share;
  late final TextEditingController _import;

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    final templates = controller.templates;
    final selected = controller.defaultTemplateId != null
        ? controller.templateById(controller.defaultTemplateId)
        : (templates.isNotEmpty ? templates.first : null);
    _share = TextEditingController(
      text: selected == null ? '' : controller.exportTemplate(selected.id),
    );
    _import = TextEditingController();
  }

  @override
  void dispose() {
    _share.dispose();
    _import.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => SingleChildScrollView(
        key: const ValueKey('sg-template-share-sheet'),
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgTextField(
              key: const ValueKey('sg-template-share-text'),
              controller: _share,
              hintText: l10n.rulesTemplatesShare,
              semanticLabel: l10n.rulesTemplatesShare,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.rulesTemplatesImport,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: SgTheme.of(context).text,
              ),
            ),
            SizedBox(height: SgTokens.space[1]),
            SgTextField(
              key: const ValueKey('sg-template-import-input'),
              controller: _import,
              hintText: l10n.rulesTemplatesImportHint,
              semanticLabel: l10n.rulesTemplatesImportHint,
            ),
            if (controller.errorCode == 'invalid_template')
              Padding(
                padding: EdgeInsets.only(top: SgTokens.space[1]),
                child: SgBanner(
                  key: const ValueKey('sg-template-import-error'),
                  variant: SgBannerVariant.warning,
                  message: l10n.rulesTemplatesInvalid,
                ),
              ),
            SizedBox(height: SgTokens.space[1]),
            SgTonalButton(
              key: const ValueKey('sg-template-import'),
              label: l10n.rulesTemplatesImport,
              onPressed: () => unawaited(
                controller.importTemplate(_import.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _RulesScaffold extends StatelessWidget {
  const _RulesScaffold({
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

class _RulesLoading extends StatelessWidget {
  const _RulesLoading();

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

class _RulesInlineEmpty extends StatelessWidget {
  const _RulesInlineEmpty({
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
