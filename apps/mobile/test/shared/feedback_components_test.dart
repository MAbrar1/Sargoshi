// @summary Widget tests for CMP-23 to CMP-32, CMP-43 and PRF-08: sheets, feedback, indicators, typed errors and error containment.
// SG:CMP-23 SG:CMP-24 SG:CMP-25 SG:CMP-26 SG:CMP-27 SG:CMP-28 SG:CMP-29 SG:CMP-30 SG:CMP-31 SG:CMP-32 SG:CMP-43 SG:PRF-08
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/errors/sg_error.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_error_boundary.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_feedback.dart';
import 'package:sargoshi/shared/sg_icon.dart';
import 'package:sargoshi/shared/sg_indicators.dart';
import 'package:sargoshi/shared/sg_pressable.dart';

import '../support/sg_test_support.dart';

void _noop() {}

void main() {
  final dusk = SgThemeData.resolve(
    themeId: 'dusk',
    accentId: 'dawn',
  ).tokenTheme;

  testWidgets(
    'CMP-23 bottom sheet shows handle, closes, and modal sheet lifts above the keyboard',
    (tester) async {
      var closed = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgBottomSheet(
              title: 'Move to Vault',
              closeLabel: 'Close',
              onClose: () => closed++,
              child: const Text('Sheet body'),
            ),
          ),
        ),
      );
      final handle = tester.getSize(
        find.byKey(const ValueKey('sg-bottom-sheet-handle')),
      );
      expect(handle.width, SgTokens.component.sheetHandleWidth);
      expect(handle.height, SgTokens.component.sheetHandleHeight);
      await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')));
      expect(closed, 1);

      await tester.pumpWidget(
        MaterialApp(
          theme: SgThemeData.resolve(
            themeId: 'dusk',
            accentId: 'dawn',
          ).themeData,
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(viewInsets: const EdgeInsets.only(bottom: 200)),
            child: app ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: SgGhostButton(
                  label: 'Open sheet',
                  onPressed: () => showSgBottomSheet<void>(
                    context,
                    builder: (sheetContext) => SgBottomSheet(
                      title: 'Move to Vault',
                      onClose: () => Navigator.of(sheetContext).pop(),
                      closeLabel: 'Close',
                      child: const Text('Sheet body'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-bottom-sheet')), findsOneWidget);
      final sheetBottom = tester
          .getBottomLeft(find.byKey(const ValueKey('sg-bottom-sheet')))
          .dy;
      expect(sheetBottom, lessThanOrEqualTo(600 - 200 + 0.5));
    },
  );

  testWidgets(
    'CMP-24 destructive dialog is max 360 wide, uses danger confirm and returns a result',
    (tester) async {
      var confirmed = 0;
      var cancelled = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgDialog(
            title: 'Delete this chat?',
            message: 'Messages in this chat will be removed from this device.',
            confirmLabel: 'Delete',
            cancelLabel: 'Cancel',
            onConfirm: () => confirmed++,
            onCancel: () => cancelled++,
          ),
        ),
      );
      final box = tester.getSize(find.byKey(const ValueKey('sg-dialog')));
      expect(box.width, lessThanOrEqualTo(SgTokens.component.dialogMaxWidth));
      final confirm = tester.widget<SgTonalButton>(
        find.byKey(const ValueKey('sg-dialog-confirm')),
      );
      expect(confirm.variant, SgTonalButtonVariant.danger);
      await tester.tap(find.byKey(const ValueKey('sg-dialog-cancel')));
      await tester.tap(find.byKey(const ValueKey('sg-dialog-confirm')));
      expect(cancelled, 1);
      expect(confirmed, 1);

      bool? result;
      await tester.pumpWidget(
        sgControlTestApp(
          child: Builder(
            builder: (context) => SgPrimaryButton(
              label: 'Delete chat',
              onPressed: () async {
                result = await showSgDialog(
                  context,
                  title: 'Delete this chat?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                  cancelLabel: 'Cancel',
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Delete chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-dialog-confirm')));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    },
  );

  testWidgets('CMP-25 snackbar lasts five seconds and Undo runs its action', (
    tester,
  ) async {
    var undone = 0;
    await tester.pumpWidget(
      sgControlTestApp(
        child: Builder(
          builder: (context) => SgPrimaryButton(
            label: 'Delete message',
            onPressed: () => showSgSnackbar(
              context,
              message: 'Message deleted',
              undoLabel: 'Undo',
              onUndo: () => undone++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Delete message'));
    await tester.pumpAndSettle();
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(
      snack.duration,
      Duration(milliseconds: SgTokens.component.snackbarDurationMs.round()),
    );
    expect(find.byKey(const ValueKey('sg-snackbar')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-snackbar-undo')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-snackbar-undo')));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.byKey(const ValueKey('sg-snackbar')), findsNothing);
  });

  testWidgets('CMP-26 banner is full width, persistent and handles 200% text', (
    tester,
  ) async {
    var actions = 0;
    await tester.pumpWidget(
      sgControlTestApp(
        child: SgBanner(
          variant: SgBannerVariant.warning,
          message: 'Backup is older than 7 days. Back up now to keep your chats safe.',
          actionLabel: 'Back up now',
          onAction: () => actions++,
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('sg-banner'))).width, 800);
    await tester.tap(find.byKey(const ValueKey('sg-banner-action')));
    expect(actions, 1);
    await tester.pump(const Duration(minutes: 10));
    expect(find.byKey(const ValueKey('sg-banner')), findsOneWidget);

    await tester.pumpWidget(
      sgControlTestApp(
        textScaler: const TextScaler.linear(2),
        child: SgBanner(
          message: 'This warning has a much longer sentence so it must wrap cleanly at two hundred percent text size.',
          actionLabel: 'See options',
          onAction: _noop,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CMP-27 alert cards cover four levels, compact and tall heights',
    (tester) async {
      for (final entry in SgAlertLevel.values) {
        await tester.pumpWidget(
          sgControlTestApp(
            child: SizedBox(
              width: 360,
              child: SgAlertCard(
                level: entry,
                title: 'Backup',
                message: 'Open Settings',
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('sg-alert-card'))).height,
          SgTokens.component.alertCardCompactHeight,
        );
      }
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgAlertCard(
              level: SgAlertLevel.warning,
              title: 'Low storage',
              message: 'Free space',
              tall: true,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-alert-card'))).height,
        SgTokens.component.alertCardTallHeight,
      );
      final edge = tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .where((box) => box.color == dusk.warning);
      expect(edge, isNotEmpty);
    },
  );

  testWidgets(
    'CMP-28 PIN pad has 52 dp keys, 12 dp gaps, scramble and no feedback sound',
    (tester) async {
      final entered = <int>[];
      var backspaces = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          textScaler: const TextScaler.linear(2),
          child: SgPinPad(
            backspaceLabel: 'Delete digit',
            onDigit: entered.add,
            onBackspace: () => backspaces++,
          ),
        ),
      );
      for (var digit = 0; digit <= 9; digit++) {
        expect(find.byKey(ValueKey('sg-pin-key-$digit')), findsOneWidget);
      }
      final one = tester.getRect(find.byKey(const ValueKey('sg-pin-key-1')));
      final two = tester.getRect(find.byKey(const ValueKey('sg-pin-key-2')));
      expect(one.width, SgTokens.component.pinKey);
      expect(one.height, SgTokens.component.pinKey);
      final horizontalGap =
          (one.left - two.left).abs() - SgTokens.component.pinKey;
      expect(horizontalGap, closeTo(SgTokens.component.pinGap, 0.01));
      final keyOne = tester.widget<SgPressable>(
        find.byKey(const ValueKey('sg-pin-key-1')),
      );
      expect(keyOne.enableFeedback, isFalse);
      await tester.tap(find.byKey(const ValueKey('sg-pin-key-7')));
      expect(entered, [7]);
      await tester.tap(find.byKey(const ValueKey('sg-pin-backspace')));
      expect(backspaces, 1);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgPinPad(
            scramble: true,
            backspaceLabel: 'Delete digit',
            onDigit: entered.add,
            onBackspace: () => backspaces++,
          ),
        ),
      );
      for (var digit = 0; digit <= 9; digit++) {
        expect(find.byKey(ValueKey('sg-pin-key-$digit')), findsOneWidget);
      }
    },
  );

  testWidgets(
    'CMP-29 stat ring shows colour, number and word and grows for 200% text',
    (tester) async {
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgStatRing(
            value: 0.72,
            label: 'Storage',
            valueLabel: '72%',
            size: SgTokens.component.statRingSmall,
            strokeWidth: SgTokens.component.statRingStrokeMin,
            semanticLabel: 'Storage 72 percent',
          ),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SgBidiText && widget.text == '72%',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SgBidiText && widget.text == 'Storage',
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-stat-ring'))).width,
        SgTokens.component.statRingSmall,
      );
      expect(find.bySemanticsLabel('Storage 72 percent'), findsOneWidget);

      await tester.pumpWidget(
        sgControlTestApp(
          textScaler: const TextScaler.linear(2),
          child: SgStatRing(
            value: 0.3,
            label: 'Readiness',
            valueLabel: '30%',
            size: SgTokens.component.statRingSmall,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-stat-ring'))).width,
        greaterThanOrEqualTo(SgTokens.component.statRingSmall),
      );
    },
  );

  testWidgets(
    'CMP-30 progress supports linear, ring and segmented determinate modes',
    (tester) async {
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 200,
            child: SgProgress(value: 0.5, semanticLabel: 'Upload progress'),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-progress-linear'))).height,
        SgTokens.component.progressThin,
      );
      expect(find.bySemanticsLabel('Upload progress'), findsOneWidget);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgProgress(
            value: 0.5,
            variant: SgProgressVariant.ring,
            thickness: SgTokens.component.progressThick,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-progress-ring'))).width,
        SgTokens.component.progressRingSize,
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 200,
            child: SgProgress(
              value: 0.75,
              variant: SgProgressVariant.segmented,
              thickness: SgTokens.component.progressThick,
            ),
          ),
        ),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('sg-progress-segmented')))
            .height,
        SgTokens.component.progressThick,
      );
    },
  );

  testWidgets(
    'CMP-31 skeleton shapes match final sizes and wait 400 ms before showing',
    (tester) async {
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(width: 360, child: SgSkeleton(animate: false)),
        ),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('sg-skeleton-list-row')))
            .height,
        SgTokens.component.skeletonListRowHeight,
      );
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 120,
            child: const SgSkeleton(
              variant: SgSkeletonVariant.gridCell,
              animate: false,
            ),
          ),
        ),
      );
      final grid = tester.getSize(
        find.byKey(const ValueKey('sg-skeleton-grid-cell')),
      );
      expect(grid.width, closeTo(grid.height, 0.01));
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: const SgSkeleton(
              variant: SgSkeletonVariant.card,
              animate: false,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-skeleton-card'))).height,
        SgTokens.component.skeletonCardHeight,
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SgDelayedSkeleton(child: Text('Skeleton ready')),
        ),
      );
      expect(find.text('Skeleton ready'), findsNothing);
      await tester.pump(
        Duration(milliseconds: SgTokens.component.skeletonDelayMs.round() - 1),
      );
      expect(find.text('Skeleton ready'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Skeleton ready'), findsOneWidget);
    },
  );

  testWidgets(
    'CMP-32 empty state uses a duotone icon, teaches and offers one action',
    (tester) async {
      var actions = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          textScaler: const TextScaler.linear(2),
          child: SizedBox(
            width: 360,
            child: SgEmptyState(
              variant: SgEmptyStateVariant.backup,
              title: 'No backup yet',
              message:
                  'Back up your chats so you can restore them on a new phone.',
              actionLabel: 'Back up now',
              onAction: () => actions++,
            ),
          ),
        ),
      );
      final icon = tester.widget<SgIcon>(find.byType(SgIcon));
      expect(icon.style, SgIconStyle.duotone);
      expect(icon.size, SgTokens.component.emptyIconDefault);
      await tester.tap(find.byKey(const ValueKey('sg-empty-action')));
      expect(actions, 1);
      expect(tester.takeException(), isNull);
    },
  );

  test('PRF-08 native, FFI and async errors map to typed results', () async {
    final native = SgErrorMapper.guard<int>(
      () => throw StateError('platform failed'),
      kind: SgErrorKind.native,
    );
    expect(native, isA<SgErr<int>>());
    expect((native as SgErr<int>).error.kind, SgErrorKind.native);
    expect(native.error.code, 'native.error');

    final ffi = await SgErrorMapper.guardAsync<int>(
      () async => throw ArgumentError('ffi failed'),
      kind: SgErrorKind.ffi,
    );
    expect(ffi, isA<SgErr<int>>());
    expect((ffi as SgErr<int>).error.kind, SgErrorKind.ffi);
    expect(ffi.error.code, 'ffi.error');

    final ok = SgErrorMapper.guard<int>(() => 7, kind: SgErrorKind.native);
    expect((ok as SgOk<int>).value, 7);
  });

  testWidgets(
    'CMP-43 and PRF-08 boundary keeps the rest alive, logs a typed error, reports and retries',
    (tester) async {
      final errors = <SgAppError>[];
      final reports = <SgAppError>[];
      final shouldThrow = ValueNotifier<bool>(true);
      addTearDown(shouldThrow.dispose);
      var retries = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgErrorBoundary(
            title: 'Something went wrong',
            message: 'Try again or report the problem.',
            retryLabel: 'Retry',
            reportLabel: 'Report',
            onError: errors.add,
            onReport: reports.add,
            onRetry: () {
              retries++;
              shouldThrow.value = false;
            },
            child: Row(
              children: [
                const Text('Rest of screen'),
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: shouldThrow,
                    builder: (context, value, _) {
                      if (value) throw StateError('broken widget');
                      return const Text('Recovered');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Rest of screen'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-card')), findsOneWidget);
      expect(errors, hasLength(1));
      expect(errors.single.kind, SgErrorKind.ui);
      expect(tester.takeException(), isStateError);

      await tester.tap(find.byKey(const ValueKey('sg-error-report')));
      await tester.pump();
      expect(reports, hasLength(1));
      expect(reports.single.kind, SgErrorKind.ui);

      await tester.tap(find.byKey(const ValueKey('sg-error-retry')));
      await tester.pumpAndSettle();
      expect(retries, 1);
      expect(find.text('Recovered'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-error-card')), findsNothing);
      expect(find.text('Rest of screen'), findsOneWidget);
    },
  );

  testWidgets('CMP-43 full screen card shows Retry and Report at 200% text', (
    tester,
  ) async {
    var retries = 0;
    var reports = 0;
    await tester.pumpWidget(
      sgControlTestApp(
        textScaler: const TextScaler.linear(2),
        child: SgErrorBoundaryCard(
          variant: SgErrorCardVariant.fullScreen,
          title: 'Something went wrong',
          message: 'This screen could not load. Your data is safe.',
          retryLabel: 'Retry',
          reportLabel: 'Report',
          onRetry: () => retries++,
          onReport: () => reports++,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('sg-error-full-screen')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('sg-error-retry')));
    await tester.tap(find.byKey(const ValueKey('sg-error-report')));
    expect(retries, 1);
    expect(reports, 1);
  });
}
