// @summary Widget tests for CMP-01 to CMP-11 controls: variants, pressed, focused, disabled, loading, error, targets, semantics and RTL.
// SG:CMP-01 SG:CMP-02 SG:CMP-03 SG:CMP-04 SG:CMP-05 SG:CMP-06 SG:CMP-07 SG:CMP-08 SG:CMP-09 SG:CMP-10 SG:CMP-11
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_chips.dart';
import 'package:sargoshi/shared/sg_icon.dart';
import 'package:sargoshi/shared/sg_inputs.dart';

import '../support/sg_test_support.dart';

BoxDecoration _decorationOf(WidgetTester tester, String key) {
  return tester.widget<DecoratedBox>(find.byKey(ValueKey(key))).decoration
      as BoxDecoration;
}

void main() {
  testWidgets(
    'CMP-01 primary button uses the Dawn or Vault gradient and handles tap, loading and disabled states',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgPrimaryButton(
            label: 'Save',
            icon: 'paper-plane-tilt',
            onPressed: () => taps++,
          ),
        ),
      );
      final surface = find.byKey(const ValueKey('sg-primary-surface'));
      expect(tester.getSize(surface).height, 48);
      var decoration = _decorationOf(tester, 'sg-primary-surface');
      expect(
        (decoration.gradient as LinearGradient).colors,
        SgTokens.brand.dawnGradient,
      );
      expect(
        decoration.borderRadius,
        BorderRadius.circular(SgTokens.radius['button']!),
      );
      await tester.tap(find.byType(SgPrimaryButton));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgPrimaryButton(
            label: 'Add to Vault',
            variant: SgPrimaryButtonVariant.vault,
            onPressed: () {},
          ),
        ),
      );
      decoration = _decorationOf(tester, 'sg-primary-surface');
      expect(
        (decoration.gradient as LinearGradient).colors,
        SgTokens.brand.vaultGradient,
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgPrimaryButton(
            label: 'Save',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-button-loading')), findsOneWidget);
      await tester.tap(find.byType(SgPrimaryButton));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SgPrimaryButton(label: 'Save', onPressed: null),
        ),
      );
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(SgPrimaryButton),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, 0.38);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgPrimaryButton(label: 'Save', onPressed: () {}),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final borders = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(SgPrimaryButton),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .map((box) => box.border)
          .whereType<Border>();
      expect(borders.any((border) => border.top.width == 2), isTrue);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(SgPrimaryButton)),
      );
      await tester.pump();
      final overlays = tester
          .widgetList<ColoredBox>(
            find.descendant(
              of: find.byType(SgPrimaryButton),
              matching: find.byType(ColoredBox),
            ),
          )
          .where((box) => (box.color.a - 0.08).abs() < 0.001);
      expect(overlays, isNotEmpty);
      await gesture.up();
      await tester.pump();
    },
  );

  testWidgets(
    'CMP-02 and CMP-03 tonal and ghost buttons keep their fills, borders, loading and tap behaviour',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgTonalButton(label: 'Retry', onPressed: () => taps++),
        ),
      );
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      expect(_decorationOf(tester, 'sg-tonal-surface').color, dusk.s2);
      expect(_decorationOf(tester, 'sg-tonal-surface').border, isNull);
      await tester.tap(find.byType(SgTonalButton));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgTonalButton(
            label: 'Delete',
            variant: SgTonalButtonVariant.danger,
            onPressed: () {},
          ),
        ),
      );
      final danger = _decorationOf(tester, 'sg-tonal-surface');
      expect((danger.border as Border).top.color, dusk.danger);
      expect((danger.border as Border).top.width, 1.5);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgGhostButton(label: 'Cancel', onPressed: () => taps++),
        ),
      );
      final ghost = _decorationOf(tester, 'sg-ghost-surface');
      expect((ghost.border as Border).top.color, dusk.line);
      expect((ghost.border as Border).top.width, 1.5);
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-ghost-surface'))).height,
        48,
      );
      await tester.tap(find.byType(SgGhostButton));
      expect(taps, 2);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgGhostButton(
            label: 'Cancel',
            loading: true,
            onPressed: () {},
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-button-loading')), findsOneWidget);
    },
  );

  testWidgets(
    'CMP-04 icon button has a 48 target, 24 icon, variants, fill weight when on and a semantics label',
    (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgIconButton(
            icon: 'magnifying-glass',
            semanticLabel: 'Search',
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.bySemanticsLabel('Search'), findsWidgets);
      final icon = tester.widget<SgIcon>(find.byType(SgIcon));
      expect(icon.size, 24);
      expect(icon.active, isFalse);
      expect(tester.getSize(find.byType(SgIconButton)), const Size(48, 48));
      await tester.tap(find.byType(SgIconButton));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgIconButton(
            icon: 'magnifying-glass',
            semanticLabel: 'Search',
            variant: SgIconButtonVariant.filled,
            onPressed: () {},
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('sg-icon-button-surface')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgIconButton(
            icon: 'microphone',
            semanticLabel: 'Microphone',
            variant: SgIconButtonVariant.toggle,
            selected: true,
            onPressed: () {},
          ),
        ),
      );
      final toggleIcon = tester.widget<SgIcon>(find.byType(SgIcon));
      expect(toggleIcon.active, isTrue);
      final theme = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      expect(toggleIcon.color, theme.onVault);
      expect(
        tester.getSemantics(find.byType(SgIconButton)),
        isSemantics(isSelected: true, isButton: true),
      );
      handle.dispose();
    },
  );

  testWidgets(
    'CMP-05 FAB is 56 by 56, supports Vault and extended variants and one soft shadow',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        sgControlTestApp(child: SgFab(onPressed: () => taps++)),
      );
      final theme = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      expect(tester.getSize(find.byType(SgFab)), const Size(56, 56));
      final decoration = _decorationOf(tester, 'sg-fab-surface');
      expect(decoration.color, theme.accentFill);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(SgTokens.radius['fab']!),
      );
      expect((decoration.boxShadow as List<BoxShadow>).length, 1);
      await tester.tap(find.byType(SgFab));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgFab(
            icon: 'lock-key',
            variant: SgFabVariant.vault,
            semanticLabel: 'Add to Vault',
            onPressed: () {},
          ),
        ),
      );
      expect(_decorationOf(tester, 'sg-fab-surface').color, theme.vault);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgFab(
            label: 'Compose',
            semanticLabel: 'Compose a message',
            onPressed: () {},
          ),
        ),
      );
      expect(tester.getSize(find.byType(SgFab)).height, 56);
      expect(tester.getSize(find.byType(SgFab)).width, greaterThan(56));
      expect(find.text('Compose'), findsOneWidget);
    },
  );

  testWidgets(
    'CMP-06 chips cover filter, assist, input and suggestion variants and Vault colour',
    (tester) async {
      final handle = tester.ensureSemantics();
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      bool? selected;
      var assists = 0;
      var deletes = 0;
      var suggestions = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgChip(label: 'Filter', onSelected: (value) => selected = value),
              SgChip(
                label: 'Assistant',
                variant: SgChipVariant.assist,
                icon: 'sparkle',
                onPressed: () => assists++,
              ),
              SgChip(
                label: 'Tag',
                variant: SgChipVariant.input,
                onDeleted: () => deletes++,
              ),
              SgChip(
                label: 'Suggestion',
                variant: SgChipVariant.suggestion,
                onPressed: () => suggestions++,
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-chip-body')).first).height,
        32,
      );
      await tester.tap(find.text('Filter'));
      expect(selected, isTrue);
      await tester.tap(find.text('Assistant'));
      await tester.tap(find.text('Tag'));
      await tester.tap(find.text('Suggestion'));
      expect(assists, 1);
      expect(deletes, 1);
      expect(suggestions, 1);
      expect(find.text('×'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SgChip).first),
        isSemantics(label: 'Filter', isButton: true, isEnabled: true),
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgChip(
            label: 'Selected',
            selected: true,
            inVault: true,
            onSelected: (_) {},
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-chip-body')), findsOneWidget);
      final box = tester.widget<SizedBox>(
        find.byKey(const ValueKey('sg-chip-body')),
      );
      expect(box.height, 32);
      final decorated = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byKey(const ValueKey('sg-chip-body')),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((decorated.decoration as BoxDecoration).color, dusk.vault);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgChip(label: 'Disabled', enabled: false, onSelected: (_) {}),
        ),
      );
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(SgChip),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        0.38,
      );
      handle.dispose();
    },
  );

  testWidgets(
    'CMP-07 segmented control takes 2 to 4 options and reports selection',
    (tester) async {
      final handle = tester.ensureSemantics();
      String? selected;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgSegmentedControl<String>(
              options: const [
                SgSegment(value: 'low', label: 'Low'),
                SgSegment(value: 'medium', label: 'Medium'),
                SgSegment(value: 'high', label: 'High', icon: 'sparkle'),
              ],
              value: 'medium',
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-segment-0'))).height,
        36,
      );
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      final selectedBox = tester.widget<Container>(
        find.byKey(const ValueKey('sg-segment-1')),
      );
      expect((selectedBox.decoration as BoxDecoration).color, dusk.accentFill);
      await tester.tap(find.text('High'));
      expect(selected, 'high');
      expect(
        tester.getSemantics(find.byType(SgSegmentedControl<String>)),
        isNotNull,
      );
      handle.dispose();

      expect(
        () => SgSegmentedControl<int>(
          options: const [SgSegment(value: 1, label: 'One')],
          value: 1,
          onChanged: (_) {},
        ),
        throwsAssertionError,
      );
      expect(
        () => SgSegmentedControl<int>(
          options: const [
            SgSegment(value: 1, label: 'One'),
            SgSegment(value: 2, label: 'Two'),
            SgSegment(value: 3, label: 'Three'),
            SgSegment(value: 4, label: 'Four'),
            SgSegment(value: 5, label: 'Five'),
          ],
          value: 1,
          onChanged: (_) {},
        ),
        throwsAssertionError,
      );
    },
  );

  testWidgets(
    'CMP-08 text field covers filled, search, PIN, passphrase, helper and error states',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var changes = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgTextField(
              controller: controller,
              hintText: 'Name',
              helperText: 'Helper text',
              onChanged: (_) => changes++,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-text-field-box'))).height,
        56,
      );
      expect(find.text('Helper text'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Sargoshi');
      expect(changes, 1);
      expect(controller.text, 'Sargoshi');

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgTextField(
              variant: SgTextFieldVariant.search,
              hintText: 'Search',
              semanticLabel: 'Search messages',
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-text-field-box'))).height,
        44,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('sg-text-field-target')))
            .height,
        48,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-text-field-target'))).width,
        greaterThanOrEqualTo(
          tester.getSize(find.byKey(const ValueKey('sg-text-field-box'))).width,
        ),
      );
      expect(find.byType(SgIcon), findsOneWidget);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgTextField(
              variant: SgTextFieldVariant.pin,
              hintText: 'PIN',
              maxLength: 6,
              semanticLabel: 'PIN code',
            ),
          ),
        ),
      );
      var input = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-text-field-input')),
      );
      expect(input.obscureText, isTrue);
      expect(input.keyboardType, TextInputType.number);
      expect(input.maxLength, 6);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgTextField(
              variant: SgTextFieldVariant.passphrase,
              hintText: 'Passphrase',
              semanticLabel: 'Passphrase',
              visibilityToggleLabel: 'Show or hide passphrase',
            ),
          ),
        ),
      );
      input = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-text-field-input')),
      );
      expect(input.obscureText, isTrue);
      await tester.tap(find.byType(SgIconButton));
      await tester.pump();
      input = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-text-field-input')),
      );
      expect(input.obscureText, isFalse);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgTextField(
              hintText: 'Email',
              errorText: 'Enter a valid email',
            ),
          ),
        ),
      );
      final errorRow = find.byKey(const ValueKey('sg-text-field-error'));
      expect(errorRow, findsOneWidget);
      expect(
        find.descendant(of: errorRow, matching: find.byType(SgIcon)),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-text-field-input')),
      );
      final border = field.decoration!.enabledBorder as OutlineInputBorder;
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      expect(border.borderSide.color, dusk.danger);

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SizedBox(
            width: 300,
            child: SgTextField(hintText: 'Disabled', enabled: false),
          ),
        ),
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('sg-text-field-input')),
            )
            .enabled,
        isFalse,
      );
    },
  );

  testWidgets(
    'CMP-09 toggle is 46 by 26 with a 20 thumb, toggles, shows explanation and uses Vault colour',
    (tester) async {
      final handle = tester.ensureSemantics();
      bool? changed;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgToggle(
            value: false,
            explanation: 'Show previews in chats',
            onChanged: (value) => changed = value,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-toggle-track'))),
        const Size(46, 26),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-toggle-thumb'))),
        const Size(20, 20),
      );
      expect(find.text('Show previews in chats'), findsOneWidget);
      await tester.tap(find.byType(SgToggle));
      expect(changed, isTrue);
      expect(
        tester.getSemantics(find.byType(SgToggle)),
        isSemantics(
          label: 'Show previews in chats',
          hasToggledState: true,
          isToggled: false,
        ),
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgToggle(
            value: true,
            variant: SgToggleVariant.vault,
            explanation: 'Lock this chat',
            onChanged: (_) {},
          ),
        ),
      );
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      final track = tester.widget<SizedBox>(
        find.byKey(const ValueKey('sg-toggle-track')),
      );
      final decoration =
          (track.child as DecoratedBox).decoration as BoxDecoration;
      expect(decoration.color, dusk.vault);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgToggle(
            value: true,
            explanation: 'Disabled toggle',
            enabled: false,
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(SgToggle),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        0.38,
      );
      handle.dispose();
    },
  );

  testWidgets(
    'CMP-10 slider shows its value and supports continuous and stepped variants',
    (tester) async {
      var changed = 0.0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgSlider(
              value: 0.5,
              onChanged: (value) => changed = value,
              semanticLabel: 'Volume',
            ),
          ),
        ),
      );
      expect(find.textContaining('0.5'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('sg-slider')),
        const Offset(60, 0),
      );
      await tester.pump();
      expect(changed, greaterThan(0.5));

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SizedBox(
            width: 300,
            child: SgSlider(
              value: 2,
              min: 0,
              max: 4,
              divisions: 4,
              variant: SgSliderVariant.stepped,
              onChanged: _noop,
              semanticLabel: 'Quality',
            ),
          ),
        ),
      );
      final slider = tester.widget<Slider>(
        find.byKey(const ValueKey('sg-slider')),
      );
      expect(slider.divisions, 4);
      expect(find.textContaining('2'), findsOneWidget);
      final theme = tester.widget<SliderTheme>(
        find.descendant(
          of: find.byType(SgSlider),
          matching: find.byType(SliderTheme),
        ),
      );
      final dusk = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
      ).tokenTheme;
      expect(theme.data.trackHeight, 4);
      expect(theme.data.activeTrackColor, dusk.accentFill);

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SizedBox(
            width: 300,
            child: SgSlider(value: 0.5, onChanged: null, valueLabel: 'Half'),
          ),
        ),
      );
      expect(find.text('Half'), findsOneWidget);
      expect(
        tester
            .widget<Slider>(find.byKey(const ValueKey('sg-slider')))
            .onChanged,
        isNull,
      );
    },
  );

  testWidgets(
    'CMP-11 checkbox and radio have 24 boxes inside 48 targets and report changes',
    (tester) async {
      final handle = tester.ensureSemantics();
      bool? checked;
      String? radio;
      await tester.pumpWidget(
        sgControlTestApp(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgCheckbox(
                value: false,
                label: 'Remember me',
                onChanged: (value) => checked = value,
              ),
              SgRadio<String>(
                value: 'light',
                groupValue: 'dark',
                label: 'Light',
                onChanged: (value) => radio = value,
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-checkbox-box'))),
        const Size(24, 24),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-radio-dot'))),
        const Size(24, 24),
      );
      expect(tester.getSize(find.byType(SgCheckbox)).height, 48);
      expect(tester.getSize(find.byType(SgRadio<String>)).height, 48);
      await tester.tap(find.text('Remember me'));
      expect(checked, isTrue);
      await tester.tap(find.text('Light'));
      expect(radio, 'light');
      expect(
        tester.getSemantics(find.byType(SgCheckbox)),
        isSemantics(hasCheckedState: true, isChecked: false),
      );
      expect(
        tester.getSemantics(find.byType(SgRadio<String>)),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgCheckbox(value: true, label: 'Checked', onChanged: (_) {}),
        ),
      );
      expect(find.byKey(const ValueKey('sg-checkbox-box')), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SgCheckbox)),
        isSemantics(hasCheckedState: true, isChecked: true),
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgCheckbox(
            value: false,
            label: 'Disabled',
            enabled: false,
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(SgCheckbox),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        0.38,
      );
      handle.dispose();
    },
  );

  testWidgets('remaining controls expose loading and disabled states', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgTonalButton(
              label: 'Loading tonal',
              loading: true,
              onPressed: _noopVoid,
            ),
            SgIconButton(
              icon: 'magnifying-glass',
              semanticLabel: 'Loading search',
              loading: true,
              onPressed: _noopVoid,
            ),
            SgFab(label: 'Loading fab', loading: true, onPressed: _noopVoid),
            SizedBox(
              width: 280,
              child: SgSegmentedControl<int>(
                options: const [
                  SgSegment(value: 1, label: 'One'),
                  SgSegment(value: 2, label: 'Two'),
                ],
                value: 1,
                onChanged: (_) {},
                enabled: false,
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.byKey(const ValueKey('sg-button-loading')), findsNWidgets(3));
    expect(
      tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(SgSegmentedControl<int>),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      0.38,
    );
  });

  testWidgets('controls render in RTL with mirrored directional icons', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        direction: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgPrimaryButton(
              label: 'محفوظ کریں 250',
              icon: 'export',
              onPressed: () {},
            ),
            SgChip(label: 'فلٹر', onSelected: (_) {}),
            SgToggle(value: true, explanation: 'پیغامات', onChanged: (_) {}),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('محفوظ کریں'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SgPrimaryButton),
        matching: find.byType(Transform),
      ),
      findsOneWidget,
    );
  });
}

void _noop(double _) {}
void _noopVoid() {}
