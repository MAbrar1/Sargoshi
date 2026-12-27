// @summary Profile and field visibility screen SCR-015 at /you/profile: photo, name, bio, per-field audience controls, audience preview, name pronunciation audio and save to encrypted storage.
// SG:SCR-015 — profile screen with per-field visibility and live audience preview.
// SG:ACC-06 — display name, bio, photo and each field visibility.
// SG:ACC-22 — name pronunciation audio and link to the profile card editor.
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
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_profile_providers.dart';
import 'sg_profile_widgets.dart';

class SgProfileScreen extends ConsumerStatefulWidget {
  const SgProfileScreen({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgProfileScreen> createState() => _SgProfileScreenState();
}

class _SgProfileScreenState extends ConsumerState<SgProfileScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _bio = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  SgProfile? _profile;
  Uint8List? _photo;
  SgVisibility _nameVisibility = SgVisibility.contacts;
  SgVisibility _photoVisibility = SgVisibility.contacts;
  SgVisibility _bioVisibility = SgVisibility.contacts;
  SgVisibility _audioVisibility = SgVisibility.contacts;
  String? _audioPath;
  int? _audioDurationMs;
  SgShareAudience _audience = SgShareAudience.contacts;
  bool _recording = false;
  bool _playing = false;
  bool _audioPermission = false;
  bool _photoBusy = false;
  bool _saving = false;
  String? _nameError;
  String? _bioError;
  String? _notice;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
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
      _name.text = resolved.displayName;
      _bio.text = resolved.bio;
      setState(() {
        _account = account;
        _profile = resolved;
        _photo = resolved.photo;
        _nameVisibility = resolved.nameVisibility;
        _photoVisibility = resolved.photoVisibility;
        _bioVisibility = resolved.bioVisibility;
        _audioVisibility = resolved.audioVisibility;
        _audioPath = resolved.audioPath;
        _audioDurationMs = resolved.audioDurationMs;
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
        _profile ??
        SgProfile.defaults(
          username: _account?.username ?? '',
          displayName: _name.text.trim(),
        );
    return base.copyWith(
      displayName: _name.text.trim(),
      bio: _bio.text.trim(),
      username: _account?.username ?? base.username,
      photo: _photo,
      nameVisibility: _nameVisibility,
      photoVisibility: _photoVisibility,
      bioVisibility: _bioVisibility,
      audioVisibility: _audioVisibility,
      audioPath: _audioPath,
      audioDurationMs: _audioDurationMs,
      updatedAtMs: _now(),
    );
  }

  Future<void> _pickPhoto() async {
    if (_photoBusy) return;
    setState(() {
      _photoBusy = true;
      _notice = null;
    });
    final l10n = SgLocalizations.of(context);
    try {
      final bytes = await ref.read(sgIdentityPlatformProvider).pickPhoto();
      if (!mounted) return;
      if (bytes == null) return;
      if (bytes.length > 2 * 1024 * 1024) {
        setState(() {
          _notice = l10n.profilePhotoTooLarge;
        });
        return;
      }
      setState(() {
        _photo = Uint8List.fromList(bytes);
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _notice = error.code == 'photo_too_large'
            ? l10n.profilePhotoTooLarge
            : l10n.signupErrorTitle;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _notice = l10n.signupErrorTitle;
      });
    } finally {
      if (mounted) {
        setState(() {
          _photoBusy = false;
        });
      }
    }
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
        // The row no longer references the clip; leftovers stay app-private.
      }
    }
  }

  Future<void> _save() async {
    final l10n = SgLocalizations.of(context);
    final nameError = sgValidateProfileName(_name.text);
    final bioError = sgValidateProfileBio(_bio.text);
    if (nameError != null || bioError != null) {
      setState(() {
        _nameError = nameError == null ? null : l10n.profileNameError;
        _bioError = bioError == null ? null : l10n.profileBioError;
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
      _nameError = null;
      _bioError = null;
      _notice = null;
    });
    final draft = _draft();
    try {
      await store.saveProfile(draft);
      if (!mounted) return;
      ref.invalidate(sgProfileProvider);
      setState(() {
        _profile = draft;
        _notice = l10n.profileSaved;
        _saving = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _notice = l10n.signupErrorTitle;
        _saving = false;
      });
    }
  }

  Future<void> _openUsername() async {
    await Navigator.of(context).pushNamed('/you/username');
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final status = _status;
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-profile-scaffold'),
      title: l10n.profileTitle,
      child: status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-profile',
              status: status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.profileEmptyTitle,
              emptyBody: l10n.profileEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () async {
                await Navigator.of(context).pushNamed('/signup');
                if (mounted) await _load();
              },
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final draft = _draft();
    final sg = SgTheme.of(context);
    final hasPhoto = _photo != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          Container(
            key: const Key('sg-profile-notice'),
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
          SizedBox(height: SgTokens.space[4]),
        ],
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              SgAvatar(
                key: const Key('sg-profile-avatar'),
                name: draft.displayName.isEmpty
                    ? (_account?.username ?? '?')
                    : draft.displayName,
                size: SgTokens.component.avatarSizes[5],
                image: _photo == null ? null : MemoryImage(_photo!),
                semanticLabel: l10n.cardPhotoAlt,
              ),
              if (_photoBusy)
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[3]),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            SgTonalButton(
              key: const Key('sg-profile-photo-pick'),
              label: l10n.profilePhotoPick,
              icon: 'camera',
              onPressed: _photoBusy ? null : _pickPhoto,
            ),
            if (hasPhoto)
              SgTonalButton(
                key: const Key('sg-profile-photo-remove'),
                label: l10n.profilePhotoRemove,
                icon: 'trash',
                variant: SgTonalButtonVariant.danger,
                onPressed: () => setState(() {
                  _photo = null;
                }),
              ),
          ],
        ),
        SizedBox(height: SgTokens.space[4]),
        SgTextField(
          key: const Key('sg-profile-name'),
          controller: _name,
          hintText: l10n.profileDisplayName,
          semanticLabel: l10n.profileDisplayName,
          errorText: _nameError,
          maxLength: 64,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: SgTokens.space[3]),
        SgTextField(
          key: const Key('sg-profile-bio'),
          controller: _bio,
          hintText: l10n.profileBioHint,
          helperText: l10n.profileBio,
          semanticLabel: l10n.profileBio,
          errorText: _bioError,
          maxLength: 160,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
        ),
        const SgProfileSectionLabel(''),
        SgSectionCard(
          key: const Key('sg-profile-visibility'),
          title: l10n.profileTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgVisibilityField(
                fieldKey: const Key('sg-profile-name-visibility'),
                l10n: l10n,
                label: l10n.profileNameVisibility,
                value: _nameVisibility,
                onChanged: (value) => setState(() {
                  _nameVisibility = value;
                }),
              ),
              SgVisibilityField(
                fieldKey: const Key('sg-profile-photo-visibility'),
                l10n: l10n,
                label: l10n.profilePhotoVisibility,
                value: _photoVisibility,
                onChanged: (value) => setState(() {
                  _photoVisibility = value;
                }),
              ),
              SgVisibilityField(
                fieldKey: const Key('sg-profile-bio-visibility'),
                l10n: l10n,
                label: l10n.profileBioVisibility,
                value: _bioVisibility,
                onChanged: (value) => setState(() {
                  _bioVisibility = value;
                }),
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgAudioPronunciationPanel(
          prefix: 'sg-profile-audio',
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
        SgProfileSectionLabel(l10n.profilePreview),
        SgSectionCard(
          key: const Key('sg-profile-preview'),
          title: l10n.profilePreviewTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgSegmentedControl<SgShareAudience>(
                semanticLabel: l10n.profilePreview,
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
              SizedBox(height: SgTokens.space[3]),
              _previewRow(
                context,
                keyName: 'sg-profile-preview-photo',
                visible: sgFieldVisible(_photoVisibility, _audience),
                child: hasPhoto
                    ? SgAvatar(
                        name: draft.displayName.isEmpty
                            ? (_account?.username ?? '?')
                            : draft.displayName,
                        size: SgTokens.component.avatarSizes[4],
                        image: MemoryImage(_photo!),
                      )
                    : SgBidiText(draft.displayName),
              ),
              _previewRow(
                context,
                keyName: 'sg-profile-preview-name',
                visible: sgFieldVisible(_nameVisibility, _audience),
                child: SgBidiText(
                  draft.displayName.isEmpty
                      ? (_account?.username ?? '')
                      : draft.displayName,
                ),
              ),
              _previewRow(
                context,
                keyName: 'sg-profile-preview-bio',
                visible: sgFieldVisible(_bioVisibility, _audience),
                child: SgBidiText(
                  draft.bio.isEmpty ? '—' : draft.bio,
                ),
              ),
              _previewRow(
                context,
                keyName: 'sg-profile-preview-audio',
                visible:
                    _audioPath != null &&
                    sgFieldVisible(_audioVisibility, _audience),
                child: SgBidiText(l10n.cardSoundPronounce),
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-profile-save'),
          label: l10n.profileSave,
          icon: 'seal-check',
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-profile-card-link'),
          label: l10n.profileCardLink,
          icon: 'qr-code',
          onPressed: () => Navigator.of(context).pushNamed('/you/card'),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-profile-username-link'),
          label: l10n.profileUsernameLink,
          icon: 'pencil-simple',
          onPressed: _openUsername,
        ),
        // SG:STA-08 SG:STA-09 — Account and profile entries for data request and delete account.
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-profile-data-request-link'),
          label: l10n.profileRequestData,
          icon: 'seal-check',
          onPressed: () =>
              Navigator.of(context).pushNamed('/you/data-request'),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-profile-delete-account-link'),
          variant: SgTonalButtonVariant.danger,
          label: l10n.profileDeleteAccount,
          icon: 'user-circle',
          onPressed: () => Navigator.of(context).pushNamed('/you/delete'),
        ),
      ],
    );
  }

  Widget _previewRow(
    BuildContext context, {
    required String keyName,
    required bool visible,
    required Widget child,
  }) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    return Padding(
      key: Key(keyName),
      padding: EdgeInsets.only(bottom: SgTokens.space[2]),
      child: visible
          ? child
          : SgBidiText(
              l10n.profilePreviewHidden,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: sg.text2,
              ),
            ),
    );
  }
}
