// @summary Alert definitions and actions for account lifecycle alerts ALR-01, ALR-03, ALR-04, ALR-07 and ALR-12, plus the locked-device lost-phone actions for journeys JNY-05 and JNY-11.
// SG:ALR-01 — new device linked alert metadata and Review device / This wasn't me actions.
// SG:ALR-03 — sign-in code requested alert metadata and This was me / This wasn't me actions.
// SG:ALR-04 — wrong Vault or app PIN 3 times alert metadata and Try later / Reset actions.
// SG:ALR-07 — registration lock or recovery key changed alert metadata and Review / This wasn't me actions.
// SG:ALR-12 — invite or call link about to expire alert metadata and Make a new link action.
// SG:JNY-05 — lost phone journeys: remote sign-out and thief-with-unlocked-phone actions.
// SG:JNY-10 — delete account journey steps.
// SG:JNY-11 — lost phone remote wipe journey: owner wipes from another device, wiped device reconnects.
import 'sg_database_runtime.dart';

/// User actions offered by lifecycle alerts. SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12
enum SgLifecycleAlertAction {
  reviewDevice,
  thisWasntMe,
  thisWasMe,
  tryLater,
  reset,
  review,
  makeNewLink,
}

/// One lifecycle alert definition from `alerts.csv`.
class SgLifecycleAlertSpec {
  const SgLifecycleAlertSpec({
    required this.id,
    required this.severity,
    required this.titleKey,
    required this.bodyKey,
    required this.actions,
  });

  final String id;
  final String severity;
  final String titleKey;
  final String bodyKey;
  final List<SgLifecycleAlertAction> actions;
}

const Map<String, SgLifecycleAlertSpec> _specs = <String, SgLifecycleAlertSpec>{
  'ALR-01': SgLifecycleAlertSpec(
    id: 'ALR-01',
    severity: 'critical',
    titleKey: 'alr01Title',
    bodyKey: 'alr01Body',
    actions: <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.reviewDevice,
      SgLifecycleAlertAction.thisWasntMe,
    ],
  ),
  'ALR-03': SgLifecycleAlertSpec(
    id: 'ALR-03',
    severity: 'warning',
    titleKey: 'alr03Title',
    bodyKey: 'alr03Body',
    actions: <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.thisWasMe,
      SgLifecycleAlertAction.thisWasntMe,
    ],
  ),
  'ALR-04': SgLifecycleAlertSpec(
    id: 'ALR-04',
    severity: 'critical',
    titleKey: 'alr04Title',
    bodyKey: 'alr04Body',
    actions: <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.tryLater,
      SgLifecycleAlertAction.reset,
    ],
  ),
  'ALR-07': SgLifecycleAlertSpec(
    id: 'ALR-07',
    severity: 'critical',
    titleKey: 'alr07Title',
    bodyKey: 'alr07Body',
    actions: <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.review,
      SgLifecycleAlertAction.thisWasntMe,
    ],
  ),
  'ALR-12': SgLifecycleAlertSpec(
    id: 'ALR-12',
    severity: 'info',
    titleKey: 'alr12Title',
    bodyKey: 'alr12Body',
    actions: <SgLifecycleAlertAction>[SgLifecycleAlertAction.makeNewLink],
  ),
};

/// Returns the alert definition for [alertId], or null for other alerts.
SgLifecycleAlertSpec? sgLifecycleAlertSpec(String alertId) => _specs[alertId];

/// Records one lifecycle alert row in the encrypted database.
/// SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12
Future<void> sgRecordLifecycleAlert(
  SgDatabaseRuntime runtime,
  String alertId, {
  String? detailJson,
}) async {
  final spec = sgLifecycleAlertSpec(alertId);
  if (spec == null) return;
  await runtime.recordSecurityAlert(
    alertId: spec.id,
    severity: spec.severity,
    titleKey: spec.titleKey,
    bodyKey: spec.bodyKey,
    detailJson: detailJson,
  );
}

/// Lost-phone journey steps: owner signs out the lost device from another
/// device, then the wiped device reconnects. SG:JNY-05 SG:JNY-11
abstract final class SgLostPhoneJourney {
  static const List<String> remoteSignOutSteps = <String>[
    'Open Devices on a trusted device',
    'Select the lost device and sign out or wipe',
    'Confirm with biometrics',
  ];
  static const List<String> reconnectSteps = <String>[
    'Wiped device shows the wiped notice on next open',
    'Sign in again with a code or recovery key',
    'Link the device again with approval',
  ];
}

/// Delete account journey steps. SG:JNY-10
abstract final class SgDeleteAccountJourney {
  static const List<String> steps = <String>[
    'Review what will disappear',
    'Request an encrypted copy of your data',
    'Confirm deletion and keep the 7-day undo window',
  ];
}
