// @summary Widget tests for focused, pressed and 200% text scale states across CMP-01 to CMP-11 shared controls.
// SG:CMP-01 SG:CMP-02 SG:CMP-03 SG:CMP-04 SG:CMP-05 SG:CMP-06 SG:CMP-07 SG:CMP-08 SG:CMP-09 SG:CMP-10 SG:CMP-11
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_chips.dart';
import 'package:sargoshi/shared/sg_inputs.dart';

import '../support/sg_test_support.dart';

void _noop() {}
void _noopBool(bool _) {}
void _noopDouble(double _) {}

Future<void> _expectFocusRing(
  WidgetTester tester,
  Widget control,
  Finder root,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpWidget(sgControlTestApp(child: control));
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
  expect(
    find.descendant(
      of: root,
      matching: find.byKey(const ValueKey('sg-focus-ring')),
    ),
    findsOneWidget,
  );
}

void main() {
  testWidgets(
    'focused buttons, FAB, chip, toggle, slider, checkbox and radio show a 2 dp ring',
    (tester) async {
      await _expectFocusRing(
        tester,
        SgPrimaryButton(label: 'Save', onPressed: _noop),
        find.byType(SgPrimaryButton),
      );
      await _expectFocusRing(
        tester,
        SgTonalButton(label: 'Retry', onPressed: _noop),
        find.byType(SgTonalButton),
      );
      await _expectFocusRing(
        tester,
        SgGhostButton(label: 'Cancel', onPressed: _noop),
        find.byType(SgGhostButton),
      );
      await _expectFocusRing(
        tester,
        SgIconButton(
          icon: 'magnifying-glass',
          semanticLabel: 'Search',
          onPressed: _noop,
        ),
        find.byType(SgIconButton),
      );
      await _expectFocusRing(
        tester,
        SgFab(semanticLabel: 'Compose', onPressed: _noop),
        find.byType(SgFab),
      );
      await _expectFocusRing(
        tester,
        SgChip(label: 'Filter', onSelected: _noopBool),
        find.byType(SgChip),
      );
      await _expectFocusRing(
        tester,
        SgToggle(
          value: false,
          explanation: 'Show previews in chats',
          onChanged: _noopBool,
        ),
        find.byType(SgToggle),
      );
      await _expectFocusRing(
        tester,
        SizedBox(
          width: 300,
          child: SgSlider(value: 0.5, onChanged: _noopDouble),
        ),
        find.byType(SgSlider),
      );
      await _expectFocusRing(
        tester,
        SgCheckbox(value: false, label: 'Remember me', onChanged: _noopBool),
        find.byType(SgCheckbox),
      );
      await _expectFocusRing(
        tester,
        SgRadio<String>(
          value: 'light',
          groupValue: 'dark',
          label: 'Light',
          onChanged: (_) {},
        ),
        find.byType(SgRadio<String>),
      );
    },
  );

  testWidgets(
    'focused segmented control and text field show their focus treatment',
    (tester) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgSegmentedControl<String>(
              options: const [
                SgSegment(value: 'one', label: 'One'),
                SgSegment(value: 'two', label: 'Two'),
              ],
              value: 'one',
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final segment = tester.widget<Container>(
        find.byKey(const ValueKey('sg-segment-0')),
      );
      final segmentBorder =
          (segment.decoration as BoxDecoration).border as Border;
      expect(segmentBorder.top.width, 2);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpWidget(
        sgControlTestApp(
          child: const SizedBox(
            width: 300,
            child: SgTextField(
              variant: SgTextFieldVariant.search,
              hintText: 'Search messages',
              semanticLabel: 'Search',
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final input = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-text-field-input')),
      );
      expect(input.focusNode!.hasFocus, isTrue);
      final focusedBorder =
          input.decoration!.focusedBorder as OutlineInputBorder;
      expect(focusedBorder.borderSide.width, 2);
    },
  );

  testWidgets(
    'pressed state gives immediate feedback on buttons, FAB and icon button',
    (tester) async {
      Future<void> expectPressedOverlay(Type type, Widget control) async {
        await tester.pumpWidget(sgControlTestApp(child: control));
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(type)),
        );
        await tester.pump();
        final colored = tester
            .widgetList<ColoredBox>(
              find.descendant(
                of: find.byType(type),
                matching: find.byType(ColoredBox),
              ),
            )
            .where((box) => (box.color.a - 0.08).abs() < 0.002);
        final decorated = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(type),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .where(
              (box) => box.color != null && (box.color!.a - 0.08).abs() < 0.002,
            );
        expect(colored.isNotEmpty || decorated.isNotEmpty, isTrue);
        await gesture.up();
        await tester.pump();
      }

      await expectPressedOverlay(
        SgPrimaryButton,
        SgPrimaryButton(label: 'Save', onPressed: _noop),
      );
      await expectPressedOverlay(
        SgTonalButton,
        SgTonalButton(label: 'Retry', onPressed: _noop),
      );
      await expectPressedOverlay(
        SgGhostButton,
        SgGhostButton(label: 'Cancel', onPressed: _noop),
      );
      await expectPressedOverlay(
        SgIconButton,
        SgIconButton(
          icon: 'magnifying-glass',
          semanticLabel: 'Search',
          onPressed: _noop,
        ),
      );
      await expectPressedOverlay(
        SgFab,
        SgFab(semanticLabel: 'Compose', onPressed: _noop),
      );
    },
  );

  testWidgets(
    'pressed state changes chip, segment, toggle, checkbox and radio surfaces',
    (tester) async {
      Color decorationColor(Finder finder) {
        final decorated = tester.widget<DecoratedBox>(finder.first);
        return (decorated.decoration as BoxDecoration).color!;
      }

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgChip(label: 'Filter', onSelected: _noopBool),
        ),
      );
      final chipSurface = find.descendant(
        of: find.byKey(const ValueKey('sg-chip-body')),
        matching: find.byType(DecoratedBox),
      );
      final chipBefore = decorationColor(chipSurface);
      var gesture = await tester.startGesture(
        tester.getCenter(find.byType(SgChip)),
      );
      await tester.pump();
      expect(decorationColor(chipSurface), isNot(chipBefore));
      await gesture.up();
      await tester.pump();

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 300,
            child: SgSegmentedControl<String>(
              options: const [
                SgSegment(value: 'one', label: 'One'),
                SgSegment(value: 'two', label: 'Two'),
              ],
              value: 'two',
              onChanged: (_) {},
            ),
          ),
        ),
      );
      Container segmentBox() =>
          tester.widget<Container>(find.byKey(const ValueKey('sg-segment-0')));
      final segmentBefore = (segmentBox().decoration as BoxDecoration).color!;
      gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('sg-segment-0'))),
      );
      await tester.pump();
      expect(
        (segmentBox().decoration as BoxDecoration).color,
        isNot(segmentBefore),
      );
      await gesture.up();
      await tester.pump();

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgToggle(
            value: false,
            explanation: 'Show previews in chats',
            onChanged: _noopBool,
          ),
        ),
      );
      final track = find.descendant(
        of: find.byKey(const ValueKey('sg-toggle-track')),
        matching: find.byType(DecoratedBox),
      );
      final toggleBefore = decorationColor(track);
      gesture = await tester.startGesture(
        tester.getCenter(find.byType(SgToggle)),
      );
      await tester.pump();
      expect(decorationColor(track), isNot(toggleBefore));
      await gesture.up();
      await tester.pump();

      for (final control in [
        SgCheckbox(value: false, label: 'Remember me', onChanged: _noopBool),
        SgRadio<String>(
          value: 'light',
          groupValue: 'dark',
          label: 'Light',
          onChanged: (_) {},
        ),
      ]) {
        await tester.pumpWidget(sgControlTestApp(child: control));
        gesture = await tester.startGesture(
          tester.getCenter(find.byWidget(control)),
        );
        await tester.pump();
        final pressedCircles = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byWidget(control),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .where(
              (box) =>
                  box.shape == BoxShape.circle &&
                  box.color != null &&
                  (box.color!.a - 0.08).abs() < 0.002,
            );
        expect(pressedCircles, isNotEmpty);
        await gesture.up();
        await tester.pump();
      }
    },
  );

  testWidgets('all shared controls reflow at 200% text without clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        textScaler: const TextScaler.linear(2),
        child: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SgPrimaryButton(
                  label: 'Save changes to this chat',
                  icon: 'paper-plane-tilt',
                  onPressed: _noop,
                ),
                SgTonalButton(
                  label: 'Retry sending the message',
                  onPressed: _noop,
                ),
                SgGhostButton(label: 'Cancel and return', onPressed: _noop),
                SgIconButton(
                  icon: 'magnifying-glass',
                  semanticLabel: 'Search',
                  onPressed: _noop,
                ),
                SgFab(label: 'Compose a new message', onPressed: _noop),
                SgChip(
                  label: 'Unread messages from family',
                  onSelected: _noopBool,
                ),
                SgSegmentedControl<String>(
                  options: const [
                    SgSegment(value: 'low', label: 'Low quality'),
                    SgSegment(value: 'medium', label: 'Medium quality'),
                    SgSegment(value: 'high', label: 'High quality'),
                    SgSegment(value: 'auto', label: 'Automatic'),
                  ],
                  value: 'medium',
                  onChanged: (_) {},
                ),
                const SgTextField(
                  variant: SgTextFieldVariant.search,
                  hintText: 'Search messages',
                  semanticLabel: 'Search',
                ),
                const SgTextField(
                  hintText: 'Display name',
                  helperText: 'Shown to contacts',
                  errorText: 'Enter a valid display name',
                  semanticLabel: 'Display name',
                ),
                SgToggle(
                  value: false,
                  explanation: 'Show previews in chats',
                  onChanged: _noopBool,
                ),
                SgSlider(
                  value: 0.5,
                  onChanged: _noopDouble,
                  semanticLabel: 'Volume',
                ),
                SgCheckbox(
                  value: false,
                  label: 'Back up over Wi-Fi only',
                  onChanged: _noopBool,
                ),
                SgRadio<String>(
                  value: 'dark',
                  groupValue: 'dark',
                  label: 'Dark theme',
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    final searchTarget = find
        .byKey(const ValueKey('sg-text-field-target'))
        .first;
    final searchBox = find.byKey(const ValueKey('sg-text-field-box')).first;
    expect(tester.getSize(searchBox).height, greaterThan(44));
    expect(
      tester.getSize(searchTarget).height,
      greaterThanOrEqualTo(tester.getSize(searchBox).height),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('sg-chip-body')).first).height,
      greaterThan(32),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('sg-segment-0'))).height,
      greaterThan(36),
    );
    expect(tester.getSize(find.byType(SgCheckbox)).height, greaterThan(48));
  });
}
