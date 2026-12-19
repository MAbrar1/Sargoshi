// @summary Superwall paywall bootstrap: configures the SDK from build-time public keys, tracks verified readiness and exposes the Upgrade button that opens the campaign_trigger paywall.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/generated/app_localizations.dart';
import 'package:superwallkit_flutter/superwallkit_flutter.dart';

/// True only after Superwall reports the configured status for this launch.
final ValueNotifier<bool> superwallReady = ValueNotifier<bool>(false);

/// Configures Superwall once at startup for the current mobile platform.
void configureSuperwall() {
  if (kIsWeb) return;
  final key = switch (defaultTargetPlatform) {
    TargetPlatform.iOS => const String.fromEnvironment('SUPERWALL_IOS_API_KEY'),
    TargetPlatform.android => const String.fromEnvironment(
      'SUPERWALL_ANDROID_API_KEY',
    ),
    _ => '',
  };
  if (key.length <= 3 || !key.startsWith('pk_')) return;
  try {
    final options = SuperwallOptions();
    if (kDebugMode) {
      options.testModeBehavior = TestModeBehavior.always;
    }
    Superwall.configure(
      key,
      options: options,
      completion: () async {
        try {
          superwallReady.value =
              await Superwall.shared.getConfigurationStatus() ==
              ConfigurationStatus.configured;
        } catch (_) {
          // Readiness stays false when the status check fails.
        }
      },
    );
  } catch (_) {
    superwallReady.value = false;
  }
}

/// Opens the campaign_trigger paywall. It gates nothing and keeps the app usable
/// when Superwall is not configured.
class SuperwallUpgradeButton extends StatelessWidget {
  const SuperwallUpgradeButton({super.key});

  Future<void> _onPressed() async {
    try {
      await Superwall.shared.registerPlacement('campaign_trigger');
    } catch (_) {
      // Keep the app usable when the paywall cannot open.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: superwallReady,
      builder: (context, ready, _) => TextButton(
        onPressed: ready ? () => unawaited(_onPressed()) : null,
        child: Text(
          Localizations.of<SgLocalizations>(context, SgLocalizations)
                  ?.upgradeButtonLabel ??
              'Upgrade',
        ),
      ),
    );
  }
}
