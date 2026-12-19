// @summary Foldable posture detection from display features: flat, book (vertical hinge) and tabletop (horizontal hinge).
// SG:ENG-06 — foldable postures come from real hinge bounds, not from a device model list.
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart' show Size;

enum SgFoldPosture { flat, book, tabletop }

/// Reads hinge/fold features from MediaQuery. A tall narrow hinge gives book posture; a wide flat hinge gives tabletop.
SgFoldPosture detectFoldPosture({
  required Size size,
  required List<DisplayFeature> displayFeatures,
}) {
  if (size.isEmpty) return SgFoldPosture.flat;
  for (final feature in displayFeatures) {
    if (feature.type == DisplayFeatureType.unknown ||
        feature.type == DisplayFeatureType.cutout ||
        feature.state == DisplayFeatureState.postureFlat) {
      continue;
    }
    final bounds = feature.bounds;
    if (bounds.isEmpty) continue;
    final verticalHinge = bounds.height >= bounds.width;
    if (verticalHinge && bounds.height >= size.height * 0.5) {
      return SgFoldPosture.book;
    }
    if (!verticalHinge && bounds.width >= size.width * 0.5) {
      return SgFoldPosture.tabletop;
    }
  }
  return SgFoldPosture.flat;
}
