// @summary Golden tests for CMP-23 to CMP-32, CMP-43 and PRF-08 in Dusk, Parchment, AMOLED and High-contrast Dark, RTL in Dusk and 200% text.
// SG:CMP-23 SG:CMP-24 SG:CMP-25 SG:CMP-26 SG:CMP-27 SG:CMP-28 SG:CMP-29 SG:CMP-30 SG:CMP-31 SG:CMP-32 SG:CMP-43 SG:PRF-08
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_error_boundary.dart';
import 'package:sargoshi/shared/sg_feedback.dart';
import 'package:sargoshi/shared/sg_indicators.dart';

const _themes = ['dusk', 'parchment', 'amoled', 'hc-dark'];
const _components = [
  'bottom_sheet',
  'dialog',
  'snackbar',
  'banner',
  'alert_card',
  'pin_pad',
  'stat_ring',
  'progress',
  'skeleton',
  'empty_state',
  'error_card',
  'error_full_screen',
];

void _noop() {}

String _t(bool rtl, String en, String ur) => rtl ? ur : en;

Widget _gap(double size) => SizedBox(height: size);

Widget _demo(String name, {required bool rtl}) {
  switch (name) {
    case 'bottom_sheet':
      return SgBottomSheet(
        title: _t(rtl, 'Move to Vault', 'والٹ میں منتقل کریں'),
        closeLabel: _t(rtl, 'Close', 'بند کریں'),
        onClose: _noop,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _t(
                rtl,
                'Choose a private folder for this chat.',
                'اس چیٹ کے لیے ایک نجی فولڈر منتخب کریں۔',
              ),
            ),
            _gap(SgTokens.space[3]),
            SgPrimaryButton(
              label: _t(rtl, 'Move', 'منتقل کریں'),
              onPressed: _noop,
            ),
          ],
        ),
      );
    case 'dialog':
      return SizedBox(
        width: 360,
        child: SgDialog(
          title: _t(rtl, 'Delete this chat?', 'یہ چیٹ حذف کریں؟'),
          message: _t(
            rtl,
            'Messages in this chat will be removed from this device.',
            'اس چیٹ کے پیغامات اس ڈیوائس سے حذف ہو جائیں گے۔',
          ),
          confirmLabel: _t(rtl, 'Delete', 'حذف کریں'),
          cancelLabel: _t(rtl, 'Cancel', 'منسوخ کریں'),
          onConfirm: _noop,
          onCancel: _noop,
        ),
      );
    case 'snackbar':
      return SgSnackbar(
        message: _t(rtl, 'Message deleted', 'پیغام حذف ہو گیا'),
        undoLabel: _t(rtl, 'Undo', 'واپس لائیں'),
        onUndo: _noop,
      );
    case 'banner':
      return SgBanner(
        variant: SgBannerVariant.warning,
        message: _t(
          rtl,
          'Backup is older than 7 days. Back up now to keep your chats safe.',
          'بیک اپ 7 دن سے پرانا ہے۔ اپنی چیٹس محفوظ رکھنے کے لیے اب بیک اپ کریں۔',
        ),
        actionLabel: _t(rtl, 'Back up now', 'اب بیک اپ کریں'),
        onAction: _noop,
      );
    case 'alert_card':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgAlertCard(
            level: SgAlertLevel.info,
            title: _t(rtl, 'New device linked', 'نیا ڈیوائس منسلک'),
            message: _t(rtl, 'Review devices', 'ڈیوائسز دیکھیں'),
          ),
          _gap(SgTokens.space[1]),
          SgAlertCard(
            level: SgAlertLevel.notice,
            title: _t(rtl, 'Backup reminder', 'بیک اپ یاد دہانی'),
            message: _t(rtl, 'Back up now', 'اب بیک اپ کریں'),
          ),
          _gap(SgTokens.space[1]),
          SgAlertCard(
            level: SgAlertLevel.warning,
            title: _t(rtl, 'Low storage', 'کم اسٹوریج'),
            message: _t(rtl, 'Free space', 'جگہ خالی کریں'),
          ),
          _gap(SgTokens.space[1]),
          SgAlertCard(
            level: SgAlertLevel.critical,
            title: _t(rtl, 'Wrong PIN', 'غلط پن'),
            message: _t(rtl, 'Try later', 'بعد میں کوشش کریں'),
            tall: true,
          ),
        ],
      );
    case 'pin_pad':
      return Center(
        child: SgPinPad(
          backspaceLabel: _t(rtl, 'Delete digit', 'ہندسہ حذف کریں'),
          onDigit: (_) {},
          onBackspace: _noop,
          onBiometric: _noop,
          biometricLabel: _t(rtl, 'Use fingerprint', 'فنگر پرنٹ استعمال کریں'),
        ),
      );
    case 'stat_ring':
      return Wrap(
        spacing: SgTokens.space[3],
        runSpacing: SgTokens.space[2],
        alignment: WrapAlignment.center,
        children: [
          SgStatRing(
            value: 0.72,
            label: _t(rtl, 'Storage', 'اسٹوریج'),
            valueLabel: '72%',
          ),
          SgStatRing(
            value: 0.3,
            label: _t(rtl, 'Readiness', 'تیاری'),
            valueLabel: '30%',
            size: SgTokens.component.statRingSmall,
            strokeWidth: SgTokens.component.statRingStrokeMin,
          ),
        ],
      );
    case 'progress':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgProgress(value: 0.6),
          _gap(SgTokens.space[3]),
          SgProgress(value: 0.35, variant: SgProgressVariant.segmented),
          _gap(SgTokens.space[3]),
          Center(
            child: SgProgress(
              value: 0.5,
              variant: SgProgressVariant.ring,
              thickness: SgTokens.component.progressThick,
            ),
          ),
        ],
      );
    case 'skeleton':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SgSkeleton(animate: false),
          _gap(SgTokens.space[3]),
          Row(
            children: [
              const SizedBox(
                width: 96,
                child: SgSkeleton(
                  variant: SgSkeletonVariant.gridCell,
                  animate: false,
                ),
              ),
            ],
          ),
          _gap(SgTokens.space[3]),
          const SgSkeleton(variant: SgSkeletonVariant.card, animate: false),
        ],
      );
    case 'empty_state':
      return SgEmptyState(
        variant: SgEmptyStateVariant.backup,
        title: _t(rtl, 'No backup yet', 'ابھی کوئی بیک اپ نہیں'),
        message: _t(
          rtl,
          'Back up your chats so you can restore them on a new phone.',
          'اپنی چیٹس کا بیک اپ لیں تاکہ نئے فون پر واپس لا سکیں۔',
        ),
        actionLabel: _t(rtl, 'Back up now', 'اب بیک اپ کریں'),
        onAction: _noop,
      );
    case 'error_card':
      return SgErrorBoundaryCard(
        title: _t(rtl, 'Something went wrong', 'کچھ غلط ہو گیا'),
        message: _t(
          rtl,
          'This part could not load. Your other data is safe.',
          'یہ حصہ لوڈ نہیں ہو سکا۔ باقی ڈیٹا محفوظ ہے۔',
        ),
        retryLabel: _t(rtl, 'Retry', 'دوبارہ کوشش کریں'),
        reportLabel: _t(rtl, 'Report', 'رپورٹ کریں'),
        onRetry: _noop,
        onReport: _noop,
      );
    case 'error_full_screen':
      return SgErrorBoundaryCard(
        variant: SgErrorCardVariant.fullScreen,
        title: _t(rtl, 'Something went wrong', 'کچھ غلط ہو گیا'),
        message: _t(
          rtl,
          'This screen could not load. Your data is safe.',
          'یہ اسکرین لوڈ نہیں ہو سکی۔ آپ کا ڈیٹا محفوظ ہے۔',
        ),
        retryLabel: _t(rtl, 'Retry', 'دوبارہ کوشش کریں'),
        reportLabel: _t(rtl, 'Report', 'رپورٹ کریں'),
        onRetry: _noop,
        onReport: _noop,
      );
    default:
      return const SizedBox.shrink();
  }
}

Widget _preview(
  String name,
  String themeId, {
  bool rtl = false,
  double textScale = 1,
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: app ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: SingleChildScrollView(
        child: Center(
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: RepaintBoundary(
              key: const ValueKey('sg-preview'),
              child: Container(
                width: 360,
                padding: EdgeInsets.all(SgTokens.space[3]),
                color: resolved.tokenTheme.bg,
                child: _demo(name, rtl: rtl),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final theme in _themes) {
    for (final name in _components) {
      testWidgets('$name golden in $theme', (tester) async {
        await tester.pumpWidget(_preview(name, theme));
        await expectLater(
          find.byKey(const ValueKey('sg-preview')),
          matchesGoldenFile('goldens/feedback_${theme}_$name.png'),
        );
      });
    }
  }
  for (final name in _components) {
    testWidgets('$name RTL golden in dusk', (tester) async {
      await tester.pumpWidget(_preview(name, 'dusk', rtl: true));
      await expectLater(
        find.byKey(const ValueKey('sg-preview')),
        matchesGoldenFile('goldens/feedback_dusk_${name}_rtl.png'),
      );
    });
    testWidgets('$name 200% golden in dusk', (tester) async {
      await tester.pumpWidget(_preview(name, 'dusk', textScale: 2));
      await expectLater(
        find.byKey(const ValueKey('sg-preview')),
        matchesGoldenFile('goldens/feedback_dusk_${name}_200.png'),
      );
    });
  }
}
