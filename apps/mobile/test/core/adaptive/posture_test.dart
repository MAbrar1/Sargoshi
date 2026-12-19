// @summary Tests for foldable posture detection from display features.
// SG:ENG-06
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/adaptive/sg_posture.dart';

void main() {
  test('no display feature gives flat posture', () {
    expect(
      detectFoldPosture(size: const Size(840, 640), displayFeatures: const []),
      SgFoldPosture.flat,
    );
  });

  test('a full-height vertical hinge gives book posture', () {
    const hinge = DisplayFeature(
      bounds: Rect.fromLTWH(419, 0, 2, 640),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    );
    expect(
      detectFoldPosture(
        size: const Size(840, 640),
        displayFeatures: const [hinge],
      ),
      SgFoldPosture.book,
    );
  });

  test('a full-width horizontal hinge gives tabletop posture', () {
    const hinge = DisplayFeature(
      bounds: Rect.fromLTWH(0, 319, 840, 2),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    );
    expect(
      detectFoldPosture(
        size: const Size(840, 640),
        displayFeatures: const [hinge],
      ),
      SgFoldPosture.tabletop,
    );
  });

  test('a flat-state hinge does not force book or tabletop posture', () {
    const flatHinge = DisplayFeature(
      bounds: Rect.fromLTWH(419, 0, 2, 640),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.postureFlat,
    );
    expect(
      detectFoldPosture(
        size: const Size(840, 640),
        displayFeatures: const [flatHinge],
      ),
      SgFoldPosture.flat,
    );
  });

  test('cutouts, unknown features and tiny folds do not change posture', () {
    const cutout = DisplayFeature(
      bounds: Rect.fromLTWH(400, 0, 40, 30),
      type: DisplayFeatureType.cutout,
      state: DisplayFeatureState.unknown,
    );
    const smallFold = DisplayFeature(
      bounds: Rect.fromLTWH(0, 0, 20, 20),
      type: DisplayFeatureType.fold,
      state: DisplayFeatureState.unknown,
    );
    expect(
      detectFoldPosture(
        size: const Size(840, 640),
        displayFeatures: const [cutout, smallFold],
      ),
      SgFoldPosture.flat,
    );
  });
}
