// @summary Add-friend screen at /add and /c/{token}: scan QR, paste link or type username, show safe preview before adding, friendly expired screen for old QR, clipboard banner and saved contacts.
// SG:ACC-02 — add contacts by username, QR code or invite link with safe preview before adding; no address-book upload.
// SG:ACC-14 — old contact QR shows a friendly expired screen.
// SG:GRW-03 — invite link and deep link resolve to the right profile.
// SG:STA-04 — reset link revokes old QR.
// SG:SCR-009 — add a friend screen.
// SG:ACC-11 — saved contacts keep private nicknames and notes, are searchable and sync encrypted between own devices.
// SG:STA-07 — contact nickname and private note editor.
import 'dart:async';

import 'package:flutter/services.dart';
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
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_qr.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../../security/application/sg_account_security_providers.dart';
import '../application/sg_contacts_providers.dart';

class _SgContactNotesSheet extends ConsumerStatefulWidget {
  const _SgContactNotesSheet({required this.contact});

  final SgContact contact;

  @override
  ConsumerState<_SgContactNotesSheet> createState() =>
      _SgContactNotesSheetState();
}

class _SgContactNotesSheetState extends ConsumerState<_SgContactNotesSheet> {
  late final TextEditingController _nickname = TextEditingController(
    text: widget.contact.nickname ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.contact.privateNote ?? '',
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nickname.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(SgLocalizations l10n) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(sgContactsServiceProvider)
          .updateNotes(
            username: widget.contact.username,
            nickname: _nickname.text,
            privateNote: _note.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.contactsNotesSaveError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[4],
          SgTokens.space[4],
          SgTokens.space[4],
          MediaQuery.viewInsetsOf(context).bottom + SgTokens.space[4],
        ),
        child: Column(
          key: const Key('sg-contact-notes-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgBidiText(
              l10n.contactsNotesSheetTitle,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.contactsNotesDescription,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: sg.text2),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTextField(
              key: const Key('sg-contact-nickname-field'),
              controller: _nickname,
              hintText: l10n.contactsNicknameHint,
              semanticLabel: l10n.contactsNicknameLabel,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgTextField(
              key: const Key('sg-contact-note-field'),
              controller: _note,
              hintText: l10n.contactsPrivateNoteHint,
              semanticLabel: l10n.contactsPrivateNoteLabel,
            ),
            SizedBox(height: SgTokens.space[3]),
            if (_error != null) ...<Widget>[
              SgBidiText(
                _error!,
                key: const Key('sg-contact-notes-error'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: sg.text),
              ),
              SizedBox(height: SgTokens.space[2]),
            ],
            SgPrimaryButton(
              key: const Key('sg-contact-notes-save'),
              label: l10n.contactsNotesSave,
              icon: 'seal-check',
              loading: _saving,
              onPressed: _saving ? null : () => unawaited(_save(l10n)),
            ),
          ],
        ),
      ),
    );
  }
}

class SgAddFriendScreen extends ConsumerStatefulWidget {
  const SgAddFriendScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  ConsumerState<SgAddFriendScreen> createState() => _SgAddFriendScreenState();
}

class _SgAddFriendScreenState extends ConsumerState<SgAddFriendScreen> {
  final TextEditingController _input = TextEditingController();
  final TextEditingController _search = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  List<SgContact> _contacts = const <SgContact>[];
  SgContactPreview? _preview;
  SgAddInput? _previewInput;
  String? _expired;
  String? _message;
  String? _notice;
  bool _busy = false;
  bool _clipboardFound = false;
  bool _syncingNotes = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_init()));
  }

  @override
  void dispose() {
    _input.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reloadContacts() async {
    final contacts = await ref.read(sgContactsServiceProvider).contacts();
    if (!mounted) return;
    setState(() => _contacts = contacts);
  }

  Future<void> _editNotes(SgContact contact) async {
    final l10n = SgLocalizations.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SgContactNotesSheet(contact: contact),
    );
    if (saved != true || !mounted) return;
    await _reloadContacts();
    if (!mounted) return;
    setState(() => _notice = l10n.contactsNotesSaved);
  }

  Future<void> _syncNotes() async {
    if (_syncingNotes) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _syncingNotes = true;
      _notice = null;
      _message = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final phrase = await ref.read(sgRecoveryKeyVaultProvider)?.loadPhrase();
      final sync = ref.read(sgContactNotesSyncProvider);
      if (account == null || phrase == null || phrase.trim().isEmpty) {
        if (!mounted) return;
        setState(() {
          _syncingNotes = false;
          _message = l10n.contactsNotesSyncNoKey;
        });
        return;
      }
      if (sync == null) {
        if (!mounted) return;
        setState(() {
          _syncingNotes = false;
          _message = l10n.contactsNotesSyncError;
        });
        return;
      }
      await sync.sync(accessToken: account.accessToken, phrase: phrase);
      if (!mounted) return;
      await _reloadContacts();
      if (!mounted) return;
      setState(() {
        _syncingNotes = false;
        _notice = l10n.contactsNotesSynced;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _syncingNotes = false;
        _message = l10n.contactsNotesSyncError;
      });
    }
  }

  Future<void> _init() async {
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
      _message = null;
      _expired = null;
    });
    try {
      final contacts = await ref.read(sgContactsServiceProvider).contacts();
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _status = SgProfileViewStatus.ready;
      });
      final initial = widget.initialInput?.trim() ?? '';
      if (initial.isNotEmpty) {
        _input.text = initial;
        await _lookup(initial);
      } else {
        await _checkClipboard();
      }
    } on Object {
      if (!mounted) return;
      setState(() => _status = SgProfileViewStatus.error);
    }
  }

  Future<void> _checkClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (!mounted) return;
      final parsed = sgParseAddInput(text, source: 'clipboard');
      setState(() {
        _clipboardFound = parsed != null;
        if (parsed != null && _input.text.trim().isEmpty) {
          _input.text = text;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() => _clipboardFound = false);
    }
  }

  Future<void> _lookup([String? raw]) async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final text = (raw ?? _input.text).trim();
    if (_input.text.trim() != text) _input.text = text;
    final input = sgParseAddInput(text, source: 'text');
    if (input == null) {
      setState(() {
        _message = l10n.contactsAddInvalid;
        _preview = null;
        _expired = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _notice = null;
      _expired = null;
      _preview = null;
    });
    try {
      final preview = await ref.read(sgContactsServiceProvider).preview(input);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _preview = preview;
        _previewInput = input;
      });
    } on SgContactsException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error.kind == SgContactsErrorKind.expired) {
          _expired = l10n.contactsAddExpiredTitle;
        } else if (error.kind == SgContactsErrorKind.notFound) {
          _message = l10n.contactsAddNotFound;
        } else {
          _message = l10n.contactsAddLoadError;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.contactsAddLoadError;
      });
    }
  }

  Future<void> _confirmAdd() async {
    final l10n = SgLocalizations.of(context);
    final preview = _preview;
    final input = _previewInput;
    if (preview == null || input == null || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final service = ref.read(sgContactsServiceProvider);
      await service.addFromPreview(preview, input.source);
      final contacts = await service.contacts();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _contacts = contacts;
        _preview = null;
        _previewInput = null;
        _input.clear();
        _notice = l10n.contactsAddAdded;
      });
    } on SgContactsException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.contactsAddLoadError;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.contactsAddLoadError;
      });
    }
  }

  Future<void> _remove(String username) async {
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
      setState(() => _message = l10n.contactsAddLoadError);
    }
  }

  Future<void> _scan() async {
    final l10n = SgLocalizations.of(context);
    try {
      final raw = await ref.read(sgPasskeyPlatformProvider).scanRecoveryQr();
      if (!mounted || raw == null) return;
      _input.text = raw;
      await _lookup(raw);
    } on PlatformException {
      if (!mounted) return;
      setState(() => _message = l10n.contactsAddScanPermission);
    } on Object {
      if (!mounted) return;
      setState(() => _message = l10n.contactsAddInvalid);
    }
  }

  Future<void> _paste() async {
    final l10n = SgLocalizations.of(context);
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty) {
        setState(() => _message = l10n.contactsAddInvalid);
        return;
      }
      _input.text = text;
      await _lookup(text);
    } on Object {
      if (!mounted) return;
      setState(() => _message = l10n.contactsAddInvalid);
    }
  }

  Future<void> _showMyQr() async {
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final sg = SgTheme.of(sheetContext);
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(SgTokens.space[4]),
            child: Column(
              key: const Key('sg-add-my-qr'),
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SgBidiText(
                  l10n.contactsAddShowQrTitle,
                  style: Theme.of(sheetContext).textTheme.titleMedium
                      ?.copyWith(color: sg.text),
                ),
                SizedBox(height: SgTokens.space[3]),
                SgQrCode(payload: sgAddQrPayload(account.username)),
                SizedBox(height: SgTokens.space[3]),
                SgBidiText('@${account.username}'),
                SizedBox(height: SgTokens.space[3]),
                SgTonalButton(
                  key: const Key('sg-add-my-qr-close'),
                  label: l10n.contactsAddCloseAction,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-add-scaffold'),
      title: l10n.contactsAddTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-add-state',
              status: _status,
              l10n: l10n,
              onRetry: _init,
              emptyTitle: l10n.contactsAddTitle,
              emptyBody: l10n.contactsAddInstructions,
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgBidiText(
          l10n.contactsAddInstructions,
          style: textTheme.bodyMedium?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[3]),
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-add-notice'),
            level: SgAlertLevel.info,
            title: l10n.contactsAddTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_message != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-add-error'),
            level: SgAlertLevel.warning,
            title: l10n.contactsAddTitle,
            message: _message!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_clipboardFound &&
            _preview == null &&
            _expired == null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-add-clipboard'),
            level: SgAlertLevel.info,
            title: l10n.contactsAddClipboardBanner,
            message: l10n.contactsAddInstructions,
            actionLabel: l10n.contactsAddLookupAction,
            onAction: _busy ? null : () => unawaited(_lookup()),
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_expired != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-add-expired'),
            level: SgAlertLevel.warning,
            title: _expired!,
            message: l10n.contactsAddExpiredBody,
            tall: true,
          ),
          SizedBox(height: SgTokens.space[3]),
          SgTonalButton(
            key: const Key('sg-add-expired-retry'),
            label: l10n.contactsAddLookupAction,
            icon: 'qr-code',
            onPressed: () {
              setState(() {
                _expired = null;
                _input.clear();
              });
            },
          ),
        ] else ...<Widget>[
          SgTextField(
            key: const Key('sg-add-field'),
            controller: _input,
            hintText: l10n.contactsAddFieldHint,
            semanticLabel: l10n.contactsAddFieldHint,
            enabled: !_busy,
          ),
          SizedBox(height: SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              SgPrimaryButton(
                key: const Key('sg-add-lookup'),
                label: l10n.contactsAddLookupAction,
                icon: 'magnifying-glass',
                loading: _busy,
                onPressed: _busy ? null : () => unawaited(_lookup()),
              ),
              SgTonalButton(
                key: const Key('sg-add-scan'),
                label: l10n.contactsAddScanAction,
                icon: 'qr-code',
                onPressed: _busy ? null : () => unawaited(_scan()),
              ),
              SgTonalButton(
                key: const Key('sg-add-paste'),
                label: l10n.contactsAddPasteAction,
                icon: 'link',
                onPressed: _busy ? null : () => unawaited(_paste()),
              ),
              SgTonalButton(
                key: const Key('sg-add-show-qr'),
                label: l10n.contactsAddShowQrAction,
                icon: 'users-three',
                onPressed: () => unawaited(_showMyQr()),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          if (_preview != null) ...<Widget>[
            Container(
              key: const Key('sg-add-preview'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                border: Border.all(color: sg.line),
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SgBidiText(
                    l10n.contactsAddPreviewTitle,
                    style: textTheme.titleSmall?.copyWith(color: sg.text),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  Row(
                    children: <Widget>[
                      SgIcon('user-circle', color: sg.text2),
                      SizedBox(width: SgTokens.space[2]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SgBidiText(
                              _preview!.displayName,
                              style: textTheme.titleSmall?.copyWith(
                                color: sg.text,
                              ),
                            ),
                            SgBidiText(
                              '@${_preview!.username}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: sg.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.contactsProfilePreviewNote,
                    style: textTheme.bodySmall?.copyWith(color: sg.text2),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  Wrap(
                    spacing: SgTokens.space[2],
                    runSpacing: SgTokens.space[2],
                    children: <Widget>[
                      SgPrimaryButton(
                        key: const Key('sg-add-confirm'),
                        label: l10n.contactsAddConfirmAction,
                        icon: 'seal-check',
                        loading: _busy,
                        onPressed: _busy
                            ? null
                            : () => unawaited(_confirmAdd()),
                      ),
                      SgTonalButton(
                        key: const Key('sg-add-cancel'),
                        label: l10n.contactsAddCancelAction,
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _preview = null;
                                _previewInput = null;
                              }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: SgTokens.space[3]),
          ],
        ],
        SizedBox(height: SgTokens.space[4]),
        Row(
          children: <Widget>[
            Expanded(
              child: SgBidiText(
                l10n.contactsSavedTitle,
                style: textTheme.titleSmall?.copyWith(color: sg.text),
              ),
            ),
            SgIconButton(
              key: const Key('sg-add-notes-sync'),
              icon: 'clock-counter-clockwise',
              semanticLabel: l10n.contactsNotesSyncAction,
              onPressed: _syncingNotes ? null : () => unawaited(_syncNotes()),
            ),
          ],
        ),
        SizedBox(height: SgTokens.space[2]),
        if (_contacts.isEmpty)
          SgBidiText(
            l10n.contactsSavedEmpty,
            key: const Key('sg-add-contacts-empty'),
            style: textTheme.bodyMedium?.copyWith(color: sg.text2),
          )
        else ...<Widget>[
          SgTextField(
            key: const Key('sg-add-search'),
            controller: _search,
            hintText: l10n.contactsSearchHint,
            semanticLabel: l10n.contactsSearchHint,
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          SizedBox(height: SgTokens.space[2]),
          if (sgFilterContacts(_contacts, _searchQuery).isEmpty)
            SgBidiText(
              l10n.contactsSearchEmpty,
              key: const Key('sg-add-search-empty'),
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            )
          else
            for (final contact in sgFilterContacts(_contacts, _searchQuery))
              Container(
                key: Key('sg-add-contact-${contact.username}'),
                margin: EdgeInsets.only(bottom: SgTokens.space[2]),
                padding: EdgeInsets.all(SgTokens.space[3]),
                decoration: BoxDecoration(
                  color: sg.s1,
                  border: Border.all(color: sg.line),
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['card']!,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SgBidiText(
                            contact.listLabel,
                            style: textTheme.titleSmall?.copyWith(
                              color: sg.text,
                            ),
                          ),
                          if ((contact.nickname ?? '').trim().isNotEmpty)
                            SgBidiText(
                              l10n.contactsPublicName(contact.displayName),
                              style: textTheme.bodySmall?.copyWith(
                                color: sg.text2,
                              ),
                            ),
                          SgBidiText(
                            '@${contact.username}',
                            style: textTheme.bodySmall?.copyWith(
                              color: sg.text2,
                            ),
                          ),
                          if ((contact.privateNote ?? '').trim().isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(
                                top: SgTokens.space[1],
                              ),
                              child: SgBidiText(
                                contact.privateNote!.trim(),
                                style: textTheme.bodySmall?.copyWith(
                                  color: sg.text,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SgIconButton(
                      key: Key('sg-add-notes-${contact.username}'),
                      icon: 'pencil-simple',
                      semanticLabel: l10n.contactsNotesAction,
                      onPressed: () => unawaited(_editNotes(contact)),
                    ),
                    SgIconButton(
                      key: Key('sg-add-remove-${contact.username}'),
                      icon: 'trash',
                      semanticLabel: l10n.contactsRemoveAction,
                      onPressed: () => unawaited(_remove(contact.username)),
                    ),
                  ],
                ),
              ),
        ],
      ],
    );
  }
}
