// @summary Contact link and QR manager at /you/links: rotating weekly, monthly or manual link, QR, revoke now, invite card PNG share with deferred deep link and saved contacts.
// SG:ACC-14 — rotating link and QR has a weekly or monthly schedule and a revoke-now action.
// SG:GRW-03 — shareable invite card image with QR and deferred deep link.
// SG:STA-04 — contact link reset revokes the old link.
// SG:ACC-02 — saved contacts list with remove.
// SG:SCR-016 — contact link and QR manager screen.
// SG:ALR-12 — banner warns when the invite link expires within 24 hours with Make a new link.
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_contacts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_qr.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../../profile/presentation/sg_share_card.dart' show sgCapturePng;
import '../application/sg_contacts_providers.dart';

class SgContactLinksScreen extends ConsumerStatefulWidget {
  const SgContactLinksScreen({super.key});

  @override
  ConsumerState<SgContactLinksScreen> createState() =>
      _SgContactLinksScreenState();
}

class _SgContactLinksScreenState extends ConsumerState<SgContactLinksScreen> {
  final GlobalKey _cardKey = GlobalKey();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgContactLink? _link;
  List<SgContact> _contacts = const <SgContact>[];
  String _username = '';
  String _displayName = '';
  String _schedule = 'weekly';
  String? _notice;
  String? _error;
  bool _busy = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  SgProfileViewStatus _statusFor(Object error) {
    if (error is SgContactsException) {
      return switch (error.kind) {
        SgContactsErrorKind.offline => SgProfileViewStatus.offline,
        SgContactsErrorKind.permissionDenied ||
        SgContactsErrorKind.unauthorized =>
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
      _error = null;
    });
    try {
      ref.invalidate(sgLocalAccountProvider);
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      final service = ref.read(sgContactsServiceProvider);
      final link = await service.contactLink(accessToken: account.accessToken);
      final contacts = await service.contacts();
      if (!mounted) return;
      setState(() {
        _username = account.username;
        _displayName = account.displayName;
        _link = link;
        _schedule = link.schedule == 'monthly' || link.schedule == 'manual'
            ? link.schedule
            : 'weekly';
        _contacts = contacts;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
    }
  }

  String _newIdempotencyKey() {
    final random = Random.secure();
    final nonce = List<int>.generate(
      8,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return 'contact-link-${DateTime.now().microsecondsSinceEpoch}-$nonce';
  }

  Future<void> _rotate() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
      _error = null;
    });
    try {
      final link = await ref
          .read(sgContactsServiceProvider)
          .rotateContactLink(
            accessToken: account.accessToken,
            schedule: _schedule,
            idempotencyKey: _newIdempotencyKey(),
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _link = link;
        _notice = l10n.contactsLinksRotated;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.contactsLinksError;
      });
    }
  }

  Future<void> _revoke() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
      _error = null;
    });
    try {
      final service = ref.read(sgContactsServiceProvider);
      await service.revokeContactLink(accessToken: account.accessToken);
      final link = await service.contactLink(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _link = link;
        _notice = l10n.contactsLinksRevoked;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.contactsLinksError;
      });
    }
  }

  Future<void> _shareInvite() async {
    if (_sharing) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _sharing = true;
      _notice = null;
      _error = null;
    });
    try {
      final png = await sgCapturePng(_cardKey);
      if (!mounted) return;
      if (png == null) {
        setState(() {
          _sharing = false;
          _error = l10n.contactsLinksShareFailed;
        });
        return;
      }
      final shared = await ref
          .read(sgIdentityPlatformProvider)
          .shareShareImage(
            png,
            'sargoshi-invite-$_username.png',
            '${l10n.contactsAddTitle}: ${sgInviteLink(_username)}',
          );
      if (!mounted) return;
      setState(() {
        _sharing = false;
        _notice = shared
            ? l10n.contactsLinksShared
            : l10n.contactsLinksShareFailed;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _sharing = false;
        _error = l10n.contactsLinksShareFailed;
      });
    }
  }

  Future<void> _removeContact(String username) async {
    final l10n = SgLocalizations.of(context);
    try {
      final service = ref.read(sgContactsServiceProvider);
      await service.removeContact(username);
      final contacts = await service.contacts();
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _notice = l10n.contactsRemoved;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _error = l10n.contactsLinksError);
    }
  }

  String _scheduleLabel(SgLocalizations l10n, String id) {
    return switch (id) {
      'monthly' => l10n.contactsLinksScheduleMonthly,
      'manual' => l10n.contactsLinksScheduleManual,
      _ => l10n.contactsLinksScheduleWeekly,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-contact-links-scaffold'),
      title: l10n.contactsLinksTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-contact-links-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.contactsLinksTitle,
              emptyBody: l10n.contactsLinksInactive,
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final link = _link;
    final url = link?.url;
    final active = link?.active == true && url != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-contact-links-notice'),
            level: SgAlertLevel.info,
            title: l10n.contactsLinksTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_error != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-contact-links-error'),
            level: SgAlertLevel.warning,
            title: l10n.contactsLinksTitle,
            message: _error!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        SgAlertCard(
          key: const Key('sg-contact-links-status'),
          level: SgAlertLevel.info,
          title: l10n.contactsLinksTitle,
          message: active
              ? l10n.contactsLinksActive
              : l10n.contactsLinksInactive,
        ),
        if (active &&
            link?.expiresAtMs != null &&
            link!.expiresAtMs! - DateTime.now().millisecondsSinceEpoch <=
                const Duration(hours: 24).inMilliseconds) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-alr12-banner'),
            level: SgAlertLevel.warning,
            title: l10n.alr12Title,
            message: l10n.alr12Body,
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const Key('sg-alr12-new-link'),
            label: l10n.alrActionMakeNewLink,
            icon: 'clock-counter-clockwise',
            onPressed: _busy ? null : () => unawaited(_rotate()),
          ),
        ],
        SizedBox(height: SgTokens.space[3]),
        if (active) ...<Widget>[
          Container(
            padding: EdgeInsets.all(SgTokens.space[4]),
            decoration: BoxDecoration(
              color: sg.s1,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: Column(
              children: <Widget>[
                SgQrCode(key: const Key('sg-contact-links-qr'), payload: url),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  l10n.contactsLinksQrHint,
                  style: textTheme.bodySmall?.copyWith(color: sg.text2),
                ),
              ],
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (link?.expiresAtMs != null)
          SgBidiText(
            l10n.contactsLinksExpires(
              sgFormatTimestamp(context, link!.expiresAtMs!),
            ),
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
        if (link?.rotatedAtMs != null)
          SgBidiText(
            l10n.contactsLinksLastRotated(
              sgFormatTimestamp(context, link!.rotatedAtMs!),
            ),
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
        SizedBox(height: SgTokens.space[3]),
        SgBidiText(
          l10n.contactsLinksScheduleLabel,
          style: textTheme.titleSmall?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            for (final id in const <String>['weekly', 'monthly', 'manual'])
              if (_schedule == id)
                SgPrimaryButton(
                  key: Key('sg-contact-links-schedule-$id'),
                  label: _scheduleLabel(l10n, id),
                  icon: 'clock-counter-clockwise',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _schedule = id),
                )
              else
                SgTonalButton(
                  key: Key('sg-contact-links-schedule-$id'),
                  label: _scheduleLabel(l10n, id),
                  icon: 'clock-counter-clockwise',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _schedule = id),
                ),
          ],
        ),
        SizedBox(height: SgTokens.space[3]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            SgPrimaryButton(
              key: const Key('sg-contact-links-rotate'),
              label: l10n.contactsLinksRotateAction,
              icon: 'clock-counter-clockwise',
              loading: _busy,
              onPressed: _busy ? null : () => unawaited(_rotate()),
            ),
            SgTonalButton(
              key: const Key('sg-contact-links-revoke'),
              label: l10n.contactsLinksRevokeAction,
              icon: 'trash',
              variant: SgTonalButtonVariant.danger,
              onPressed: _busy || !active ? null : () => unawaited(_revoke()),
            ),
          ],
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.contactsLinksInviteTitle,
          style: textTheme.titleSmall?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgBidiText(
          l10n.contactsLinksInviteBody,
          style: textTheme.bodySmall?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[2]),
        RepaintBoundary(
          key: _cardKey,
          child: Container(
            key: const Key('sg-invite-card'),
            padding: EdgeInsets.all(SgTokens.space[4]),
            decoration: BoxDecoration(
              color: sg.bg,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: Column(
              children: <Widget>[
                SgBidiText(
                  l10n.contactsAddTitle,
                  style: textTheme.titleMedium?.copyWith(color: sg.text),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgQrCode(
                  key: const Key('sg-invite-card-qr'),
                  payload: sgInviteLink(_username),
                  background: sg.bg,
                  foreground: sg.text,
                ),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  _displayName.isEmpty
                      ? '@$_username'
                      : '$_displayName · @$_username',
                  style: textTheme.bodyMedium?.copyWith(color: sg.text),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-contact-links-share'),
          label: l10n.contactsLinksShareAction,
          icon: 'share-network',
          loading: _sharing,
          onPressed: _sharing ? null : () => unawaited(_shareInvite()),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgBidiText(
          l10n.contactsLinksNoUpload,
          style: textTheme.bodySmall?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.contactsSavedTitle,
          style: textTheme.titleSmall?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        if (_contacts.isEmpty)
          SgBidiText(
            l10n.contactsSavedEmpty,
            key: const Key('sg-contact-links-contacts-empty'),
            style: textTheme.bodyMedium?.copyWith(color: sg.text2),
          )
        else
          for (final contact in _contacts)
            Container(
              key: Key('sg-contact-links-contact-${contact.username}'),
              margin: EdgeInsets.only(bottom: SgTokens.space[2]),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                border: Border.all(color: sg.line),
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SgBidiText(
                          contact.displayName,
                          style: textTheme.titleSmall?.copyWith(color: sg.text),
                        ),
                        SgBidiText(
                          '@${contact.username}',
                          style: textTheme.bodySmall?.copyWith(color: sg.text2),
                        ),
                      ],
                    ),
                  ),
                  SgIconButton(
                    key: Key('sg-contact-links-remove-${contact.username}'),
                    icon: 'trash',
                    semanticLabel: l10n.contactsRemoveAction,
                    onPressed: () =>
                        unawaited(_removeContact(contact.username)),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
