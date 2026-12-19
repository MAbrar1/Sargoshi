// @summary Typed Sargoshi errors and results; maps UI, native and FFI failures into one error model.
// SG:PRF-08 — native and FFI errors map to typed results; a failed widget reports a typed UI error.
import 'package:flutter/foundation.dart';

enum SgErrorKind { ui, native, ffi, unknown }

class SgAppError implements Exception {
  const SgAppError({
    required this.kind,
    required this.code,
    required this.summary,
  });

  final SgErrorKind kind;
  final String code;
  final String summary;

  factory SgAppError.fromUi(FlutterErrorDetails details) => SgAppError(
    kind: SgErrorKind.ui,
    code: 'ui.build',
    summary: details.exceptionAsString(),
  );

  factory SgAppError.fromNative(Object error, {String code = 'native.error'}) =>
      SgAppError(
        kind: SgErrorKind.native,
        code: code,
        summary: error.toString(),
      );

  factory SgAppError.fromFfi(Object error, {String code = 'ffi.error'}) =>
      SgAppError(kind: SgErrorKind.ffi, code: code, summary: error.toString());

  @override
  String toString() => 'SgAppError(${kind.name}: $code)';
}

sealed class SgResult<T> {
  const SgResult();
}

final class SgOk<T> extends SgResult<T> {
  const SgOk(this.value);

  final T value;
}

final class SgErr<T> extends SgResult<T> {
  const SgErr(this.error);

  final SgAppError error;
}

abstract final class SgErrorMapper {
  static SgAppError mapError(Object error, {required SgErrorKind kind}) {
    if (error is SgAppError) return error;
    return switch (kind) {
      SgErrorKind.native => SgAppError.fromNative(error),
      SgErrorKind.ffi => SgAppError.fromFfi(error),
      SgErrorKind.ui => SgAppError(
        kind: SgErrorKind.ui,
        code: 'ui.error',
        summary: error.toString(),
      ),
      SgErrorKind.unknown => SgAppError(
        kind: SgErrorKind.unknown,
        code: 'unknown.error',
        summary: error.toString(),
      ),
    };
  }

  static SgResult<T> guard<T>(T Function() body, {required SgErrorKind kind}) {
    try {
      return SgOk(body());
    } catch (error) {
      return SgErr(mapError(error, kind: kind));
    }
  }

  static Future<SgResult<T>> guardAsync<T>(
    Future<T> Function() body, {
    required SgErrorKind kind,
  }) async {
    try {
      return SgOk(await body());
    } catch (error) {
      return SgErr(mapError(error, kind: kind));
    }
  }
}
