// @summary Golden tests for CMP-01 to CMP-11 controls in Dusk, Parchment, AMOLED and High-contrast Dark, with RTL (Urdu) goldens in Dusk.
// SG:CMP-01 SG:CMP-02 SG:CMP-03 SG:CMP-04 SG:CMP-05 SG:CMP-06 SG:CMP-07 SG:CMP-08 SG:CMP-09 SG:CMP-10 SG:CMP-11
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_chips.dart';
import 'package:sargoshi/shared/sg_inputs.dart';

const _themes = ['dusk', 'parchment', 'amoled', 'hc-dark'];
const _components = [
  'primary',
  'tonal',
  'ghost',
  'icon_button',
  'fab',
  'chip',
  'segmented',
  'text_field',
  'toggle',
  'slider',
  'checkbox_radio',
];

void _noop() {}
void _noopBool(bool _) {}
void _noopText(String _) {}
void _noopDouble(double _) {}

String _t(bool rtl, String en, String ur) => rtl ? ur : en;

Widget _gap(double size) => SizedBox(height: size);

Widget _demo(String name, {required bool rtl}) {
  switch (name) {
    case 'primary':
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgPrimaryButton(
            label: _t(rtl, 'Save', 'محفوظ کریں'),
            icon: 'paper-plane-tilt',
            onPressed: _noop,
          ),
          _gap(SgTokens.space[1]),
          SgPrimaryButton(
            label: _t(rtl, 'Add to Vault', 'والٹ میں شامل کریں'),
            variant: SgPrimaryButtonVariant.vault,
            icon: 'lock-key',
            onPressed: _noop,
          ),
        ],
      );
    case 'tonal':
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgTonalButton(
            label: _t(rtl, 'Retry', 'دوبارہ کوشش'),
            onPressed: _noop,
          ),
          _gap(SgTokens.space[1]),
          SgTonalButton(
            label: _t(rtl, 'Delete', 'حذف کریں'),
            variant: SgTonalButtonVariant.danger,
            onPressed: _noop,
          ),
        ],
      );
    case 'ghost':
      return SgGhostButton(
        label: _t(rtl, 'Cancel', 'منسوخ کریں'),
        onPressed: _noop,
      );
    case 'icon_button':
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIconButton(
            icon: 'magnifying-glass',
            semanticLabel: _t(rtl, 'Search', 'تلاش'),
            onPressed: _noop,
          ),
          SizedBox(width: SgTokens.space[1]),
          SgIconButton(
            icon: 'microphone',
            semanticLabel: _t(rtl, 'Record', 'ریکارڈ'),
            variant: SgIconButtonVariant.filled,
            onPressed: _noop,
          ),
          SizedBox(width: SgTokens.space[1]),
          SgIconButton(
            icon: 'microphone',
            semanticLabel: _t(rtl, 'Microphone on', 'مائیکرو فون آن'),
            variant: SgIconButtonVariant.toggle,
            selected: true,
            onPressed: _noop,
          ),
        ],
      );
    case 'fab':
      return Wrap(
        spacing: SgTokens.space[1],
        runSpacing: SgTokens.space[1],
        children: [
          SgFab(semanticLabel: _t(rtl, 'Compose', 'لکھیں'), onPressed: _noop),
          SgFab(
            icon: 'lock-key',
            variant: SgFabVariant.vault,
            semanticLabel: _t(rtl, 'Add to Vault', 'والٹ میں شامل کریں'),
            onPressed: _noop,
          ),
          SgFab(label: _t(rtl, 'Compose', 'لکھیں'), onPressed: _noop),
        ],
      );
    case 'chip':
      return Wrap(
        spacing: SgTokens.space[1],
        runSpacing: SgTokens.space[0],
        children: [
          SgChip(label: _t(rtl, 'Unread', 'ان پڑھے'), onSelected: _noopBool),
          SgChip(
            label: _t(rtl, 'Pinned', 'پن کیے'),
            selected: true,
            onSelected: _noopBool,
          ),
          SgChip(
            label: _t(rtl, 'Assistant', 'معاون'),
            variant: SgChipVariant.assist,
            icon: 'sparkle',
            onPressed: _noop,
          ),
          SgChip(
            label: _t(rtl, 'Tag', 'ٹیگ'),
            variant: SgChipVariant.input,
            onDeleted: _noop,
          ),
          SgChip(
            label: _t(rtl, 'Suggestion', 'تجویز'),
            variant: SgChipVariant.suggestion,
            onPressed: _noop,
          ),
          SgChip(
            label: _t(rtl, 'Vault filter', 'والٹ فلٹر'),
            selected: true,
            inVault: true,
            onSelected: _noopBool,
          ),
        ],
      );
    case 'segmented':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgSegmentedControl<String>(
            options: [
              SgSegment(value: 'low', label: _t(rtl, 'Low', 'کم')),
              SgSegment(value: 'medium', label: _t(rtl, 'Medium', 'درمیانہ')),
              SgSegment(value: 'high', label: _t(rtl, 'High', 'زیادہ')),
            ],
            value: 'medium',
            onChanged: (_) {},
          ),
          _gap(SgTokens.space[1]),
          SgSegmentedControl<String>(
            options: [
              SgSegment(value: 'system', label: _t(rtl, 'System', 'سسٹم')),
              SgSegment(value: 'light', label: _t(rtl, 'Light', 'روشن')),
              SgSegment(value: 'dark', label: _t(rtl, 'Dark', 'گہرا')),
              SgSegment(value: 'auto', label: _t(rtl, 'Auto', 'خودکار')),
            ],
            value: 'system',
            onChanged: (_) {},
          ),
        ],
      );
    case 'text_field':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgTextField(
            hintText: _t(rtl, 'Display name', 'ظاہری نام'),
            helperText: _t(
              rtl,
              'Shown to contacts',
              'رابطوں کو دکھایا جاتا ہے',
            ),
            onChanged: _noopText,
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.search,
            hintText: _t(rtl, 'Search messages', 'پیغامات تلاش کریں'),
            semanticLabel: _t(rtl, 'Search', 'تلاش'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.pin,
            hintText: _t(rtl, 'PIN', 'پن'),
            maxLength: 6,
            semanticLabel: _t(rtl, 'PIN code', 'پن کوڈ'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.passphrase,
            hintText: _t(rtl, 'Passphrase', 'پاس فریز'),
            semanticLabel: _t(rtl, 'Passphrase', 'پاس فریز'),
            visibilityToggleLabel: _t(rtl, 'Show password', 'پاس ورڈ دکھائیں'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            hintText: _t(rtl, 'Email', 'ای میل'),
            errorText: _t(rtl, 'Enter a valid email', 'درست ای میل درج کریں'),
            semanticLabel: _t(rtl, 'Email', 'ای میل'),
          ),
        ],
      );
    case 'toggle':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgToggle(
            value: false,
            explanation: _t(
              rtl,
              'Show previews in chats',
              'چیٹ میں پیش نظارہ دکھائیں',
            ),
            onChanged: _noopBool,
          ),
          SgToggle(
            value: true,
            explanation: _t(rtl, 'Send read receipts', 'پڑھنے کی اطلاع بھیجیں'),
            onChanged: _noopBool,
          ),
          SgToggle(
            value: true,
            variant: SgToggleVariant.vault,
            explanation: _t(rtl, 'Lock this chat', 'اس چیٹ کو مقفل کریں'),
            onChanged: _noopBool,
          ),
        ],
      );
    case 'slider':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgSlider(
            value: 0.4,
            onChanged: _noopDouble,
            semanticLabel: _t(rtl, 'Volume', 'آواز'),
          ),
          SgSlider(
            value: 2,
            max: 4,
            divisions: 4,
            variant: SgSliderVariant.stepped,
            onChanged: _noopDouble,
            semanticLabel: _t(rtl, 'Quality', 'معیار'),
          ),
        ],
      );
    case 'checkbox_radio':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgCheckbox(
            value: false,
            label: _t(rtl, 'Remember me', 'مجھے یاد رکھیں'),
            onChanged: _noopBool,
          ),
          SgCheckbox(
            value: true,
            label: _t(
              rtl,
              'Back up over Wi-Fi only',
              'صرف وائی فائی پر بیک اپ',
            ),
            onChanged: _noopBool,
          ),
          SgRadio<String>(
            value: 'light',
            groupValue: 'dark',
            label: _t(rtl, 'Light theme', 'روشن تھیم'),
            onChanged: (_) {},
          ),
          SgRadio<String>(
            value: 'dark',
            groupValue: 'dark',
            label: _t(rtl, 'Dark theme', 'گہرا تھیم'),
            onChanged: (_) {},
          ),
        ],
      );
    default:
      throw ArgumentError.value(name, 'name');
  }
}

Widget _preview(String name, String theme, {required bool rtl}) {
  final resolved = SgThemeData.resolve(themeId: theme, accentId: 'dawn');
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: Center(
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('sg-preview'),
            child: Container(
              width: 320,
              padding: EdgeInsets.all(SgTokens.space[3]),
              color: resolved.tokenTheme.bg,
              child: _demo(name, rtl: rtl),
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
        await tester.pumpWidget(_preview(name, theme, rtl: false));
        if (name == 'text_field') {
          expect(
            tester
                .getSize(
                  find.byKey(const ValueKey('sg-text-field-target')).at(1),
                )
                .height,
            48,
          );
          expect(
            tester
                .getSize(find.byKey(const ValueKey('sg-text-field-box')).at(1))
                .height,
            44,
          );
        }
        await expectLater(
          find.byKey(const ValueKey('sg-preview')),
          matchesGoldenFile('goldens/controls_${theme}_$name.png'),
        );
      });
    }
  }
  for (final name in _components) {
    testWidgets('$name RTL golden in dusk', (tester) async {
      await tester.pumpWidget(_preview(name, 'dusk', rtl: true));
      await expectLater(
        find.byKey(const ValueKey('sg-preview')),
        matchesGoldenFile('goldens/controls_dusk_${name}_rtl.png'),
      );
    });
  }
}
