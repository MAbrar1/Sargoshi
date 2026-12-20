// @summary Tests for the ENG-08 golden harness: the five-width LTR and RTL matrix, and a real one-pixel mismatch failure check.
// SG:ENG-08
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_chips.dart';

import 'sg_golden_harness.dart';

Widget _sample(bool rtl) {
  return Padding(
    padding: EdgeInsets.all(SgTokens.space[3]),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SgPrimaryButton(label: rtl ? 'محفوظ کریں' : 'Save', onPressed: () {}),
        SizedBox(height: SgTokens.space[1]),
        SgChip(
          label: rtl ? 'ان پڑھے' : 'Unread',
          selected: true,
          onSelected: (_) {},
        ),
      ],
    ),
  );
}

Future<Uint8List> _captureHarnessPng(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(sgGoldenRootKey),
  );
  final image = await boundary.toImage(pixelRatio: 1);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<Uint8List> _mutateOnePixel(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final source = frame.image;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImage(source, ui.Offset.zero, ui.Paint());
  canvas.drawRect(
    ui.Rect.fromLTWH(1, 1, 1, 1),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  final picture = recorder.endRecording();
  final mutated = await picture.toImage(source.width, source.height);
  final data = await mutated.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  sgGoldenMatrix(
    name: 'harness',
    childBuilder: _sample,
    goldenDirectory: 'goldens/harness',
  );

  testWidgets('harness golden comparator fails on a one-pixel change', (
    tester,
  ) async {
    await pumpSgGolden(
      tester,
      child: const SizedBox(
        width: 120,
        height: 80,
        child: ColoredBox(color: Color(0xFF20254A)),
      ),
      width: 200,
      viewportHeight: 160,
    );
    final captured = await tester.runAsync(() async {
      final original = await _captureHarnessPng(tester);
      final mutated = await _mutateOnePixel(original);
      expect(mutated, isNot(equals(original)));
      final temp = await Directory.systemTemp.createTemp('sg_golden_one_pixel');
      addTearDown(() => temp.delete(recursive: true));
      final testFile = File('${temp.path}/harness_test.dart')
        ..writeAsStringSync('');
      File('${temp.path}/golden.png').writeAsBytesSync(original);
      final comparator = LocalFileComparator(Uri.file(testFile.path));
      final same = await comparator.compare(original, Uri.parse('golden.png'));
      Object? mismatch;
      try {
        await comparator.compare(mutated, Uri.parse('golden.png'));
      } catch (error) {
        mismatch = error;
      }
      return (same: same, mismatch: mismatch);
    });
    expect(
      captured!.same,
      isTrue,
      reason: 'The unchanged harness image must pass the comparator.',
    );
    expect(
      captured.mismatch,
      isA<FlutterError>(),
      reason: 'One changed pixel must fail the golden comparator.',
    );
  });
}
