import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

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

AppError toAppError(Object error) {
  if (error is AppError) return error;
  if (error is SocketException ||
      error is TimeoutException ||
      error is ClientException ||
      error is HttpException ||
      error is AuthRetryableFetchException) {
    return const AppError('network');
  }
  if (error is PostgrestException) {
    if (error.code == 'PGRST301' ||
        error.code == 'PGRST303' ||
        error.message.contains('JWT')) {
      return const AppError('session_expired');
    }
    if (error.code == '42501') return const AppError('not_allowed');
    if (RegExp(r'^[a-z_]+$').hasMatch(error.message)) {
      return AppError(error.message, '${error.details ?? ''}');
    }
    return const AppError('unknown');
  }
  if (error is FunctionException) {
    final details = error.details;
    if (details is Map && details['code'] is String) {
      return AppError(details['code'] as String);
    }
    return AppError(error.status == 401 ? 'session_expired' : 'unknown');
  }
  if (error is StorageException) {
    final status = error.statusCode;
    if (status == '409' || error.message.contains('already exists')) {
      return const AppError('already_exists');
    }
    if (status == '401' || error.message.contains('jwt')) {
      return const AppError('session_expired');
    }
    if (status == '403') return const AppError('not_allowed');
    if (status != null && status.startsWith('5')) {
      return const AppError('network');
    }
    return const AppError('unknown');
  }
  if (error is AuthException) {
    if (error is AuthSessionMissingException) {
      return const AppError('session_expired');
    }
    if (error.statusCode == '429' || error.message.contains('rate_limited')) {
      return const AppError('rate_limited');
    }
    if (error.code == 'phone_exists') return const AppError('phone_taken');
    if (error.code == 'otp_expired' || error.statusCode == '403') {
      return const AppError('wrong_otp');
    }
    return const AppError('unknown');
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
