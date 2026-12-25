// @summary Profile card and share card editor SCR-202 at /you/card: live card preview with QR, Light/Dark/Print styles, banner, accent, links, audio pronunciation, per-field visibility and save, share and print actions.
// SG:SCR-202 — profile card and share card editor.
// SG:ACC-22 — banner, accent, links, audio pronunciation and per-field visibility on the card.
// SG:EXP-07 — save image, share sheet and print actions for the share card.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_identity_store.dart';
import '../../../data/sg_profile_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_profile_providers.dart';
import 'sg_profile_widgets.dart';
import 'sg_share_card.dart';

class _SgLinkDraft {
  _SgLinkDraft({required this.label, required this.url, required this.visibility});
  final TextEditingController label;
  final TextEditingController url;
  SgVisibility visibility;

  void dispose() {
    label.dispose();
    url.dispose();
  }
}

class SgProfileCardScreen extends ConsumerStatefulWidget {
  const SgProfileCardScreen({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgProfileCardScreen> createState() =>
      _SgProfileCardScreenState();
}

class _SgProfileCardScreenState extends ConsumerState<SgProfileCardScreen> {
  final GlobalKey _cardKey = GlobalKey();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  SgProfile? _baseProfile;
  String _accentId = 'dawn';
  String _bannerId = 'dawn';
  SgShareCardStyle _style = SgShareCardStyle.light;
  SgShareAudience _audience = SgShareAudience.contacts;
  final List<_SgLinkDraft> _links = <_SgLinkDraft>[];
  SgVisibility _audioVisibility = SgVisibility.contacts;
  String? _audioPath;
  int? _audioDurationMs;
  bool _recording = false;
  bool _playing = false;
  bool _audioPermission = false;
  bool _saving = false;
  bool _working = false;
  bool _platformDenied = false;
  String? _notice;
  String? _linksError;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final draft in _links) {
      draft.dispose();
    }
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> _load() async {
    if (_loading || !mounted) return;
    _loading = true;
    setState(() {
      _status = SgProfileViewStatus.loading;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      final profile = await ref.read(sgProfileProvider.future);
      if (!mounted) return;
      final resolved =
          profile ??
          SgProfile.defaults(
            username: account.username,
            displayName: account.displayName,
          );
      for (final draft in _links) {
        draft.dispose();
      }
      _links
        ..clear()
        ..addAll(<_SgLinkDraft>[
          for (final link in resolved.links)
            _SgLinkDraft(
              label: TextEditingController(text: link.label),
              url: TextEditingController(text: link.url),
              visibility: link.visibility,
            ),
        ]);
      setState(() {
        _account = account;
        _baseProfile = resolved;
        _accentId = SgTokens.accents.containsKey(resolved.accentId)
            ? resolved.accentId
            : 'dawn';
        _bannerId = SgProfileBanner.fromId(resolved.bannerId).id;
        _audioPath = resolved.audioPath;
        _audioDurationMs = resolved.audioDurationMs;
        _audioVisibility = resolved.audioVisibility;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgProfileStatusForError(error);
      });
    } finally {
      _loading = false;
    }
  }

  SgProfile _draft() {
    final base =
        _baseProfile ??
        SgProfile.defaults(
          username: _account?.username ?? '',
          displayName: _account?.displayName ?? '',
        );
    return base.copyWith(
      username: _account?.username ?? base.username,
      accentId: _accentId,
      bannerId: _bannerId,
      links: <SgProfileLink>[
        for (final draft in _links)
          SgProfileLink(
            label: draft.label.text.trim(),
            url: draft.url.text.trim(),
            visibility: draft.visibility,
          ),
      ],
      audioPath: _audioPath,
      audioDurationMs: _audioDurationMs,
      audioVisibility: _audioVisibility,
      updatedAtMs: _now(),
    );
  }

  void _addLink() {
    if (_links.length >= sgMaxProfileLinks) return;
    setState(() {
      _links.add(
        _SgLinkDraft(
          label: TextEditingController(),
          url: TextEditingController(),
          visibility: SgVisibility.contacts,
        ),
      );
      _linksError = null;
    });
  }

  void _removeLink(int index) {
    setState(() {
      _links.removeAt(index).dispose();
      _linksError = null;
    });
  }

  Future<void> _toggleRecord() async {
    final platform = ref.read(sgIdentityPlatformProvider);
    final l10n = SgLocalizations.of(context);
    if (_recording) {
      try {
        final audio = await platform.stopAudioRecording();
        if (!mounted) return;
        setState(() {
          _recording = false;
          if (audio != null) {
            _audioPath = audio.path;
            _audioDurationMs = audio.durationMs;
            _notice = l10n.profileAudioRecorded;
          }
        });
      } on Object {
        if (!mounted) return;
        setState(() {
          _recording = false;
          _notice = l10n.signupErrorTitle;
        });
      }
      return;
    }
    try {
      final started = await platform.startAudioRecording();
      if (!mounted) return;
      setState(() {
        _recording = started;
        _audioPermission = !started;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _audioPermission =
            error.code == 'permission_denied' || error.code == 'unknown';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _audioPermission = true;
      });
    }
  }

  Future<void> _togglePlay() async {
    final platform = ref.read(sgIdentityPlatformProvider);
    final path = _audioPath;
    if (path == null || path.isEmpty) return;
    try {
      if (_playing) {
        await platform.stopAudio();
      } else {
        await platform.playAudio(path);
      }
      if (!mounted) return;
      setState(() {
        _playing = !_playing;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _playing = false;
      });
    }
  }

  Future<void> _deleteAudio() async {
    final platform = ref.read(sgIdentityPlatformProvider);
    final path = _audioPath;
    setState(() {
      _audioPath = null;
      _audioDurationMs = null;
      _playing = false;
      _recording = false;
    });
    if (path != null && path.isNotEmpty) {
      try {
        await platform.deleteAudio(path);
      } on Object {
        // The row no longer references the clip.
      }
    }
  }

  Future<void> _save() async {
    final l10n = SgLocalizations.of(context);
    final draft = _draft();
    final linkError = sgValidateProfileLinks(draft.links);
    if (linkError != null) {
      setState(() {
        _linksError = l10n.cardLinksError;
        _notice = null;
      });
      return;
    }
    final store = ref.read(sgIdentityStoreProvider);
    if (store == null) {
      setState(() {
        _notice = l10n.signupErrorTitle;
      });
      return;
    }
    setState(() {
      _saving = true;
      _linksError = null;
      _notice = null;
    });
    try {
      await store.saveProfile(draft);
      if (!mounted) return;
      ref.invalidate(sgProfileProvider);
      setState(() {
        _baseProfile = draft;
        _saving = false;
        _notice = l10n.cardSaved;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _notice = l10n.signupErrorTitle;
      });
    }
  }

  Future<Uint8List?> _render() => sgCapturePng(_cardKey);

  String _filename() => 'sargoshi-${_account?.username ?? 'card'}.png';

  Future<void> _runCardAction(_SgCardAction action) async {
    if (_working) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _working = true;
      _platformDenied = false;
      _notice = null;
    });
    try {
      final png = await _render();
      if (!mounted) return;
      if (png == null) {
        setState(() {
          _working = false;
          _notice = l10n.cardShareError;
        });
        return;
      }
      final platform = ref.read(sgIdentityPlatformProvider);
      final filename = _filename();
      String? notice;
      switch (action) {
        case _SgCardAction.saveImage:
          final saved = await platform.saveShareImage(png, filename);
          notice = saved == null
              ? l10n.cardShareError
              : l10n.cardImageSaved;
        case _SgCardAction.share:
          final shared = await platform.shareShareImage(
            png,
            filename,
            '${l10n.cardFindMe}: ${sgShareCardUrl(_account?.username ?? '')}',
          );
          notice = shared ? l10n.cardShared : l10n.cardShareUnavailable;
        case _SgCardAction.print:
          final started = await platform.printShareImage(
            png,
            l10n.cardTitle,
          );
          notice = started ? l10n.cardPrintStarted : l10n.cardShareError;
      }
      if (!mounted) return;
      setState(() {
        _working = false;
        _notice = notice;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _platformDenied = error.code == 'permission_denied';
        _notice = _platformDenied ? null : l10n.cardShareError;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _working = false;
        _notice = l10n.cardShareError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-card-scaffold'),
      title: l10n.cardTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-card',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.cardEmptyTitle,
              emptyBody: l10n.cardEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () async {
                await Navigator.of(context).pushNamed('/signup');
                if (mounted) await _load();
              },
            ),
    );
  }

  String _bannerLabel(SgLocalizations l10n, SgProfileBanner banner) {
    return switch (banner) {
      SgProfileBanner.dawn => l10n.cardBannerDawn,
      SgProfileBanner.vault => l10n.cardBannerVault,
      SgProfileBanner.subtle => l10n.cardBannerSubtle,
      SgProfileBanner.solid => l10n.cardBannerSolid,
    };
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final draft = _draft();
    final sg = SgTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: SgTokens.space[10] * 4),
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: RepaintBoundary(
                key: _cardKey,
                child: SgShareCard(
                  profile: draft,
                  style: _style,
                  audience: _audience,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: SgTokens.space[3]),
        SgProfileSectionLabel(l10n.cardStyle),
        SgSegmentedControl<SgShareCardStyle>(
          key: const Key('sg-card-style'),
          semanticLabel: l10n.cardStyle,
          value: _style,
          onChanged: (value) => setState(() {
            _style = value;
          }),
          options: <SgSegment<SgShareCardStyle>>[
            SgSegment<SgShareCardStyle>(
              value: SgShareCardStyle.light,
              label: l10n.cardStyleLight,
            ),
            SgSegment<SgShareCardStyle>(
              value: SgShareCardStyle.dark,
              label: l10n.cardStyleDark,
            ),
            SgSegment<SgShareCardStyle>(
              value: SgShareCardStyle.print,
              label: l10n.cardStylePrint,
            ),
          ],
        ),
        SgProfileSectionLabel(l10n.cardAudience),
        SgSegmentedControl<SgShareAudience>(
          key: const Key('sg-card-audience'),
          semanticLabel: l10n.cardAudience,
          value: _audience,
          onChanged: (value) => setState(() {
            _audience = value;
          }),
          options: <SgSegment<SgShareAudience>>[
            SgSegment<SgShareAudience>(
              value: SgShareAudience.contacts,
              label: l10n.commonContacts,
            ),
            SgSegment<SgShareAudience>(
              value: SgShareAudience.everyone,
              label: l10n.commonEveryone,
            ),
          ],
        ),
        SgProfileSectionLabel(l10n.cardBanner),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            for (final banner in SgProfileBanner.values)
              SgChip(
                key: Key('sg-card-banner-${banner.id}'),
                label: _bannerLabel(l10n, banner),
                selected: _bannerId == banner.id,
                onSelected: (_) => setState(() {
                  _bannerId = banner.id;
                }),
              ),
          ],
        ),
        SgProfileSectionLabel(l10n.cardAccent),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            for (final accentId in sgProfileAccentIds())
              if (SgTokens.accents.containsKey(accentId))
                SgChip(
                  key: Key('sg-card-accent-$accentId'),
                  label: SgTokens.accents[accentId]!.name,
                  selected: _accentId == accentId,
                  onSelected: (_) => setState(() {
                    _accentId = accentId;
                  }),
                ),
          ],
        ),
        SizedBox(height: SgTokens.space[4]),
        SgAudioPronunciationPanel(
          prefix: 'sg-card-audio',
          l10n: l10n,
          audioPath: _audioPath,
          recording: _recording,
          playing: _playing,
          permissionDenied: _audioPermission,
          onRecord: _toggleRecord,
          onPlay: _togglePlay,
          onDelete: _deleteAudio,
          visibility: _audioVisibility,
          onVisibilityChanged: (value) => setState(() {
            _audioVisibility = value;
          }),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-card-links'),
          title: l10n.cardLinksTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var index = 0; index < _links.length; index++)
                Padding(
                  key: Key('sg-card-link-$index'),
                  padding: EdgeInsets.only(bottom: SgTokens.space[3]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: SgBidiText(
                              '${l10n.cardLinksTitle} ${index + 1}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: sg.text2,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          SgIconButton(
                            key: Key('sg-card-remove-link-$index'),
                            icon: 'trash',
                            semanticLabel: l10n.cardRemoveLink,
                            onPressed: () => _removeLink(index),
                          ),
                        ],
                      ),
                      SgTextField(
                        key: Key('sg-card-link-label-$index'),
                        controller: _links[index].label,
                        hintText: l10n.cardLinkLabel,
                        semanticLabel: l10n.cardLinkLabel,
                        maxLength: 24,
                        onChanged: (_) => setState(() {
                          _linksError = null;
                        }),
                      ),
                      SizedBox(height: SgTokens.space[2]),
                      SgTextField(
                        key: Key('sg-card-link-url-$index'),
                        controller: _links[index].url,
                        hintText: l10n.cardLinkUrl,
                        semanticLabel: l10n.cardLinkUrl,
                        keyboardType: TextInputType.url,
                        maxLength: 2048,
                        onChanged: (_) => setState(() {
                          _linksError = null;
                        }),
                      ),
                      SizedBox(height: SgTokens.space[2]),
                      KeyedSubtree(
                        key: Key('sg-card-link-visibility-$index'),
                        child: SgSegmentedControl<SgVisibility>(
                          semanticLabel:
                              '${l10n.cardLinksTitle} ${index + 1}',
                          value: _links[index].visibility,
                          onChanged: (value) => setState(() {
                            _links[index].visibility = value;
                          }),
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
                      ),
                    ],
                  ),
                ),
              if (_linksError != null) ...<Widget>[
                SgBidiText(
                  _linksError!,
                  key: const Key('sg-card-links-error'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: sg.danger,
                  ),
                ),
                SizedBox(height: SgTokens.space[2]),
              ],
              SgTonalButton(
                key: const Key('sg-card-add-link'),
                label: l10n.cardAddLink,
                icon: 'link',
                onPressed: _links.length >= sgMaxProfileLinks ? null : _addLink,
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-card-save'),
          label: l10n.cardSave,
          icon: 'seal-check',
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
        if (_platformDenied) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-card-platform-denied'),
            level: SgAlertLevel.warning,
            title: l10n.signupPermissionTitle,
            message: l10n.cardPermissionDenied,
            tall: true,
          ),
        ],
        if (_notice != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Container(
            key: const Key('sg-card-notice'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            decoration: BoxDecoration(
              color: sg.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: sg.line),
            ),
            child: Semantics(
              liveRegion: true,
              child: SgBidiText(
                _notice!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: sg.text,
                ),
              ),
            ),
          ),
        ],
        if (_working) ...<Widget>[
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.cardWorking,
            key: const Key('sg-card-working'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: sg.text2,
            ),
          ),
        ],
        SizedBox(height: SgTokens.space[3]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            SgTonalButton(
              key: const Key('sg-card-save-image'),
              label: l10n.cardSaveImage,
              icon: 'download-simple',
              onPressed: _working
                  ? null
                  : () => _runCardAction(_SgCardAction.saveImage),
            ),
            SgTonalButton(
              key: const Key('sg-card-share'),
              label: l10n.cardShare,
              icon: 'share-network',
              onPressed: _working
                  ? null
                  : () => _runCardAction(_SgCardAction.share),
            ),
            SgTonalButton(
              key: const Key('sg-card-print'),
              label: l10n.cardPrint,
              icon: 'export',
              onPressed: _working
                  ? null
                  : () => _runCardAction(_SgCardAction.print),
            ),
          ],
        ),
      ],
    );
  }
}

enum _SgCardAction { saveImage, share, print }
