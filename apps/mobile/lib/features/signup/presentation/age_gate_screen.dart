// @summary Age gate screen SCR-005 at /signup/age: friendly day, month and year wheel picker, age band with defaults and parent route explanation, no ID upload, local save and server band upload.
// SG:SCR-005 — age gate screen at /signup/age.
// SG:ACC-21 — date-of-birth wheel picker with no ID upload, age-appropriate defaults and the parent-managed route explanation.
// SG:STC-15 — date of birth and age settings view after save.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:superwallkit_flutter/superwallkit_flutter.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../superwall_setup.dart';
import '../application/sg_signup_providers.dart';
import '../domain/sg_signup_state.dart';
import 'sg_signup_widgets.dart';

class SgAgeGateScreen extends ConsumerStatefulWidget {
  const SgAgeGateScreen({super.key, this.args, this.now});

  final SgAgeArgs? args;
  final DateTime Function()? now;

  @override
  ConsumerState<SgAgeGateScreen> createState() => _SgAgeGateScreenState();
}

class _SgAgeGateScreenState extends ConsumerState<SgAgeGateScreen> {
  SgAgeArgs? _args;
  bool _resolvedArgs = false;
  late DateTime _today;
  late int _minYear;
  late int _maxYear;
  late int _day;
  late int _month;
  late int _year;
  late final FixedExtentScrollController _dayController;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _yearController;
  SgSignupViewStatus _status = SgSignupViewStatus.ready;
  String? _errorMessage;
  SgAgeProfile? _savedProfile;

  @override
  void initState() {
    super.initState();
    final now = widget.now?.call() ?? DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _minYear = _today.year - 100;
    _maxYear = _today.year;
    final initialYear = _today.year - 16;
    _year = initialYear.clamp(_minYear, _maxYear);
    _month = _today.month;
    _day = _today.day;
    _dayController = FixedExtentScrollController(initialItem: _day - 1);
    _monthController = FixedExtentScrollController(initialItem: _month - 1);
    _yearController = FixedExtentScrollController(
      initialItem: _year - _minYear,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedArgs) return;
    _resolvedArgs = true;
    _args = widget.args ?? ModalRoute.of(context)?.settings.arguments as SgAgeArgs?;
    if (_args == null) {
      _status = SgSignupViewStatus.error;
      _errorMessage = SgLocalizations.of(context).signupErrorAge;
    }
  }

  @override
  void dispose() {
    _dayController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  DateTime get _selectedDate {
    final day = math.min(_day, _daysInMonth(_year, _month));
    return DateTime(_year, _month, day);
  }

  String _monthName(SgLocalizations l10n, int month) => switch (month) {
    1 => l10n.signupMonth1,
    2 => l10n.signupMonth2,
    3 => l10n.signupMonth3,
    4 => l10n.signupMonth4,
    5 => l10n.signupMonth5,
    6 => l10n.signupMonth6,
    7 => l10n.signupMonth7,
    8 => l10n.signupMonth8,
    9 => l10n.signupMonth9,
    10 => l10n.signupMonth10,
    11 => l10n.signupMonth11,
    _ => l10n.signupMonth12,
  };

  String _bandLabel(SgLocalizations l10n, SgAgeBand band) => switch (band) {
    SgAgeBand.under13 => l10n.signupAgeBandUnder13,
    SgAgeBand.age13to15 => l10n.signupAgeBand13to15,
    SgAgeBand.age16over => l10n.signupAgeBand16over,
  };

  String _defaultsMessage(SgLocalizations l10n, SgAgeBand band) =>
      switch (band) {
        SgAgeBand.under13 => l10n.signupAgeDefaultsUnder13,
        SgAgeBand.age13to15 => l10n.signupAgeDefaults13to15,
        SgAgeBand.age16over => l10n.signupAgeDefaults16over,
      };

  Future<void> _save() async {
    final l10n = SgLocalizations.of(context);
    final args = _args;
    if (args == null) return;
    final dob = _selectedDate;
    final band = sgAgeBandFor(dob, _today);
    final api = ref.read(sgSignupApiProvider);
    final store = ref.read(sgSignupStoreProvider);
    setState(() {
      _status = SgSignupViewStatus.loading;
      _errorMessage = null;
    });
    try {
      await api.setAgeBand(accessToken: args.account.accessToken, band: band);
      final profile = SgAgeProfile(
        dateOfBirth: sgIsoDate(dob),
        ageBand: band,
        overrides: sgAgeDefaultOverrides(band),
        setAtMs: _today.millisecondsSinceEpoch,
      );
      if (store == null) throw StateError('No local store');
      await store.saveAgeProfile(profile);
      if (superwallReady.value) {
        unawaited(_recordOnboardingCompleted());
      }
      if (!mounted) return;
      setState(() {
        _status = SgSignupViewStatus.ready;
        _savedProfile = profile;
      });
    } on SgSignupException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgSignupStatusFor(error);
        _errorMessage = switch (error.kind) {
          SgSignupErrorKind.ageBandLocked => l10n.signupAgeLocked,
          SgSignupErrorKind.invalidAgeBand => l10n.signupInvalidAgeBand,
          _ => sgSignupMessageFor(error, l10n, fallback: l10n.signupErrorAge),
        };
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _status = SgSignupViewStatus.error;
        _errorMessage = l10n.signupErrorAge;
      });
    }
  }

  Future<void> _recordOnboardingCompleted() async {
    try {
      final result = await Superwall.shared.getPresentationResult('app_metric_onboarding_completed');
      if (result is PlacementNotFoundPresentationResult) {
        await Superwall.shared.registerPlacement('app_metric_onboarding_completed');
      }
    } catch (_) {
      // Analytics must not affect the completed onboarding action.
    }
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String semanticLabel,
    required String Function(int index) label,
    required ValueChanged<int> onChanged,
    required Color color,
    required TextStyle? style,
  }) {
    return Expanded(
      child: Semantics(
        label: semanticLabel,
        container: true,
        child: SizedBox(
          height: SgTokens.space[10],
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: SgTokens.space[7],
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: count,
              builder: (context, index) => Center(
                child: SgBidiText(
                  label(index),
                  style: style?.copyWith(color: color),
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final theme = Theme.of(context);
    final saved = _savedProfile;
    if (saved != null) {
      final date = sgParseIsoDate(saved.dateOfBirth) ?? _selectedDate;
      return SgSignupScaffold(
        scaffoldKey: const Key('sg-age-scaffold'),
        title: l10n.signupAgeTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                l10n.signupAgeSaved,
                key: const Key('sg-signup-age-saved'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: sg.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgAlertCard(
              key: const Key('sg-stc15-age-profile'),
              level: SgAlertLevel.info,
              title: l10n.stc15Label,
              message: l10n.signupAgeProfileRow(
                '${date.day} ${_monthName(l10n, date.month)} ${date.year}',
                _bandLabel(l10n, saved.ageBand),
              ),
              tall: true,
            ),
            SizedBox(height: SgTokens.space[4]),
            SgPrimaryButton(
              key: const Key('sg-signup-age-done'),
              label: l10n.signupAgeDone,
              icon: 'seal-check',
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          ],
        ),
      );
    }
    if (_status != SgSignupViewStatus.ready) {
      return SgSignupScaffold(
        scaffoldKey: const Key('sg-age-scaffold'),
        title: l10n.signupAgeTitle,
        child: SgSignupStatePanel(
          status: _status,
          message: _errorMessage ?? '',
          onRetry: () => unawaited(
            _args == null ? Navigator.maybePop(context) : _save(),
          ),
        ),
      );
    }
    final dob = _selectedDate;
    final band = sgAgeBandFor(dob, _today);
    final bandLabel = _bandLabel(l10n, band);
    final monthName = _monthName(l10n, _month);
    final pickerStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return SgSignupScaffold(
      scaffoldKey: const Key('sg-age-scaffold'),
      title: l10n.signupAgeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgBidiText(
            l10n.signupAgeBody,
            style: theme.textTheme.bodyMedium?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.signupAgeNoId,
            style: theme.textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[4]),
          DecoratedBox(
            decoration: BoxDecoration(
              color: sg.s1,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
              child: Row(
                key: const Key('sg-signup-age-wheels'),
                children: <Widget>[
                  _wheel(
                    controller: _dayController,
                    count: 31,
                    semanticLabel: l10n.signupAgePickerDay,
                    label: (index) => '${index + 1}',
                    onChanged: (index) => setState(() => _day = index + 1),
                    color: sg.text,
                    style: pickerStyle,
                  ),
                  _wheel(
                    controller: _monthController,
                    count: 12,
                    semanticLabel: l10n.signupAgePickerMonth,
                    label: (index) => _monthName(l10n, index + 1),
                    onChanged: (index) => setState(() => _month = index + 1),
                    color: sg.text,
                    style: pickerStyle,
                  ),
                  _wheel(
                    controller: _yearController,
                    count: _maxYear - _minYear + 1,
                    semanticLabel: l10n.signupAgePickerYear,
                    label: (index) => '${_minYear + index}',
                    onChanged: (index) =>
                        setState(() => _year = _minYear + index),
                    color: sg.text,
                    style: pickerStyle,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(
            l10n.signupAgeSelected(dob.day, monthName, dob.year),
            key: const Key('sg-signup-age-selected'),
            style: theme.textTheme.titleSmall?.copyWith(
              color: sg.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-signup-age-defaults'),
            level: SgAlertLevel.info,
            title: l10n.signupAgeDefaultsTitle(bandLabel),
            message: _defaultsMessage(l10n, band),
            tall: true,
          ),
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-signup-age-parent'),
            level: SgAlertLevel.notice,
            title: l10n.signupParentRouteTitle,
            message: l10n.signupParentRouteBody,
            tall: true,
          ),
          SizedBox(height: SgTokens.space[4]),
          SgPrimaryButton(
            key: const Key('sg-signup-age-save'),
            label: l10n.signupAgeSaveButton,
            icon: 'seal-check',
            onPressed: () => unawaited(_save()),
          ),
        ],
      ),
    );
  }
}
