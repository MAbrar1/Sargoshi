// @summary Riverpod providers for the database runtime, repair state and pending ALR-25 alert used by app startup, /repair and future settings screens.
// SG:ENG-27 — the runtime provider is supplied by main.dart; tests and the shell preview see an idle state when no runtime is attached.
// SG:ALR-25 — drives the next-open warning sheet from the persisted pending alert.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sg_database_health.dart';
import 'sg_database_runtime.dart';

final sgDatabaseRuntimeProvider = Provider<SgDatabaseRuntime?>((ref) => null);

final ValueNotifier<SgRepairState> _idleRepairState =
    ValueNotifier<SgRepairState>(const SgRepairState.idle());
final ValueNotifier<SgDatabaseAlert?> _noAlert =
    ValueNotifier<SgDatabaseAlert?>(null);

final sgRepairStateProvider = Provider<ValueListenable<SgRepairState>>((ref) {
  final runtime = ref.watch(sgDatabaseRuntimeProvider);
  return runtime?.repairState ?? _idleRepairState;
});

final sgDatabaseAlertProvider =
    Provider<ValueListenable<SgDatabaseAlert?>>((ref) {
      final runtime = ref.watch(sgDatabaseRuntimeProvider);
      return runtime?.pendingAlert ?? _noAlert;
    });
