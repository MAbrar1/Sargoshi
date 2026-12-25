// @summary Widget tests for status picker sheet SCR-201 and status chip CMP-34: presets, emoji, text, expiry, audience, clear, errors, RTL Urdu at 200 percent text, semantics and tap response under 100 ms.
// SG:SCR-201 — status picker bottom sheet.
// SG:EXP-06 — manual status with emoji, text, optional end time and audience.
// SG:STA-01 — quick focus-profile presets.
// SG:STA-10 — status and end time.
// SG:CMP-34 — status chip inline and picker variants.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/features/profile/presentation/status_picker_sheet.dart';
import 'package:sargoshi/shared/sg_status_chip.dart';

import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

const int _now = 1700000000000;
int _fixedNow() => _now;

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

class _StatusHost extends StatelessWidget {
  const _StatusHost({required this.nowMs, required this.onResult});

  final int Function() nowMs;
  final void Function(SgStatus?) onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            key: const Key('open-status'),
            onPressed: () async {
              onResult(await showSgStatusPicker(context, nowMs: nowMs));
            },
            child: const Text('Open status'),
          ),
        ),
      ),
    );
  }
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-status')));
  await tester.pumpAndSettle();
}

Future<void> _tapSheet(WidgetTester tester, Finder finder) async {
  final page = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(Scrollable),
  );
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, 280));
    await tester.pumpAndSettle();
  }
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-201 status picker', () {
    testWidgets('preset saves focus status with expiry and clear removes it', (
      tester,
    ) async {
      final account = testIdentity();
      final store = FakeIdentityStore(account: account);
      SgStatus? result;
      await tester.pumpWidget(
        sgProfileTestApp(
          home: _StatusHost(
            nowMs: _fixedNow,
            onResult: (value) => result = value,
          ),
          account: account,
          store: store,
        ),
      );
      await tester.pumpAndSettle();
      await _openSheet(tester);

      expect(find.byKey(const Key('sg-status-sheet')), findsOneWidget);
      expect(find.byKey(const Key('sg-status-empty')), findsOneWidget);
      expect(sgProfileText('No status set.'), findsOneWidget);

      await _tapSheet(tester, find.byKey(const Key('sg-status-preset-work')));
      expect(
        tester
            .widget<TextField>(_field(const Key('sg-status-text-field')))
            .controller!
            .text,
        'Work',
      );
      await _tapSheet(tester, find.byKey(const Key('sg-status-save')));

      expect(find.byKey(const Key('sg-status-sheet')), findsNothing);
      expect(store.saveStatusCalls, 1);
      expect(result?.text, 'Work');
      expect(result?.emoji, '💼');
      expect(result?.source, SgStatusSource.focus);
      expect(result?.presetId, 'work');
      expect(result?.audience, SgStatusAudience.contacts);
      expect(result?.endAtMs, _now + 4 * 60 * 60 * 1000);
      expect(store.savedStatus?.text, 'Work');

      await tester.pumpWidget(
        sgProfileTestApp(
          home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
          account: account,
          store: store,
          status: store.savedStatus,
        ),
      );
      await tester.pumpAndSettle();
      await _openSheet(tester);
      expect(find.byKey(const Key('sg-status-current')), findsOneWidget);
      expect(find.byKey(const Key('sg-status-clear')), findsOneWidget);
      await _tapSheet(tester, find.byKey(const Key('sg-status-clear')));
      expect(store.clearStatusCalls, 1);
      expect(store.status, isNull);
      expect(find.byKey(const Key('sg-status-sheet')), findsNothing);
    });

    testWidgets('manual emoji, text, duration and audience are saved', (
      tester,
    ) async {
      final account = testIdentity();
      final store = FakeIdentityStore(account: account);
      SgStatus? result;
      await tester.pumpWidget(
        sgProfileTestApp(
          home: _StatusHost(
            nowMs: _fixedNow,
            onResult: (value) => result = value,
          ),
          account: account,
          store: store,
        ),
      );
      await tester.pumpAndSettle();
      await _openSheet(tester);

      await _tapSheet(tester, find.byKey(const Key('sg-status-emoji-4')));
      await tester.enterText(
        _field(const Key('sg-status-text-field')),
        'In prayers',
      );
      await tester.pump();
      await _tapSheet(tester, find.byKey(const Key('sg-status-duration-1h')));
      await _tapSheet(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-status-audience')),
          matching: find.text('Everyone'),
        ),
      );
      await _tapSheet(tester, find.byKey(const Key('sg-status-save')));

      expect(store.saveStatusCalls, 1);
      expect(result?.text, 'In prayers');
      expect(result?.emoji, '🙏');
      expect(result?.source, SgStatusSource.manual);
      expect(result?.presetId, isNull);
      expect(result?.audience, SgStatusAudience.everyone);
      expect(result?.endAtMs, _now + 60 * 60 * 1000);
    });

    testWidgets(
      'empty content is rejected and save or clear errors show a notice',
      (tester) async {
        final account = testIdentity();
        final store = FakeIdentityStore(account: account);
        await tester.pumpWidget(
          sgProfileTestApp(
            home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
            account: account,
            store: store,
          ),
        );
        await tester.pumpAndSettle();
        await _openSheet(tester);
        await _tapSheet(tester, find.byKey(const Key('sg-status-save')));
        expect(sgProfileText('Write a short status first.'), findsOneWidget);
        expect(store.saveStatusCalls, 0);

        store.saveStatusError = const SgIdentityException(
          SgIdentityErrorKind.server,
        );
        await _tapSheet(tester, find.byKey(const Key('sg-status-preset-away')));
        await _tapSheet(tester, find.byKey(const Key('sg-status-save')));
        expect(find.byKey(const Key('sg-status-notice')), findsOneWidget);
        expect(find.byKey(const Key('sg-status-sheet')), findsOneWidget);
        expect(store.saveStatusCalls, 1);
      },
    );

    testWidgets('clear error keeps the sheet open with a notice', (
      tester,
    ) async {
      final account = testIdentity();
      final existing = SgStatus(
        text: 'Busy',
        emoji: '💼',
        endAtMs: _now + 3600000,
        setAtMs: _now,
        updatedAtMs: _now,
      );
      final store = FakeIdentityStore(account: account, status: existing)
        ..clearStatusError = const SgIdentityException(
          SgIdentityErrorKind.server,
        );
      await tester.pumpWidget(
        sgProfileTestApp(
          home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
          account: account,
          store: store,
          status: existing,
        ),
      );
      await tester.pumpAndSettle();
      await _openSheet(tester);
      expect(find.byKey(const Key('sg-status-current')), findsOneWidget);
      await _tapSheet(tester, find.byKey(const Key('sg-status-clear')));
      expect(find.byKey(const Key('sg-status-notice')), findsOneWidget);
      expect(find.byKey(const Key('sg-status-sheet')), findsOneWidget);
      expect(store.clearStatusCalls, 1);
    });

    testWidgets('loading, error, offline and permission states', (
      tester,
    ) async {
      final account = testIdentity();
      final gate = Completer<void>();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
          account: account,
          store: FakeIdentityStore(account: account),
          statusGate: gate,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-status')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('sg-status-loading')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-status-empty')), findsOneWidget);

      for (final entry in <SgIdentityErrorKind, String>{
        SgIdentityErrorKind.offline: 'sg-status-offline',
        SgIdentityErrorKind.permissionDenied: 'sg-status-permission',
        SgIdentityErrorKind.server: 'sg-status-error',
      }.entries) {
        await tester.pumpWidget(
          sgProfileTestApp(
            home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
            account: account,
            store: FakeIdentityStore(account: account),
            statusError: SgIdentityException(entry.key),
          ),
        );
        await tester.pumpAndSettle();
        await _openSheet(tester);
        expect(find.byKey(Key(entry.value)), findsOneWidget);
        expect(find.byKey(const Key('sg-status-retry')), findsOneWidget);
      }
    });

    testWidgets(
      'RTL Urdu at 200 percent text, semantics and tap response under 100 ms',
      (tester) async {
        final account = testIdentity();
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          sgProfileTestApp(
            home: _StatusHost(nowMs: _fixedNow, onResult: (_) {}),
            account: account,
            store: FakeIdentityStore(account: account),
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
          ),
        );
        await tester.pumpAndSettle();
        await _openSheet(tester);
        final element = tester.element(
          find.byKey(const Key('sg-status-sheet')),
        );
        expect(Directionality.of(element), TextDirection.rtl);
        expect(sgProfileText('اسٹیٹس'), findsWidgets);
        expect(tester.takeException(), isNull);

        final preset = find.byKey(const Key('sg-status-preset-work'));
        await tester.ensureVisible(preset);
        await tester.pump();
        final watch = Stopwatch()..start();
        await tester.tap(preset);
        await tester.pump();
        watch.stop();
        debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
        expect(watch.elapsedMilliseconds, lessThan(100));
        handle.dispose();
      },
    );
  });

  group('CMP-34 status chip', () {
    testWidgets('renders text, emoji, expiry ring, semantics and tap', (
      tester,
    ) async {
      var tapped = 0;
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgControlTestApp(
          child: Scaffold(
            body: Center(
              child: SgStatusChip(
                key: const Key('chip'),
                text: 'Work',
                emoji: '💼',
                endAtMs: _now + 60000,
                setAtMs: _now,
                nowMs: _now,
                variant: SgStatusChipVariant.picker,
                semanticLabel: 'Work status',
                onTap: () => tapped++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('💼'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-status-chip-ring')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('chip'))).height,
        greaterThanOrEqualTo(28),
      );
      expect(find.bySemanticsLabel('Work status'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chip')));
      await tester.pump();
      expect(tapped, 1);
      handle.dispose();
    });

    testWidgets('picker placeholder shows hinted label and stays RTL', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgControlTestApp(
          direction: TextDirection.rtl,
          child: const Scaffold(
            body: Center(
              child: SgStatusChip(
                key: Key('empty-chip'),
                text: '',
                variant: SgStatusChipVariant.picker,
                semanticLabel: 'Set status',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byKey(const Key('empty-chip')))),
        TextDirection.rtl,
      );
      expect(find.bySemanticsLabel('Set status'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-status-chip-ring')), findsNothing);
      handle.dispose();
    });
  });
}
