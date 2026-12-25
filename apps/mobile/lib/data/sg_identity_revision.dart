// @summary Identity revision signal: bumped after sign-up and profile, status or username writes so the home shell reloads saved identity state.
// SG:ACC-06 SG:ACC-10 SG:EXP-06 — shell entry refresh after identity changes.
import 'dart:async';

import 'package:flutter/foundation.dart';

final ValueNotifier<int> sgIdentityRevision = ValueNotifier<int>(0);
final StreamController<int> _sgIdentityRevisionChanges =
    StreamController<int>.broadcast();

/// Marks saved identity state changed and wakes subscribed providers.
void sgBumpIdentityRevision() {
  sgIdentityRevision.value++;
  _sgIdentityRevisionChanges.add(sgIdentityRevision.value);
}

/// Stream of revision numbers starting with the current value.
Stream<int> sgIdentityRevisionStream() async* {
  yield sgIdentityRevision.value;
  yield* _sgIdentityRevisionChanges.stream;
}
