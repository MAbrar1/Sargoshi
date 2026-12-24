// @summary Riverpod access to the generated settings catalogue and the override store.
// SG:ENG-29 — exposes the generated settings engine and a shared override store to later settings screens.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'generated/sg_settings_catalog.g.dart';

/// The generated CSV settings catalogue (276 settings).
final sgSettingsCatalogProvider = Provider<List<SgSettingDefinition>>(
  (ref) => sgSettingDefinitions,
);

/// Shared override store for global, chat, contact and device overrides.
final sgSettingOverridesProvider = Provider<SgSettingOverrides>(
  (ref) => SgSettingOverrides(),
);
