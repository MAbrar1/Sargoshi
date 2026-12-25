// @summary Riverpod providers for the sign-up flow: gateway API, encrypted local store and SMS Retriever bridge.
// SG:ACC-01 — real gateway client and SMS Retriever bridge used by the sign-up screens.
// SG:ACC-21 — local age profile store for the age gate.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sg_database_providers.dart';
import '../../../data/sg_signup_api.dart';
import '../../../data/sg_signup_store.dart';
import '../../../platform/sg_crypto_bridge.dart';
import '../../../platform/sg_sms_retriever.dart';

final sgSignupApiProvider = Provider<SgSignupApi>((ref) {
  final api = SgGatewaySignupApi(crypto: const SgCryptoBridge());
  ref.onDispose(api.close);
  return api;
});

final sgSignupStoreProvider = Provider<SgSignupStore?>((ref) {
  final runtime = ref.read(sgDatabaseRuntimeProvider);
  return runtime == null ? null : RuntimeSgSignupStore(runtime);
});

final sgSmsRetrieverProvider = Provider<SgSmsRetriever>((ref) {
  final retriever = MethodChannelSgSmsRetriever();
  ref.onDispose(retriever.dispose);
  return retriever;
});
