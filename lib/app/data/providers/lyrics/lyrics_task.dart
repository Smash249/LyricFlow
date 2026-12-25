import 'dart:async';
import 'dart:io';

/// A playback lookup and a sidebar search have independent cancellation scopes.
class LyricsTask {
  _Connections? _active;

  // Propagate the pool through asynchronous provider and candidate callbacks.
  static _Connections? get _current => Zone.current[_Connections];
  static bool get cancelled => _current?.closed ?? false;

  static Future<T> withClient<T>(Future<T> Function(HttpClient) send) async {
    final pool = _current;
    if (pool != null) return send(pool.client);
    final temporary = _Connections();
    try {
      return await send(temporary.client);
    } finally {
      temporary.close();
    }
  }

  Future<T> run<T>(Future<T> Function() operation) async {
    cancel();
    final pool = _active = _Connections();
    try {
      return await runZoned(operation, zoneValues: {_Connections: pool});
    } finally {
      pool.close();
      if (identical(pool, _active)) _active = null;
    }
  }

  void cancel() {
    _active?.close();
    _active = null;
  }
}

class _Connections {
  HttpClient? _client;
  bool closed = false;

  HttpClient get client {
    if (closed) throw const HttpException('Lyrics lookup cancelled');
    return _client ??= HttpClient()
      ..userAgent = 'LyricFlow/1.0 (macOS desktop lyrics)'
      ..connectionTimeout = const Duration(seconds: 7);
  }

  void close() {
    closed = true;
    _client?.close(force: true);
    _client = null;
  }
}
