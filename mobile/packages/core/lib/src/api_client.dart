import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'errors.dart';
import 'models.dart';
import 'platform.dart';

/// The one connection to the backend in `cloudflare/`: the session, the calls,
/// file uploads and live updates. Never holds a secret key.
class ApiClient {
  ApiClient(String url, {LocalStore? store, http.Client? client})
    : base = Uri.parse(url),
      _store = store ?? MemoryStore(),
      _http = client ?? http.Client() {
    final saved = _store.read(_key);
    if (saved != null) {
      final j = jsonDecode(saved) as Json;
      _token = j['token'] as String?;
      _userId = j['user'] as String?;
    }
  }

  static const _key = 'session';
  final Uri base;
  final LocalStore _store;
  final http.Client _http;
  final _users = StreamController<String?>.broadcast();
  String? _token;
  String? _userId;

  String? get token => _token;
  String? get userId => _userId;
  Stream<String?> get userChanges => _users.stream;

  Uri url(String path) => base.replace(path: path);

  Future<void> saveSession(String token, String userId) async {
    _token = token;
    _userId = userId;
    await _store.write(_key, jsonEncode({'token': token, 'user': userId}));
    _users.add(userId);
  }

  /// Forgets the session on this phone, which also works offline.
  Future<void> forget() async {
    if (_token == null) return;
    _token = null;
    _userId = null;
    await _store.write(_key, null);
    _users.add(null);
  }

  /// One POST. Returns the reply's `data`, or throws an [AppError] with a
  /// stable code. [anonymous] leaves the session out.
  Future<Object?> post(
    String path, [
    Json body = const {},
    bool anonymous = false,
  ]) async {
    final token = anonymous ? null : _token;
    final response = await _http.post(
      url(path),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
    final Json reply;
    try {
      reply = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    } on FormatException {
      throw AppError(response.statusCode >= 500 ? 'network' : 'unknown');
    }
    final error = reply['error'] as Json?;
    if (error == null) return reply['data'];
    final code = error['code'] as String;
    // The server no longer knows this session.
    if (code == 'signed_out' && token == _token) await forget();
    throw AppError(appCode(code), '${error['detail'] ?? ''}');
  }

  Future<T> rpc<T>(String name, [Json params = const {}]) async =>
      await post('/rpc/$name', params) as T;

  /// Never overwrites: a file that is already there answers `already_exists`.
  Future<void> upload(
    String path,
    Uint8List bytes, {
    required String contentType,
    Map<String, String> headers = const {},
  }) async {
    final response = await _http.put(
      url('/files/$path'),
      headers: {
        'Content-Type': contentType,
        if (_token != null) 'Authorization': 'Bearer $_token',
        ...headers,
      },
      body: bytes,
    );
    if (response.statusCode == 200) return;
    throw AppError(switch (response.statusCode) {
      401 => 'session_expired',
      403 => 'not_allowed',
      409 => 'already_exists',
      >= 500 => 'network',
      _ => 'unknown',
    });
  }

  /// An event for every change this person may see. Reconnects by itself.
  Stream<void> changes() {
    late final StreamController<void> controller;
    WebSocket? socket;
    Timer? retry;
    var closed = false;
    Future<void> connect() async {
      final token = _token;
      if (closed || token == null) return;
      try {
        socket = await WebSocket.connect(
          url('/live')
              .replace(scheme: base.scheme == 'https' ? 'wss' : 'ws')
              .toString(),
          protocols: ['bearer', token],
        );
        if (closed) return unawaited(socket!.close());
        socket!.pingInterval = const Duration(seconds: 30);
        // After a reconnect something may have been missed.
        controller.add(null);
        socket!.listen(
          (_) => controller.add(null),
          onDone: () => retry = Timer(const Duration(seconds: 5), connect),
          onError: (Object _) {},
        );
      } on Object {
        retry = Timer(const Duration(seconds: 10), connect);
      }
    }

    controller = StreamController<void>(
      onListen: () => unawaited(connect()),
      onCancel: () {
        closed = true;
        retry?.cancel();
        // Not awaited: closing must not wait for the server.
        unawaited(socket?.close());
      },
    );
    return controller.stream;
  }
}
