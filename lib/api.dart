import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// Build-time settings. Production (default) hangs off one domain; for a local backend run with
/// --dart-define-from-file=env/local.json.
class Config {
  static const domain = String.fromEnvironment('DOMAIN', defaultValue: 'eventpass.ap.vn');
  static const _api = String.fromEnvironment('API_BASE_URL');

  /// The api-gateway, without a trailing slash.
  static String get apiBase => _api.isNotEmpty ? _api : 'https://$domain/api';

  /// Uploaded images are stored as paths (/event/media/files/…), or with a localhost address on a local backend:
  /// both are read from the host the API is on.
  static String mediaUrl(String url) {
    final u = Uri.tryParse(url);
    if (u == null) return url;
    final api = Uri.parse(apiBase);
    if (!u.hasScheme) return api.resolve(url).toString();
    if (u.host != 'localhost' && u.host != '127.0.0.1') return url;
    return u.replace(scheme: api.scheme, host: api.host, port: api.port).toString();
  }
}

class ApiException implements Exception {
  final int status;
  final Object? data;
  ApiException(this.status, this.data);

  /// NestJS answers `message` as one string or a list of them.
  String? get message {
    final d = data;
    if (d is! Map) return null;
    final m = d['message'];
    if (m is List) return m.join(', ');
    return m is String ? m : null;
  }

  String? get code {
    final d = data;
    return d is Map && d['code'] is String ? d['code'] as String : null;
  }
}

/// At the gate "no signal" and "bad ticket" must never look the same.
String errorText(Object error, String fallback) {
  if (error is ApiException) return error.message ?? fallback;
  return 'Không kết nối được máy chủ — kiểm tra mạng rồi thử lại.';
}

final session = Session();

/// The signed-in gate account, kept in the phone's secure storage.
class Session extends ChangeNotifier {
  static const _key = 'eventpass.checker.auth';
  static const _storage = FlutterSecureStorage();
  J? _data;

  /// Why the server ended the session; shown once on the login screen.
  String? _flash;

  bool get signedIn => _data != null;
  String? get accessToken => _data?['accessToken'] as String?;
  String? get refreshToken => _data?['refreshToken'] as String?;
  String get fullName => asJ(_data?['user'])['fullName'] ?? '';
  String get email => asJ(_data?['user'])['email'] ?? '';

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _key).timeout(const Duration(seconds: 8));
      if (raw != null) _data = asJ(jsonDecode(raw));
    } catch (_) {
      _data = null; // unreadable: sign in again
    }
  }

  Future<void> save(J data) async {
    final first = _data == null;
    _data = data;
    _persist();
    if (first) notifyListeners(); // a refresh only swaps tokens
  }

  Future<void> clear({String? flash}) async {
    _data = null;
    _flash = flash;
    _persist();
    notifyListeners();
  }

  String? takeFlash() {
    final f = _flash;
    _flash = null;
    return f;
  }

  Future<void> _writes = Future.value();

  /// Written in the background, in order: the phone's secure storage can be slow, and signing in must not wait for it.
  void _persist() {
    final value = _data == null ? null : jsonEncode(_data);
    _writes = _writes
        .then((_) => value == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: value))
        .timeout(const Duration(seconds: 15))
        .then((_) {}, onError: (Object e) => debugPrint('Could not store the session: $e'));
  }
}

final api = Api();

class Api {
  final http.Client _http;
  Api([http.Client? client]) : _http = client ?? http.Client();
  static const _timeout = Duration(seconds: 25);

  Future<void> login(String email, String password) async =>
      session.save(asJ(await _anonymous('/user/auth/login', {'email': email, 'password': password, 'area': 'CHECKER'})));

  Future<void> forgotPassword(String email) => _anonymous('/user/auth/forgot-password', {'email': email});

  /// Signs out here at once; the server is told in the background.
  Future<void> logout() async {
    final token = session.refreshToken;
    await session.clear();
    if (token != null) unawaited(_anonymous('/user/auth/logout', {'refreshToken': token}).then((_) {}, onError: (_) {}));
  }

  /// Reads a scanned code: the ticket, its event and its holder. Nothing is marked used.
  Future<ScanLookup> lookup(String code) async => ScanLookup(asJ(await _send('POST', '/ticket/tickets/check-in/preview', {'code': code})));

  /// Admits the holder. Answers when.
  Future<DateTime> checkIn(String code) async =>
      toDate(asJ(await _send('POST', '/ticket/tickets/check-in', {'code': code}))['checkedInAt']) ?? DateTime.now();

  /// Tickets this account admitted, newest first.
  Future<(List<CheckedTicket>, int)> history(int page, int limit) async {
    final res = asJ(await _send('GET', '/ticket/tickets/checked-in/mine?page=$page&limit=$limit'));
    final rows = [for (final t in (res['data'] as List?) ?? const []) CheckedTicket(asJ(t))];
    return (rows, (res['total'] as num?)?.toInt() ?? rows.length);
  }

  final _titles = <String, Future<String>>{};

  /// An event's name, remembered; "Sự kiện" when it can't be read.
  Future<String> eventTitle(String id) => _titles.putIfAbsent(id, () async {
        try {
          return asJ(await _send('GET', '/event/events/$id'))['title'] as String? ?? 'Sự kiện';
        } catch (_) {
          _titles.remove(id); // try again next time
          return 'Sự kiện';
        }
      });

  Uri _uri(String path) => Uri.parse('${Config.apiBase}$path');

  Map<String, String> _headers(String? token) => {
        'accept': 'application/json',
        'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      };

  Future<dynamic> _anonymous(String path, J body) async =>
      _decode(await _http.post(_uri(path), headers: _headers(null), body: jsonEncode(body)).timeout(_timeout));

  Future<dynamic> _send(String method, String path, [J? body]) async {
    Future<http.Response> call(String? token) async {
      final req = http.Request(method, _uri(path))..headers.addAll(_headers(token));
      if (body != null) req.body = jsonEncode(body);
      return http.Response.fromStream(await _http.send(req).timeout(_timeout));
    }

    final token = session.accessToken;
    var res = await call(token);
    if (res.statusCode == 401 && session.signedIn) {
      final fresh = await _refresh(token);
      if (fresh != null) res = await call(fresh);
    }
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    Object? data;
    try {
      if (res.bodyBytes.isNotEmpty) data = jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true));
    } on FormatException {
      data = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    throw ApiException(res.statusCode, data);
  }

  Future<String?>? _refreshing;

  /// Single flight: refresh tokens are single-use, so concurrent 401s share one refresh.
  Future<String?> _refresh(String? failed) {
    if (session.accessToken != failed) return Future.value(session.accessToken);
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<String?> _doRefresh() async {
    final token = session.refreshToken;
    if (token == null) return null;
    try {
      await session.save(asJ(await _anonymous('/user/auth/refresh', {'refreshToken': token})));
      return session.accessToken;
    } on ApiException catch (e) {
      // Only a definitive answer ends the session: a server hiccup must not log the gate out mid-event.
      if (e.status >= 400 && e.status < 500 && e.status != 429) {
        await session.clear(flash: e.code == 'SESSION_REPLACED' ? e.message : 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.');
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
