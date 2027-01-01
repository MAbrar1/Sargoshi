// @summary Shared rule widgets for P07B-S01: rule badges with first-sight animation, the message rules sheet with preset chips and honest stop lines, and the "what this does and does not stop" honesty sheet (SCR-041).
// SG:RSL-01 — message rules sheet with compact chip row, presets, expiry chips and honest stop lines under each rule.
// SG:RSL-02 — chat rule stop lines.
// SG:RSL-03 — rule badges animate once on first sight; honesty sheet uses plain English and Urdu with examples.
// SG:RSL-04 — preset template chips apply to a message.
// SG:SCR-041 — what this does and does not stop sheet.
import 'dart:async';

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
import '../../../shared/sg_pressable.dart';
import '../application/sg_rules_controller.dart';
import 'chat_list_widgets.dart';

/// Localized name for a template. Built-ins map to ARB strings; custom names
/// stay as typed by the person. SG:RSL-04
String sgRuleTemplateLabel(SgLocalizations l10n, SgRuleTemplate template) {
  return switch (template.id) {
    sgRuleTemplateWhisper => l10n.ruleTemplateWhisper,
    sgRuleTemplateConfidential => l10n.ruleTemplateConfidential,
    sgRuleTemplateEphemeral => l10n.ruleTemplateEphemeral,
    sgRuleTemplateCustom => l10n.ruleTemplateCustom,
    _ => template.name,
  };
}

/// Small rule badge shown on a message or chat header. Animates once on first
/// sight, then stays still. SG:RSL-03
class SgRuleBadge extends StatefulWidget {
  const SgRuleBadge({
    super.key,
    required this.label,
    this.icon = 'shield-check',
    this.seen = true,
    this.onSeen,
    this.animate = true,
  });

  final String label;
  final String icon;
  final bool seen;
  final VoidCallback? onSeen;
  final bool animate;

  @override
  State<SgRuleBadge> createState() => _SgRuleBadgeState();
}

class _SgRuleBadgeState extends State<SgRuleBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SgTokens.motion.standard,
      value: widget.seen ? 1 : 0,
    );
    if (!widget.seen && widget.animate) {
      _controller.forward().whenComplete(() {
        if (!_reported) {
          _reported = true;
          widget.onSeen?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final scale = widget.animate
        ? Tween<double>(begin: 0.6, end: 1).animate(_controller)
        : const AlwaysStoppedAnimation<double>(1);
    return ScaleTransition(
      scale: scale,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[1],
          vertical: SgTokens.space[0],
        ),
        decoration: BoxDecoration(
          color: theme.s2,
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
          border: Border.all(color: theme.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgIcon(
              widget.icon,
              size: SgTokens.space[4],
              color: theme.accentFill,
            ),
            SizedBox(width: SgTokens.space[0]),
            Flexible(
              child: SgBidiText(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: theme.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Honesty sheet SCR-041: each rule says what it stops, what it does not stop
/// and a plain example, including screenshots and cameras. SG:RSL-03
class SgRuleHonestySheet extends StatelessWidget {
  const SgRuleHonestySheet({super.key});

  String _text(SgLocalizations l10n, String key) => switch (key) {
    'ruleHonestyForwardStops' => l10n.ruleHonestyForwardStops,
    'ruleHonestyForwardDoesNotStop' => l10n.ruleHonestyForwardDoesNotStop,
    'ruleHonestyForwardExample' => l10n.ruleHonestyForwardExample,
    'ruleHonestyCopyStops' => l10n.ruleHonestyCopyStops,
    'ruleHonestyCopyDoesNotStop' => l10n.ruleHonestyCopyDoesNotStop,
    'ruleHonestyCopyExample' => l10n.ruleHonestyCopyExample,
    'ruleHonestySearchAiStops' => l10n.ruleHonestySearchAiStops,
    'ruleHonestySearchAiDoesNotStop' => l10n.ruleHonestySearchAiDoesNotStop,
    'ruleHonestySearchAiExample' => l10n.ruleHonestySearchAiExample,
    'ruleHonestyExportStops' => l10n.ruleHonestyExportStops,
    'ruleHonestyExportDoesNotStop' => l10n.ruleHonestyExportDoesNotStop,
    'ruleHonestyExportExample' => l10n.ruleHonestyExportExample,
    'ruleHonestyAutoDownloadStops' => l10n.ruleHonestyAutoDownloadStops,
    'ruleHonestyAutoDownloadDoesNotStop' =>
      l10n.ruleHonestyAutoDownloadDoesNotStop,
    'ruleHonestyAutoDownloadExample' => l10n.ruleHonestyAutoDownloadExample,
    'ruleHonestyExpiryStops' => l10n.ruleHonestyExpiryStops,
    'ruleHonestyExpiryDoesNotStop' => l10n.ruleHonestyExpiryDoesNotStop,
    'ruleHonestyExpiryExample' => l10n.ruleHonestyExpiryExample,
    'ruleHonestyUnlockStops' => l10n.ruleHonestyUnlockStops,
    'ruleHonestyUnlockDoesNotStop' => l10n.ruleHonestyUnlockDoesNotStop,
    'ruleHonestyUnlockExample' => l10n.ruleHonestyUnlockExample,
    'ruleHonestyScreenshotStops' => l10n.ruleHonestyScreenshotStops,
    'ruleHonestyScreenshotDoesNotStop' => l10n.ruleHonestyScreenshotDoesNotStop,
    'ruleHonestyScreenshotExample' => l10n.ruleHonestyScreenshotExample,
    'ruleHonestyCameraStops' => l10n.ruleHonestyCameraStops,
    'ruleHonestyCameraDoesNotStop' => l10n.ruleHonestyCameraDoesNotStop,
    'ruleHonestyCameraExample' => l10n.ruleHonestyCameraExample,
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Column(
      key: const ValueKey('sg-rule-honesty-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in sgRuleHonestyItems)
          Container(
            key: ValueKey('sg-rule-honesty-${item.id}'),
            margin: EdgeInsets.only(bottom: SgTokens.space[2]),
            padding: EdgeInsets.all(SgTokens.space[2]),
            decoration: BoxDecoration(
              color: theme.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: theme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SgBidiText(
                  l10n.rulesHonestyStops,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: theme.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SgBidiText(
                  _text(l10n, item.stopsKey),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: theme.text),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.rulesHonestyDoesNotStop,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: theme.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SgBidiText(
                  _text(l10n, item.doesNotStopKey),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: theme.text),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.rulesHonestyExample,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: theme.text2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SgBidiText(
                  _text(l10n, item.exampleKey),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: theme.text2),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Opens SCR-041 honesty sheet. SG:RSL-03 SCR-041
Future<void> showSgRuleHonestySheet(BuildContext context) {
  final l10n = SgLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      child: SgBottomSheet(
        title: l10n.rulesHonestyTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: const SgRuleHonestySheet(),
        ),
      ),
    ),
  );
}

/// One toggle row with an honest stop line under it. SG:RSL-01 SG:RSL-02
class SgRuleToggleRow extends StatelessWidget {
  const SgRuleToggleRow({
    super.key,
    required this.toggleKey,
    required this.label,
    required this.stopLine,
    required this.value,
    required this.onChanged,
  });

  final String toggleKey;
  final String label;
  final String stopLine;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SgToggle(
          key: ValueKey(toggleKey),
          value: value,
          explanation: stopLine,
          semanticLabel: label,
          onChanged: onChanged,
        ),
        Padding(
          padding: EdgeInsets.only(bottom: SgTokens.space[1]),
          child: SgBidiText(
            stopLine,
            key: ValueKey('$toggleKey-stop'),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: theme.text2),
          ),
        ),
      ],
    );
  }
}

/// Per-message rules sheet with a compact chip row, presets and honest lines.
/// SG:RSL-01 SG:RSL-04
Future<void> showSgMessageRulesSheet(
  BuildContext context, {
  required SgRulesController controller,
  required String chatId,
  required String messageId,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.load(chat: chatId, message: messageId);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.88,
      child: SgBottomSheet(
        title: l10n.rulesMessageSection,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SingleChildScrollView(
            key: const ValueKey('sg-message-rules-sheet'),
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: _MessageRulesBody(controller: controller),
          ),
        ),
      ),
    ),
  );
}

class _MessageRulesBody extends StatelessWidget {
  const _MessageRulesBody({required this.controller});

  final SgRulesController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    if (controller.status == SgRulesStatus.error) {
      return SgChatStatePanel(
        title: l10n.rulesError,
        actionLabel: l10n.chatsRetry,
        onAction: () => unawaited(controller.load()),
      );
    }
    if (controller.status == SgRulesStatus.offline) {
      return SgChatStatePanel(
        title: l10n.rulesOffline,
        actionLabel: l10n.chatsRetry,
        onAction: () => unawaited(controller.load()),
        icon: 'cloud-slash',
      );
    }
    if (controller.status == SgRulesStatus.permissionDenied) {
      return SgChatStatePanel(
        title: l10n.rulesPermissionDenied,
        icon: 'lock-key',
      );
    }
    final rule =
        controller.messageRule ??
        SgMessageRule(
          messageId: controller.messageId ?? '',
          chatId: controller.chatId ?? '',
          createdAtMs: 0,
          updatedAtMs: 0,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SgBidiText(
          l10n.rulesPresets,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: SgTheme.of(context).text2),
        ),
        SizedBox(height: SgTokens.space[1]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final template in controller.templates) ...[
                SgChip(
                  key: ValueKey('sg-message-preset-${template.id}'),
                  label: sgRuleTemplateLabel(l10n, template),
                  variant: SgChipVariant.filter,
                  selected: rule.templateId == template.id,
                  onSelected: (_) =>
                      unawaited(controller.applyTemplateToMessage(template)),
                ),
                SizedBox(width: SgTokens.space[1]),
              ],
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgRuleToggleRow(
          toggleKey: 'sg-message-allow-forward',
          label: l10n.rulesAllowForward,
          stopLine: l10n.ruleStopForward,
          value: rule.allowForward,
          onChanged: (value) =>
              unawaited(controller.toggleMessageRule('forward', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-message-allow-copy',
          label: l10n.rulesAllowCopy,
          stopLine: l10n.ruleStopCopy,
          value: rule.allowCopy,
          onChanged: (value) =>
              unawaited(controller.toggleMessageRule('copy', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-message-hide-search',
          label: l10n.rulesHideFromSearch,
          stopLine: l10n.ruleStopSearch,
          value: rule.hideFromSearch,
          onChanged: (value) =>
              unawaited(controller.toggleMessageRule('search', value)),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-message-hide-ai',
          label: l10n.rulesHideFromAi,
          stopLine: l10n.ruleStopAi,
          value: rule.hideFromAi,
          onChanged: (value) =>
              unawaited(controller.toggleMessageRule('ai', value)),
        ),
        SgBidiText(
          l10n.rulesExpireAfter,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: SgTheme.of(context).text,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SgChip(
                key: const ValueKey('sg-message-expiry-off'),
                label: l10n.rulesExpireOff,
                variant: SgChipVariant.filter,
                selected: rule.expireAfterSeconds == null,
                onSelected: (_) => unawaited(controller.setMessageExpiry(null)),
              ),
              for (final seconds in sgRuleExpirySeconds) ...[
                SizedBox(width: SgTokens.space[1]),
                SgChip(
                  key: ValueKey('sg-message-expiry-$seconds'),
                  label: _expiryLabel(l10n, seconds),
                  variant: SgChipVariant.filter,
                  selected: rule.expireAfterSeconds == seconds,
                  onSelected: (_) =>
                      unawaited(controller.setMessageExpiry(seconds)),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: SgTokens.space[1]),
          child: SgBidiText(
            l10n.ruleStopExpiry,
            key: const ValueKey('sg-message-expiry-stop'),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: SgTheme.of(context).text2),
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgRuleToggleRow(
          toggleKey: 'sg-message-delete-after-read',
          label: l10n.rulesDeleteAfterRead,
          stopLine: l10n.ruleStopDeleteAfterRead,
          value: rule.deleteAfterRead,
          onChanged: (value) => unawaited(
            controller.toggleMessageRule('delete_after_read', value),
          ),
        ),
        SgRuleToggleRow(
          toggleKey: 'sg-message-require-unlock',
          label: l10n.rulesRequireUnlock,
          stopLine: l10n.ruleStopUnlock,
          value: rule.requireUnlock,
          onChanged: (value) =>
              unawaited(controller.toggleMessageRule('unlock', value)),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const ValueKey('sg-rules-honesty-button'),
          icon: 'shield-check',
          label: l10n.rulesHonestyButton,
          onPressed: () => unawaited(showSgRuleHonestySheet(context)),
        ),
      ],
    );
  }
}

String _expiryLabel(SgLocalizations l10n, int seconds) {
  final key = sgRuleExpiryLabelKey(seconds);
  return switch (key) {
    'ruleExpiry30s' => l10n.ruleExpiry30s,
    'ruleExpiry5m' => l10n.ruleExpiry5m,
    'ruleExpiry1h' => l10n.ruleExpiry1h,
    'ruleExpiry1d' => l10n.ruleExpiry1d,
    'ruleExpiry1w' => l10n.ruleExpiry1w,
    _ => l10n.ruleExpiry4w,
  };
}

/// Shared expiry label used by the rules screen too. SG:RSL-01
String sgRuleExpiryLocalized(SgLocalizations l10n, int seconds) =>
    _expiryLabel(l10n, seconds);

/// Small helper to avoid an unused import warning for pressables in tests.
class SgRulePressable extends StatelessWidget {
  const SgRulePressable({
    super.key,
    required this.onTap,
    required this.child,
    this.semanticLabel,
  });

  final VoidCallback onTap;
  final Widget child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SgPressable(
      onTap: onTap,
      semanticLabel: semanticLabel ?? '',
      builder: (context, state) => child,
    );
  }
}
