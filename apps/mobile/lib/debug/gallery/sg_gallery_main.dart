// @summary Debug-only entry point for the Sargoshi component gallery; run with flutter run -t lib/debug/gallery/sg_gallery_main.dart. Never imported by the release app.
// SG:ENG-08
import 'package:material_ui/material_ui.dart';

import 'sg_gallery.dart';

void main() {
  runApp(const SgGallery());
}
