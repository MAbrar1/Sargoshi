// @summary Widget tests for the ENG-08 debug gallery: every component appears, all themes are selectable, direction and text scale switch, and the gallery stays out of release code.
// SG:ENG-08
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/debug/gallery/sg_gallery.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_chips.dart';
import 'package:sargoshi/shared/sg_error_boundary.dart';
import 'package:sargoshi/shared/sg_feedback.dart';
import 'package:sargoshi/shared/sg_identity.dart';
import 'package:sargoshi/shared/sg_indicators.dart';
import 'package:sargoshi/shared/sg_inputs.dart';
import 'package:sargoshi/shared/sg_logo.dart';
import 'package:sargoshi/shared/sg_messaging.dart';

void main() {
  testWidgets('gallery renders every component family and switches theme', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SgGallery());
    await tester.pump();

    for (final type in <Type>[
      SgPrimaryButton,
      SgTonalButton,
      SgGhostButton,
      SgIconButton,
      SgFab,
      SgChip,
      SgSegmentedControl<bool>,
      SgTextField,
      SgToggle,
      SgSlider,
      SgCheckbox,
      SgRadio<String>,
      SgAvatar,
      SgBadge,
      SgListTile,
      SgCard,
      SgChatBubble,
      SgRuleBadge,
      SgReactionBar,
      SgComposer,
      SgTopAppBar,
      SgBottomNavigation,
      SgNavigationRail,
      SgBottomSheet,
      SgDialog,
      SgSnackbar,
      SgBanner,
      SgAlertCard,
      SgPinPad,
      SgStatRing,
      SgProgress,
      SgSkeleton,
      SgEmptyState,
      SgErrorBoundaryCard,
      SgLogo,
    ]) {
      expect(
        find.byType(type),
        findsWidgets,
        reason: 'Gallery must show $type',
      );
    }
    expect(find.byType(SgChatBubble), findsNWidgets(4));

    for (final themeId in SgTokens.themes.keys) {
      expect(
        find.byKey(ValueKey('sg-gallery-theme-$themeId')),
        findsOneWidget,
        reason: 'Gallery theme chip for $themeId',
      );
    }

    await tester.tap(find.byKey(const ValueKey('sg-gallery-theme-parchment')));
    await tester.pump();
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const ValueKey('sg-gallery-scaffold')),
    );
    expect(scaffold.backgroundColor, SgTokens.themes['parchment']!.bg);
  });

  testWidgets(
    'gallery switches to RTL and 200% text and renders without overflow at 360 dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const SgGallery(
          initialThemeId: 'hc-dark',
          initialRtl: true,
          initialTextScale: 2,
        ),
      );
      await tester.pump();

      final content = tester.element(find.byType(SgGalleryContent));
      expect(Directionality.of(content), TextDirection.rtl);
      expect(MediaQuery.textScalerOf(content).scale(10), 20);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('LTR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LTR'));
      await tester.pump();
      expect(
        Directionality.of(tester.element(find.byType(SgGalleryContent))),
        TextDirection.ltr,
      );
      final hundredPercent = find.descendant(
        of: find.byKey(const ValueKey('sg-gallery-scale')),
        matching: find.textContaining('100'),
      );
      await tester.ensureVisible(hundredPercent);
      await tester.pumpAndSettle();
      await tester.tap(hundredPercent);
      await tester.pump();
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(SgGalleryContent)))
            .scale(10),
        10,
      );
    },
  );

  test('release code does not import the debug gallery', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue);
    final galleryDir = Directory('lib/debug/gallery');
    expect(galleryDir.existsSync(), isTrue);
    final productionDart = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) {
          final path = file.path.replaceAll('\\', '/');
          return !path.contains('lib/debug/gallery/');
        });
    final offenders = <String>[];
    for (final file in productionDart) {
      final text = file.readAsStringSync();
      if (text.contains('debug/gallery') || text.contains('sg_gallery')) {
        offenders.add(file.path);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'The debug gallery must stay out of release code: $offenders',
    );
    final entry = File('lib/debug/gallery/sg_gallery_main.dart');
    expect(entry.existsSync(), isTrue);
    final entryText = entry.readAsStringSync();
    expect(entryText, contains('runApp(const SgGallery())'));
    final mainText = File('lib/main.dart').readAsStringSync();
    expect(mainText, isNot(contains('SgGallery')));
  });
}
