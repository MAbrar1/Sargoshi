// @summary Redacting Sargoshi logger; records typed error codes without message content or secrets.
// SG:PRF-08 — error boundaries log a typed error code and kind for diagnosis without user content.
import 'dart:developer' as developer;

import '../errors/sg_error.dart';

abstract final class SgLog {
  static void error(String event, SgAppError error) {
    developer.log(
      'event=$event kind=${error.kind.name} code=${error.code}',
      name: 'sargoshi.error',
      level: 1000,
    );
  }

  static void report(String event, SgAppError error) {
    developer.log(
      'event=$event report=true kind=${error.kind.name} code=${error.code}',
      name: 'sargoshi.error',
      level: 900,
    );
  }
}
