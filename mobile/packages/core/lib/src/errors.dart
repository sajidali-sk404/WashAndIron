import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;

/// Every failure the apps show. [code] is stable and is translated in `l10n`.
class AppError implements Exception {
  const AppError(this.code, [this.detail = '']);
  final String code;

  /// For decisions in code, never shown to people.
  final String detail;

  bool get isNetwork => code == 'network';

  @override
  String toString() => 'AppError($code)';
}

String errorCode(Object error) =>
    error is AppError ? error.code : toAppError(error).code;

/// The server's codes, under the names the apps already translate.
String appCode(String code) => switch (code) {
  'bad_code' => 'wrong_otp',
  'too_many_codes' => 'rate_limited',
  'signed_out' => 'session_expired',
  'internal_error' => 'unknown',
  _ => code,
};

AppError toAppError(Object error) {
  if (error is AppError) return error;
  if (error is SocketException ||
      error is TimeoutException ||
      error is ClientException ||
      error is HttpException ||
      error is WebSocketException) {
    return const AppError('network');
  }
  return const AppError('unknown');
}

/// Runs a backend call with a time limit and turns failures into [AppError].
Future<T> guard<T>(
  Future<T> Function() run, {
  Duration limit = const Duration(seconds: 20),
}) async {
  try {
    return await run().timeout(limit);
  } catch (error, stack) {
    Error.throwWithStackTrace(toAppError(error), stack);
  }
}
