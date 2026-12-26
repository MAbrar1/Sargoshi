// @summary Public profile preview at /u/{username}: safe preview with display name and username, add-contact action and all profile states.
// SG:ACC-02 — safe preview before adding a contact by username or deep link.
// SG:GRW-03 — profile deep link opens the right public preview.
// SG:SCR-010 — public profile preview screen.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_contacts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_contacts_providers.dart';

class SgPublicProfileScreen extends ConsumerStatefulWidget {
  const SgPublicProfileScreen({super.key, required this.username});

  final String username;

  @override
  ConsumerState<SgPublicProfileScreen> createState() =>
      _SgPublicProfileScreenState();
}

class _SgPublicProfileScreenState extends ConsumerState<SgPublicProfileScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgContactPreview? _preview;
  String? _notice;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  SgProfileViewStatus _statusFor(Object error) {
    if (error is SgContactsException) {
      return switch (error.kind) {
        SgContactsErrorKind.notFound => SgProfileViewStatus.empty,
        SgContactsErrorKind.offline => SgProfileViewStatus.offline,
        SgContactsErrorKind.permissionDenied =>
          SgProfileViewStatus.permissionDenied,
        _ => SgProfileViewStatus.error,
      };
    }
    return SgProfileViewStatus.error;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
    });
    try {
      final input = sgParseAddInput(widget.username);
      final parsed = input ??
          SgAddInput(
            kind: SgAddInputKind.username,
            value: widget.username.trim().toLowerCase(),
            source: 'link',
          );
      final preview = await ref.read(sgContactsServiceProvider).preview(parsed);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
    }
  }

  Future<void> _add() async {
    final l10n = SgLocalizations.of(context);
    final preview = _preview;
    if (preview == null || _busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(sgContactsServiceProvider)
          .addFromPreview(preview, 'profile');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = l10n.contactsAddAdded;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = l10n.contactsAddLoadError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-public-profile-scaffold'),
      title: l10n.contactsProfileTitle,
      child: _status == SgProfileViewStatus.ready && _preview != null
          ? _buildReady(context, l10n, _preview!)
          : SgProfileStatePanel(
              prefix: 'sg-public-profile-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.contactsProfileTitle,
              emptyBody: l10n.contactsProfileNotFound,
            ),
    );
  }

  Widget _buildReady(
    BuildContext context,
    SgLocalizations l10n,
    SgContactPreview preview,
  ) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: const Key('sg-public-profile'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-public-profile-notice'),
            level: SgAlertLevel.info,
            title: l10n.contactsProfileTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        Container(
          padding: EdgeInsets.all(SgTokens.space[4]),
          decoration: BoxDecoration(
            color: sg.s1,
            border: Border.all(color: sg.line),
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          ),
          child: Column(
            children: <Widget>[
              SgIcon('user-circle', size: SgTokens.space[8], color: sg.text2),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                preview.displayName,
                style: textTheme.titleLarge?.copyWith(color: sg.text),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                '@${preview.username}',
                style: textTheme.bodyLarge?.copyWith(color: sg.text2),
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.contactsProfilePreviewNote,
                style: textTheme.bodySmall?.copyWith(color: sg.text2),
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-public-profile-add'),
          label: l10n.contactsProfileAddAction,
          icon: 'seal-check',
          loading: _busy,
          onPressed: _busy ? null : () => unawaited(_add()),
        ),
      ],
    );
  }
}
