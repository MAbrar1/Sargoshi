// @summary Identity revision signal: bumped after sign-up and profile, status or username writes so the home shell reloads saved identity state.
// SG:ACC-06 SG:ACC-10 SG:EXP-06 — shell entry refresh after identity changes.
import 'dart:async';

final StreamController<int> _changes = StreamController<int>.broadcast();
var _revision = 0;

/// Marks saved identity state changed and wakes subscribed providers.
void sgBumpIdentityRevision() {
  _revision++;
  _changes.add(_revision);
}

/// Stream of revision numbers starting with the current value.
Stream<int> sgIdentityRevisionStream() async* {
  yield _revision;
  yield* _changes.stream;
}
