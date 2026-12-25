// @summary Shared profile-feature chrome: state panels for loading, empty, error, offline and permission denied, section cards, visibility selector and audio pronunciation controls.
// SG:SCR-015 SG:SCR-020 SG:SCR-201 SG:SCR-202
// SG:ACC-06 — visibility selector for per-field audience rules.
// SG:ACC-22 — audio pronunciation record, play and delete controls.
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_identity_api.dart';
import '../../../data/sg_profile_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';

/// View states shared by the profile, username, status and card screens.
enum SgProfileViewStatus {
  loading,
  ready,
  empty,
  error,
  offline,
  permissionDenied,
}

/// Maps a typed identity error to a screen state.
SgProfileViewStatus sgProfileStatusForError(Object error) {
  Object root = error;
  while (root is ProviderException) {
    root = root.exception;
  }
  if (root is SgIdentityException) {
    return switch (root.kind) {
      SgIdentityErrorKind.offline => SgProfileViewStatus.offline,
      SgIdentityErrorKind.permissionDenied ||
      SgIdentityErrorKind.notConfigured => SgProfileViewStatus.permissionDenied,
      _ => SgProfileViewStatus.error,
    };
  }
  return SgProfileViewStatus.error;
}

/// Formats a millisecond timestamp as a short local date and time using the
/// active Material localizations.
String sgFormatTimestamp(BuildContext context, int ms) {
  final localizations = MaterialLocalizations.of(context);
  final date = DateTime.fromMillisecondsSinceEpoch(ms);
  final dateText = localizations.formatShortDate(date);
  final timeText = localizations.formatTimeOfDay(
    TimeOfDay.fromDateTime(date),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$dateText $timeText';
}

class SgProfileScaffold extends StatelessWidget {
  const SgProfileScaffold({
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

class SgSectionCard extends StatelessWidget {
  const SgSectionCard({super.key, required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.all(SgTokens.space[4]),
      decoration: BoxDecoration(
        color: sg.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(
          color: sg.line,
          width: SgTokens.component.controlBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (title != null) ...<Widget>[
            SgBidiText(
              title!,
              style: textTheme.titleSmall?.copyWith(
                color: sg.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: SgTokens.space[3]),
          ],
          child,
        ],
      ),
    );
  }
}

class SgProfileSectionLabel extends StatelessWidget {
  const SgProfileSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: SgTokens.space[4],
        bottom: SgTokens.space[2],
      ),
      child: SgBidiText(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: sg.text2, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class SgProfileStatePanel extends StatelessWidget {
  const SgProfileStatePanel({
    super.key,
    required this.prefix,
    required this.status,
    required this.l10n,
    required this.onRetry,
    this.emptyTitle,
    this.emptyBody,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.message,
  });

  final String prefix;
  final SgProfileViewStatus status;
  final SgLocalizations l10n;
  final VoidCallback onRetry;
  final String? emptyTitle;
  final String? emptyBody;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (status == SgProfileViewStatus.loading) {
      return Column(
        key: Key('$prefix-loading'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SgSkeleton(variant: SgSkeletonVariant.card, animate: false),
          SizedBox(height: SgTokens.space[3]),
          const SgSkeleton(variant: SgSkeletonVariant.listRow, animate: false),
          SizedBox(height: SgTokens.space[3]),
          const SgSkeleton(variant: SgSkeletonVariant.listRow, animate: false),
        ],
      );
    }
    if (status == SgProfileViewStatus.empty) {
      return Column(
        key: Key('$prefix-empty'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgAlertCard(
            level: SgAlertLevel.info,
            title: emptyTitle ?? l10n.profileEmptyTitle,
            message: emptyBody ?? l10n.profileEmptyBody,
            actionLabel: emptyActionLabel ?? l10n.homeCreateAccount,
            onAction: onEmptyAction,
            tall: true,
          ),
        ],
      );
    }
    if (status == SgProfileViewStatus.offline) {
      return _panel(
        context,
        keyName: '$prefix-offline',
        level: SgAlertLevel.warning,
        title: l10n.signupOfflineTitle,
        body: l10n.signupOffline,
      );
    }
    if (status == SgProfileViewStatus.permissionDenied) {
      return _panel(
        context,
        keyName: '$prefix-permission',
        level: SgAlertLevel.warning,
        title: l10n.signupPermissionTitle,
        body: message ?? l10n.profilePermissionDenied,
      );
    }
    return _panel(
      context,
      keyName: '$prefix-error',
      level: SgAlertLevel.critical,
      title: l10n.signupErrorTitle,
      body: message ?? l10n.signupErrorTitle,
    );
  }

  Widget _panel(
    BuildContext context, {
    required String keyName,
    required SgAlertLevel level,
    required String title,
    required String body,
  }) {
    return Column(
      key: Key(keyName),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(level: level, title: title, message: body, tall: true),
        SizedBox(height: SgTokens.space[3]),
        SgTonalButton(
          key: Key('$prefix-retry'),
          label: l10n.signupRetry,
          icon: 'clock-counter-clockwise',
          onPressed: onRetry,
        ),
      ],
    );
  }
}

class SgVisibilityField extends StatelessWidget {
  const SgVisibilityField({
    super.key,
    required this.l10n,
    required this.label,
    required this.value,
    required this.onChanged,
    this.fieldKey,
  });

  final SgLocalizations l10n;
  final String label;
  final SgVisibility value;
  final ValueChanged<SgVisibility> onChanged;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: fieldKey,
      padding: EdgeInsets.only(bottom: SgTokens.space[3]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgProfileSectionLabel(label),
          SgSegmentedControl<SgVisibility>(
            semanticLabel: label,
            value: value,
            onChanged: onChanged,
            options: <SgSegment<SgVisibility>>[
              SgSegment<SgVisibility>(
                value: SgVisibility.everyone,
                label: l10n.commonEveryone,
              ),
              SgSegment<SgVisibility>(
                value: SgVisibility.contacts,
                label: l10n.commonContacts,
              ),
              SgSegment<SgVisibility>(
                value: SgVisibility.nobody,
                label: l10n.commonNobody,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SgAudioPronunciationPanel extends StatelessWidget {
  const SgAudioPronunciationPanel({
    super.key,
    required this.prefix,
    required this.l10n,
    required this.audioPath,
    required this.recording,
    required this.playing,
    required this.permissionDenied,
    required this.onRecord,
    required this.onPlay,
    required this.onDelete,
    this.visibility,
    this.onVisibilityChanged,
  });

  final String prefix;
  final SgLocalizations l10n;
  final String? audioPath;
  final bool recording;
  final bool playing;
  final bool permissionDenied;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final VoidCallback onDelete;
  final SgVisibility? visibility;
  final ValueChanged<SgVisibility>? onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final hasAudio = audioPath != null && audioPath!.isNotEmpty;
    return SgSectionCard(
      key: Key('$prefix-panel'),
      title: l10n.profileAudioTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (permissionDenied) ...<Widget>[
            SgAlertCard(
              key: Key('$prefix-permission'),
              level: SgAlertLevel.warning,
              title: l10n.signupPermissionTitle,
              message: l10n.profileAudioPermission,
            ),
            SizedBox(height: SgTokens.space[3]),
          ],
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SgTonalButton(
                key: Key('$prefix-record'),
                label: recording
                    ? l10n.profileAudioStop
                    : l10n.profileAudioRecord,
                icon: 'microphone',
                onPressed: onRecord,
              ),
              if (hasAudio)
                SgIconButton(
                  key: Key('$prefix-play'),
                  icon: playing ? 'speaker-high' : 'speaker-high',
                  semanticLabel: playing
                      ? l10n.profileAudioStopPlay
                      : l10n.profileAudioPlay,
                  variant: SgIconButtonVariant.filled,
                  selected: playing,
                  onPressed: onPlay,
                ),
              if (hasAudio)
                SgIconButton(
                  key: Key('$prefix-delete'),
                  icon: 'trash',
                  semanticLabel: l10n.profileAudioDelete,
                  onPressed: onDelete,
                ),
            ],
          ),
          if (hasAudio) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.profileAudioRecorded,
              key: Key('$prefix-recorded'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: sg.text2),
            ),
          ],
          if (visibility != null && onVisibilityChanged != null) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgVisibilityField(
              l10n: l10n,
              label: l10n.profileAudioVisibility,
              value: visibility!,
              onChanged: onVisibilityChanged!,
            ),
          ],
        ],
      ),
    );
  }
}
