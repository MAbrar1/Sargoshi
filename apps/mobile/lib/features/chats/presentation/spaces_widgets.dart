// @summary Shared Space and audience list widgets for P07B-S07: Space names, unread dots, the per-Space lock panel and app lock unlock sheet, and the STE-31 chat Spaces section with its multi-select sheet.
// SG:SPC-01 — Space display names, icons, colour dots, lock state and the unlock flow through app lock.
// SG:STE-31 — chat info shows the Spaces of a chat and changes them with a multi-select sheet.
// SG:STE-32 — per-Space lock and notifications settings.
// SG:CMP-33 — unread dots and colours for the Space switcher.
// SG:ORG-16 — audience list names and colour dots.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_app_lock.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_spaces_controller.dart';
import 'chat_list_widgets.dart';

/// Localized name of a Space: built-in and preset Spaces use their string
/// resource, custom Spaces use their saved name. SG:SPC-01 CMP-33
String sgSpaceName(SgLocalizations l10n, SgSpace space) => switch (space.id) {
  sgPersonalSpaceId => l10n.spacePersonal,
  sgWorkSpaceId => l10n.spaceWork,
  sgFamilySpaceId => l10n.spaceFamily,
  sgSchoolSpaceId => l10n.spaceSchool,
  _ => space.name,
};

/// Localized name of a Space preset. SG:SPC-01
String sgSpacePresetName(SgLocalizations l10n, SgSpacePreset preset) =>
    switch (preset.id) {
      sgWorkSpaceId => l10n.spaceWork,
      sgFamilySpaceId => l10n.spaceFamily,
      sgSchoolSpaceId => l10n.spaceSchool,
      _ => preset.name,
    };

/// Localized name of a Space notification profile. SG:STE-32
String sgSpaceNotifyName(SgLocalizations l10n, SgSpaceNotifyProfile profile) =>
    switch (profile) {
      SgSpaceNotifyProfile.all => l10n.spaceNotifyAll,
      SgSpaceNotifyProfile.afterHours => l10n.spaceNotifyAfterHours,
      SgSpaceNotifyProfile.muted => l10n.spaceNotifyMuted,
    };

/// Localized one-line explanation of a Space notification profile.
/// SG:STE-32
String sgSpaceNotifyBody(SgLocalizations l10n, SgSpaceNotifyProfile profile) =>
    switch (profile) {
      SgSpaceNotifyProfile.all => l10n.spaceNotifyAll,
      SgSpaceNotifyProfile.afterHours => l10n.spaceNotifyAfterHoursBody,
      SgSpaceNotifyProfile.muted => l10n.spaceNotifyMutedBody,
    };

/// Failure text for a Spaces action: offline, permission denied or general
/// error, read from the controller banners. SG:SPC-01
String sgSpacesFailureText(SgLocalizations l10n, SgSpacesController c) =>
    c.offlineBanner
    ? l10n.spaceOffline
    : c.permissionBanner
    ? l10n.spacePermission
    : l10n.spaceError;

/// Localized name of an audience list usage place. SG:ORG-16
String sgAudienceUseName(SgLocalizations l10n, SgAudienceUse use) =>
    switch (use) {
      SgAudienceUse.lastSeen => l10n.audienceUseLastSeen,
      SgAudienceUse.moments => l10n.audienceUseMoments,
      SgAudienceUse.calls => l10n.audienceUseCalls,
      SgAudienceUse.status => l10n.audienceUseStatus,
      SgAudienceUse.broadcast => l10n.audienceUseBroadcast,
    };

/// Round colour dot for a Space or audience list colour id. SG:SPC-01
class SgSpaceColorDot extends StatelessWidget {
  const SgSpaceColorDot({super.key, required this.colorId, this.size = 12});

  final String colorId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: sgLabelColor(theme, colorId),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Space icon inside a soft colour circle. SG:SPC-01
class SgSpaceAvatar extends StatelessWidget {
  const SgSpaceAvatar({
    super.key,
    required this.icon,
    required this.colorId,
    this.size = 40,
  });

  final String icon;
  final String colorId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final color = sgLabelColor(theme, colorId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: SgIcon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Unread dot with optional count for a Space row. SG:CMP-33
class SgSpaceUnreadDot extends StatelessWidget {
  const SgSpaceUnreadDot({
    super.key,
    required this.count,
    required this.semanticLabel,
  });

  final int count;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final theme = SgTheme.of(context);
    return Semantics(
      label: semanticLabel,
      child: Container(
        key: const ValueKey('sg-space-unread-dot'),
        constraints: BoxConstraints(minWidth: SgTokens.space[4]),
        height: SgTokens.space[4],
        padding: EdgeInsets.symmetric(horizontal: SgTokens.space[1]),
        decoration: BoxDecoration(
          color: theme.accentFill,
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        ),
        alignment: Alignment.center,
        child: ExcludeSemantics(
          child: SgBidiText(
            '$count',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.onVault),
          ),
        ),
      ),
    );
  }
}

/// Locked Space panel for the chat list with the unlock action.
/// SG:SPC-01 STE-32
class SgSpaceLockedPanel extends StatelessWidget {
  const SgSpaceLockedPanel({
    super.key,
    required this.space,
    required this.onUnlock,
  });

  final SgSpace space;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgChatStatePanel(
      key: const ValueKey('sg-chatlist-locked'),
      title: l10n.spaceLockedTitle,
      body: l10n.spaceLockedBody,
      icon: 'lock-key',
      actionLabel: l10n.spaceUnlock,
      actionKey: const ValueKey('sg-chatlist-unlock'),
      onAction: onUnlock,
    );
  }
}

/// Opens the sheet that unlocks the current locked Space for this session
/// using the existing app lock PIN or biometrics. SG:SPC-01 STE-32
Future<void> showSgSpaceUnlockSheet(
  BuildContext context, {
  required SgChatListController controller,
}) {
  return showSgBottomSheet<void>(
    context,
    builder: (_) => _SgSpaceUnlockSheet(controller: controller),
  );
}

class _SgSpaceUnlockSheet extends ConsumerStatefulWidget {
  const _SgSpaceUnlockSheet({required this.controller});

  final SgChatListController controller;

  @override
  ConsumerState<_SgSpaceUnlockSheet> createState() => _SgSpaceUnlockSheetState();
}

class _SgSpaceUnlockSheetState extends ConsumerState<_SgSpaceUnlockSheet> {
  final TextEditingController _pin = TextEditingController();
  SgAppLockController? _lock;
  SgAppLockMode _mode = SgAppLockMode.off;
  bool _loading = true;
  bool _busy = false;
  bool _wrong = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    _pin.dispose();
    _lock?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    final bridge = ref.read(sgPlatformBridgeProvider);
    String? storedMode;
    try {
      storedMode = await bridge.readSetting(SgSettingKeys.appLockMode);
    } on Object {
      storedMode = null;
    }
    final mode = SgAppLockModeWire.fromWire(
      storedMode ?? ref.read(sgInitialSettingsProvider).appLockMode,
    );
    if (mode == SgAppLockMode.off) {
      if (!mounted) return;
      setState(() {
        _mode = SgAppLockMode.off;
        _loading = false;
      });
      return;
    }
    final lock = SgAppLockController(
      bridge: ref.read(sgPlatformBridgeProvider),
      platform: ref.read(sgAppLockPlatformProvider),
      deriver: ref.read(sgAppLockPinDeriverProvider),
      initialMode: mode,
    );
    _lock = lock;
    try {
      await lock.start();
    } on Object {
      if (!mounted) return;
      setState(() {
        _mode = lock.mode;
        _loading = false;
        _wrong = true;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _mode = lock.mode;
      _loading = false;
    });
  }

  Future<void> _unlockWithPin() async {
    final lock = _lock;
    if (lock == null || _busy) return;
    setState(() {
      _busy = true;
      _wrong = false;
    });
    bool ok = false;
    try {
      ok = await lock.unlockWithPin(_pin.text.trim());
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _wrong = true;
      });
      return;
    }
    await widget.controller.unlockCurrentSpace();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _unlockWithBiometric(SgLocalizations l10n) async {
    final lock = _lock;
    if (lock == null || _busy) return;
    setState(() {
      _busy = true;
      _wrong = false;
    });
    final name = sgSpaceName(l10n, widget.controller.currentSpace);
    final ok = await lock.unlockWithBiometric(
      reason: l10n.spaceUnlockTitle(name),
      fallbackLabel: l10n.spaceUnlockBiometricFallback,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _wrong = true;
      });
      return;
    }
    await widget.controller.unlockCurrentSpace();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final name = sgSpaceName(l10n, widget.controller.currentSpace);
    return SgBottomSheet(
      key: const ValueKey('sg-space-unlock-sheet'),
      title: l10n.spaceUnlockTitle(name),
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.spaceCancel,
      semanticLabel: l10n.spaceUnlockTitle(name),
      child: Padding(
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: _loading
            ? const Center(
                child: SgSkeleton(variant: SgSkeletonVariant.listRow),
              )
            : _mode == SgAppLockMode.off
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgBidiText(
                    l10n.spaceUnlockNeedsAppLock,
                    key: const ValueKey('sg-space-unlock-needs-lock'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-space-open-applock'),
                    label: l10n.spaceOpenAppLock,
                    icon: 'lock-key',
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed('/lock');
                    },
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgBidiText(
                    l10n.spaceUnlockBody,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  if (_mode == SgAppLockMode.biometrics) ...<Widget>[
                    SgPrimaryButton(
                      key: const ValueKey('sg-space-unlock-biometric'),
                      label: l10n.spaceUnlock,
                      icon: 'lock-key',
                      loading: _busy,
                      onPressed: () =>
                          unawaited(_unlockWithBiometric(l10n)),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                  ],
                  SgTextField(
                    key: const ValueKey('sg-space-unlock-pin'),
                    controller: _pin,
                    hintText: l10n.spaceUnlockPinHint,
                    semanticLabel: l10n.spaceUnlockPinHint,
                    obscureText: true,
                    visibilityToggleLabel: l10n.spaceUnlock,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    onChanged: (_) => setState(() {
                      _wrong = false;
                    }),
                    onSubmitted: (_) => unawaited(_unlockWithPin()),
                  ),
                  if (_wrong) ...<Widget>[
                    SizedBox(height: SgTokens.space[1]),
                    Semantics(
                      liveRegion: true,
                      child: SgBidiText(
                        l10n.spaceUnlockWrong,
                        key: const ValueKey('sg-space-unlock-error'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: theme.danger),
                        direction: Directionality.of(context),
                      ),
                    ),
                  ],
                  SizedBox(height: SgTokens.space[3]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-space-unlock-submit'),
                    label: l10n.spaceUnlock,
                    icon: 'lock-key',
                    loading: _busy,
                    onPressed: () => unawaited(_unlockWithPin()),
                  ),
                ],
              ),
      ),
    );
  }
}

/// STE-31 section in chat info: shows the Spaces of one chat and opens the
/// multi-select sheet. SG:STE-31 SPC-01
class SgChatSpacesSection extends StatefulWidget {
  const SgChatSpacesSection({
    super.key,
    required this.chatId,
    required this.spacesController,
  });

  final String chatId;
  final SgSpacesController spacesController;

  @override
  State<SgChatSpacesSection> createState() => _SgChatSpacesSectionState();
}

class _SgChatSpacesSectionState extends State<SgChatSpacesSection> {
  Set<String> _assigned = <String>{};
  bool _loading = true;
  bool _error = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final ids = await widget.spacesController.chatSpaces(widget.chatId);
      if (!mounted) return;
      setState(() {
        _assigned = ids.toSet();
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final selected = await showSgChatSpacesSheet(
      context,
      spacesController: widget.spacesController,
      initial: _assigned,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _saveError = null;
    });
    final saved = await widget.spacesController.setChatSpaces(
      widget.chatId,
      selected,
    );
    if (!mounted) return;
    if (saved) {
      setState(() {
        _assigned = selected.isEmpty
            ? <String>{sgPersonalSpaceId}
            : selected;
      });
    } else {
      setState(() {
        _saveError = sgSpacesFailureText(
          SgLocalizations.of(context),
          widget.spacesController,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final sectionStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: theme.text2);
    final valueStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: theme.text);
    return Column(
      key: const ValueKey('sg-info-spaces'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SgBidiText(l10n.chatSpacesLabel, style: sectionStyle),
        SizedBox(height: SgTokens.space[1]),
        if (_loading)
          const SgSkeleton(variant: SgSkeletonVariant.listRow)
        else if (_error)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.spaceError,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.danger),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgGhostButton(
                key: const ValueKey('sg-info-spaces-retry'),
                label: l10n.chatsRetry,
                onPressed: () => unawaited(_load()),
              ),
            ],
          )
        else ...<Widget>[
          SgBidiText(
            l10n.chatSpacesBody,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
            direction: Directionality.of(context),
          ),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: <Widget>[
              for (final space in widget.spacesController.spaces)
                if (_assigned.contains(space.id))
                  SgChip(
                    key: ValueKey('sg-info-space-${space.id}'),
                    label: sgSpaceName(l10n, space),
                    icon: space.icon,
                    variant: SgChipVariant.filter,
                    selected: true,
                    onSelected: (_) => unawaited(_edit()),
                  ),
              if (_assigned.isEmpty)
                SgBidiText(l10n.spaceEmptyTitle, style: valueStyle),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          SgTonalButton(
            key: const ValueKey('sg-info-spaces-edit'),
            label: l10n.chatSpacesEdit,
            icon: 'note-pencil',
            onPressed: () => unawaited(_edit()),
          ),
          if (_saveError != null)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: Semantics(
                liveRegion: true,
                child: SgBidiText(
                  _saveError!,
                  key: const ValueKey('sg-info-spaces-error'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.danger),
                  direction: Directionality.of(context),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Multi-select sheet for the Spaces of one chat. Returns the chosen Space ids
/// or null when dismissed. SG:STE-31
Future<Set<String>?> showSgChatSpacesSheet(
  BuildContext context, {
  required SgSpacesController spacesController,
  required Set<String> initial,
}) {
  return showSgBottomSheet<Set<String>>(
    context,
    builder: (_) => _SgChatSpacesSheet(
      spacesController: spacesController,
      initial: initial,
    ),
  );
}

class _SgChatSpacesSheet extends StatefulWidget {
  const _SgChatSpacesSheet({
    required this.spacesController,
    required this.initial,
  });

  final SgSpacesController spacesController;
  final Set<String> initial;

  @override
  State<_SgChatSpacesSheet> createState() => _SgChatSpacesSheetState();
}

class _SgChatSpacesSheetState extends State<_SgChatSpacesSheet> {
  late final Set<String> _selected = Set<String>.of(widget.initial);

  void _toggle(String id) {
    setState(() {
      if (_selected.contains(id)) {
        if (_selected.length > 1) _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      key: const ValueKey('sg-chatspaces-sheet'),
      title: l10n.chatSpacesLabel,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.spaceCancel,
      semanticLabel: l10n.chatSpacesLabel,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgBidiText(
              l10n.chatSpacesBody,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: theme.text2),
              direction: Directionality.of(context),
            ),
            SizedBox(height: SgTokens.space[2]),
            for (final space in widget.spacesController.spaces)
              Padding(
                padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                child: SgPressable(
                  key: ValueKey('sg-chatspaces-row-${space.id}'),
                  onTap: () => _toggle(space.id),
                  minHeight: SgTokens.target.comfortable,
                  semanticLabel: sgSpaceName(l10n, space),
                  semanticChecked: _selected.contains(space.id),
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['card']!,
                  ),
                  builder: (context, state) => Container(
                    decoration: BoxDecoration(
                      color: state == SgPressableState.pressed
                          ? theme.s2
                          : theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: SgTokens.space[2],
                      vertical: SgTokens.space[1],
                    ),
                    child: Row(
                      children: [
                        SgSpaceAvatar(icon: space.icon, colorId: space.color),
                        SizedBox(width: SgTokens.space[2]),
                        Expanded(
                          child: SgBidiText(
                            sgSpaceName(l10n, space),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: theme.text),
                            direction: Directionality.of(context),
                          ),
                        ),
                        SgIcon(
                          _selected.contains(space.id)
                              ? 'seal-check'
                              : 'circle-dashed',
                          size: SgTokens.space[5],
                          color: _selected.contains(space.id)
                              ? theme.accentFill
                              : theme.text2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            SizedBox(height: SgTokens.space[2]),
            SgPrimaryButton(
              key: const ValueKey('sg-chatspaces-save'),
              label: l10n.spaceSave,
              icon: 'seal-check',
              onPressed: () => Navigator.of(context).pop(_selected),
            ),
          ],
        ),
      ),
    );
  }
}
