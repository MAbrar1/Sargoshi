// @summary Recovery key screen SCR-008 at /you/recovery: show the 24-word key, print or save the Recovery Kit, run the word quiz and set STC-05 recovery-key sign-in.
// SG:SCR-008 — recovery key show, print kit and quiz at /you/recovery.
// SG:ACC-13 — recovery key display, QR kit, word quiz and sign-in preference.
// SG:STC-05 — Sign in with recovery key Allow or Disallow, default Allow, scope G.
import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_security.dart';
import '../../../data/sg_identity_store.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_security_providers.dart';

class SgRecoveryKeyScreen extends ConsumerStatefulWidget {
  const SgRecoveryKeyScreen({
    super.key,
    this.nowMs,
    this.random,
    this.quizIndices,
    this.captureKit,
  });

  final int Function()? nowMs;
  final Random? random;
  final List<int>? quizIndices;
  final Future<Uint8List?> Function(GlobalKey key)? captureKit;

  @override
  ConsumerState<SgRecoveryKeyScreen> createState() =>
      _SgRecoveryKeyScreenState();
}

class _SgRecoveryKeyScreenState extends ConsumerState<SgRecoveryKeyScreen> {
  final GlobalKey _kitKey = GlobalKey();
  final Map<int, TextEditingController> _quizControllers =
      <int, TextEditingController>{};
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  SgRecoveryState _recovery = const SgRecoveryState();
  List<String> _words = const <String>[];
  List<int>? _quizPositions;
  final Map<int, String> _answers = <int, String>{};
  bool _busy = false;
  bool _quizFailed = false;
  bool _offline = false;
  bool _permission = false;
  bool _failed = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    for (final controller in _quizControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
      _offline = false;
      _permission = false;
      _failed = false;
    });
    try {
      ref.invalidate(sgLocalAccountProvider);
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _account = null;
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      final service = ref.read(sgRecoveryKeyServiceProvider);
      final vault = ref.read(sgRecoveryKeyVaultProvider);
      final saved = await vault?.loadPhrase();
      List<String> words;
      if (saved != null && saved.trim().isNotEmpty) {
        words = saved
            .trim()
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .toList(growable: false);
      } else {
        words = await service.generateWords();
        if (vault != null && words.isNotEmpty) {
          await vault.savePhrase(words.join(' '), nowMs: _now());
        }
      }
      final recovery = await ref
          .read(sgAccountSecurityStoreProvider)
          .loadRecovery();
      if (!mounted) return;
      setState(() {
        _account = account;
        _words = words;
        _recovery = recovery;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = sgProfileStatusForError(error));
    }
  }

  Future<Uint8List?> _captureKit() async {
    final custom = widget.captureKit;
    if (custom != null) return custom(_kitKey);
    final boundary =
        _kitKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  Future<void> _exportKit({required bool print}) async {
    if (_busy || _words.isEmpty || _account == null) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
      _offline = false;
      _permission = false;
      _failed = false;
    });
    try {
      final service = ref.read(sgRecoveryKeyServiceProvider);
      final verifier = await service.verifierForPhrase(_words.join(' '));
      await ref
          .read(sgRecoverySignInApiProvider)
          .registerKey(accessToken: _account!.accessToken, verifier: verifier);
      final png = await _captureKit();
      if (png == null) throw StateError('Recovery Kit capture failed');
      final platform = ref.read(sgIdentityPlatformProvider);
      final ok = print
          ? await platform.printShareImage(png, l10n.recoveryKitTitle)
          : (await platform.saveShareImage(png, 'sargoshi-recovery-kit.png')) !=
                null;
      if (!ok) throw StateError('Recovery Kit export failed');
      final next = _recovery.copyWith(kitSavedAtMs: _now());
      await ref.read(sgAccountSecurityStoreProvider).saveRecovery(next);
      if (!mounted) return;
      setState(() {
        _recovery = next;
        _busy = false;
        _notice = print ? l10n.recoveryKitPrinted : l10n.recoveryKitSaved;
      });
    } on SgRecoveryAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        switch (error.kind) {
          case SgRecoveryAuthErrorKind.offline:
            _offline = true;
          case SgRecoveryAuthErrorKind.permissionDenied ||
              SgRecoveryAuthErrorKind.invalidKey ||
              SgRecoveryAuthErrorKind.invalidIdentifier:
            _permission = true;
          case SgRecoveryAuthErrorKind.rateLimited:
            _notice = error.retryAfterSeconds == null
                ? l10n.recoveryError
                : l10n.reglockRateLimited('${error.retryAfterSeconds}');
          case SgRecoveryAuthErrorKind.server ||
              SgRecoveryAuthErrorKind.invalidResponse:
            _failed = true;
        }
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error.code.contains('permission')) {
          _permission = true;
        } else {
          _failed = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  void _startQuiz() {
    final positions =
        widget.quizIndices ??
        ref
            .read(sgRecoveryKeyServiceProvider)
            .quizPositions(widget.random ?? Random.secure());
    for (final controller in _quizControllers.values) {
      controller.dispose();
    }
    _quizControllers.clear();
    _answers.clear();
    for (final position in positions) {
      _quizControllers[position] = TextEditingController();
    }
    setState(() {
      _quizPositions = positions;
      _quizFailed = false;
      _notice = null;
    });
  }

  Future<void> _submitQuiz() async {
    final positions = _quizPositions;
    if (positions == null) return;
    final service = ref.read(sgRecoveryKeyServiceProvider);
    final matches = service.quizMatches(positions, _words, _answers);
    if (!matches) {
      setState(() => _quizFailed = true);
      return;
    }
    final next = _recovery.copyWith(quizPassedAtMs: _now());
    await ref.read(sgAccountSecurityStoreProvider).saveRecovery(next);
    if (!mounted) return;
    setState(() {
      _recovery = next;
      _quizFailed = false;
      _quizPositions = null;
      _notice = SgLocalizations.of(context).recoveryQuizPassed;
    });
  }

  Future<void> _setSignInAllowed(bool allowed) async {
    final next = _recovery.copyWith(signInAllowed: allowed);
    await ref.read(sgAccountSecurityStoreProvider).saveRecovery(next);
    if (!mounted) return;
    setState(() => _recovery = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-recovery-scaffold'),
      title: l10n.recoveryTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-recovery-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.recoveryEmptyTitle,
              emptyBody: l10n.recoveryEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () async {
                await Navigator.of(context).pushNamed('/signup');
                if (mounted) await _load();
              },
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final service = ref.read(sgRecoveryKeyServiceProvider);
    final qr = service.kitQrPayload(_words);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(
          key: const Key('sg-recovery-warning'),
          level: SgAlertLevel.warning,
          title: l10n.recoveryWarningTitle,
          message: l10n.recoveryWarningBody,
          tall: true,
        ),
        SizedBox(height: SgTokens.space[3]),
        RepaintBoundary(
          key: _kitKey,
          child: Container(
            key: const Key('sg-recovery-kit'),
            padding: EdgeInsets.all(SgTokens.space[4]),
            decoration: BoxDecoration(
              color: sg.s1,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SgBidiText(
                  l10n.recoveryKitTitle,
                  style: textTheme.titleMedium?.copyWith(color: sg.text),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  l10n.recoveryKitNote,
                  style: textTheme.bodySmall?.copyWith(color: sg.text2),
                ),
                SizedBox(height: SgTokens.space[3]),
                Center(
                  child: Container(
                    color: sg.bg,
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    child: CustomPaint(
                      key: const Key('sg-recovery-qr'),
                      size: const Size(132, 132),
                      painter: _SgQrPainter(
                        qr,
                        moduleColor: sg.text,
                        background: sg.bg,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: SgTokens.space[3]),
                Wrap(
                  spacing: SgTokens.space[2],
                  runSpacing: SgTokens.space[2],
                  children: <Widget>[
                    for (var i = 0; i < _words.length; i++)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: SgTokens.space[2],
                          vertical: SgTokens.space[1],
                        ),
                        decoration: BoxDecoration(
                          color: sg.s2,
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['chip'] ?? SgTokens.radius['card']!,
                          ),
                        ),
                        child: SgBidiText(
                          '${i + 1}. ${_words[i]}',
                          key: Key('sg-recovery-word-$i'),
                          style: textTheme.bodyMedium?.copyWith(color: sg.text),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: SgTokens.space[3]),
        Row(
          children: <Widget>[
            Expanded(
              child: SgTonalButton(
                key: const Key('sg-recovery-save'),
                label: l10n.recoverySaveKit,
                icon: 'download-simple',
                onPressed: _busy
                    ? null
                    : () => unawaited(_exportKit(print: false)),
              ),
            ),
            SizedBox(width: SgTokens.space[2]),
            Expanded(
              child: SgTonalButton(
                key: const Key('sg-recovery-print'),
                label: l10n.recoveryPrintKit,
                icon: 'file-text',
                onPressed: _busy
                    ? null
                    : () => unawaited(_exportKit(print: true)),
              ),
            ),
          ],
        ),
        if (_notice != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('sg-recovery-notice'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                border: Border.all(color: sg.line),
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              ),
              child: SgBidiText(
                _notice!,
                style: textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
          ),
        ],
        if (_offline) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-recovery-offline'),
            level: SgAlertLevel.warning,
            title: l10n.reglockOfflineTitle,
            message: l10n.recoveryOffline,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_exportKit(print: false)),
          ),
        ],
        if (_permission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-recovery-permission'),
            level: SgAlertLevel.warning,
            title: l10n.reglockPermissionTitle,
            message: l10n.recoveryPermissionDenied,
          ),
        ],
        if (_failed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-recovery-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.recoveryError,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_exportKit(print: false)),
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-recovery-quiz-card'),
          title: l10n.recoveryQuizTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgBidiText(
                l10n.recoveryQuizBody,
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              SizedBox(height: SgTokens.space[2]),
              if (_quizPositions == null) ...<Widget>[
                SgTonalButton(
                  key: const Key('sg-recovery-quiz-start'),
                  label: l10n.recoveryQuizStart,
                  icon: 'list-checks',
                  onPressed: _startQuiz,
                ),
                if (_recovery.quizPassedAtMs != null) ...<Widget>[
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.recoveryQuizDone,
                    key: const Key('sg-recovery-quiz-done'),
                    style: textTheme.bodySmall?.copyWith(color: sg.text2),
                  ),
                ],
              ] else ...<Widget>[
                for (var i = 0; i < _quizPositions!.length; i++) ...<Widget>[
                  SgTextField(
                    key: Key('sg-recovery-quiz-$i'),
                    controller: _quizControllers[_quizPositions![i]],
                    hintText: l10n.recoveryQuizPrompt(
                      '${_quizPositions![i] + 1}',
                    ),
                    semanticLabel: l10n.recoveryQuizPrompt(
                      '${_quizPositions![i] + 1}',
                    ),
                    enabled: !_busy,
                    onChanged: (value) {
                      _answers[_quizPositions![i]] = value;
                      if (_quizFailed) setState(() => _quizFailed = false);
                    },
                  ),
                  SizedBox(height: SgTokens.space[2]),
                ],
                if (_quizFailed) ...<Widget>[
                  SgBidiText(
                    l10n.recoveryQuizWrong,
                    key: const Key('sg-recovery-quiz-error'),
                    style: textTheme.bodyMedium?.copyWith(color: sg.danger),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                ],
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SgPrimaryButton(
                        key: const Key('sg-recovery-quiz-submit'),
                        label: l10n.recoveryQuizSubmit,
                        onPressed: () => unawaited(_submitQuiz()),
                      ),
                    ),
                    SizedBox(width: SgTokens.space[2]),
                    Expanded(
                      child: SgTonalButton(
                        key: const Key('sg-recovery-quiz-cancel'),
                        label: l10n.reglockCancel,
                        onPressed: () => setState(() => _quizPositions = null),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-recovery-signin-setting'),
          title: l10n.recoverySignInSetting,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SgBidiText(
                l10n.recoverySignInSettingBody,
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              SizedBox(height: SgTokens.space[2]),
              Wrap(
                spacing: SgTokens.space[2],
                children: <Widget>[
                  SgChip(
                    key: const Key('sg-recovery-signin-allow'),
                    label: l10n.recoverySignInAllow,
                    selected: _recovery.signInAllowed,
                    onSelected: (_) => unawaited(_setSignInAllowed(true)),
                  ),
                  SgChip(
                    key: const Key('sg-recovery-signin-disallow'),
                    label: l10n.recoverySignInDisallow,
                    selected: !_recovery.signInAllowed,
                    onSelected: (_) => unawaited(_setSignInAllowed(false)),
                  ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgTonalButton(
                key: const Key('sg-recovery-signin-open'),
                label: l10n.recoverySignInAction,
                icon: 'arrow-bend-up-right',
                onPressed: () =>
                    Navigator.of(context).pushNamed('/signin/recovery'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SgQrPainter extends CustomPainter {
  _SgQrPainter(
    this.payload, {
    required this.moduleColor,
    required this.background,
  });

  final String payload;
  final Color moduleColor;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final code = QrCode(
      payload: QrPayload.fromString(payload),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    );
    final image = QrImage(code);
    final modules = image.moduleCount;
    final cell = size.width / modules;
    final paint = Paint()..color = moduleColor;
    for (var row = 0; row < modules; row++) {
      for (var col = 0; col < modules; col++) {
        if (image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell + 0.2, cell + 0.2),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SgQrPainter oldDelegate) =>
      oldDelegate.payload != payload ||
      oldDelegate.moduleColor != moduleColor ||
      oldDelegate.background != background;
}
