/// Qalamix online API client (Contabo backend).
///
/// Talks to https://api.traceverisys.com/api/qalamix over `dart:io`
/// HttpClient — no new pub dependency, so the APK gains no weight.
/// Every response is parsed defensively with manual `fromJson`
/// factories (same house pattern as the rest of the app); nothing here
/// throws on a malformed payload, it throws [QalamixApiException]
/// with a human-readable message instead.
///
/// The backend is built in parallel — this client codes against the
/// agreed contract, it does not assume any endpoint is live yet.
/// All calls are best-effort from the caller's side: the app works
/// fully offline and treats the server as an enhancement, never a
/// requirement (see [QalamixSession]).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Base URL of the Qalamix backend (no trailing slash).
const String qalamixApiBaseUrl = 'https://api.traceverisys.com';

/// Error thrown for API failures: non-2xx status, a timeout, or a
/// payload that does not match the contract. [message] is safe to show
/// to the user; [statusCode] is null for transport errors.
class QalamixApiException implements Exception {
  const QalamixApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'QalamixApiException($statusCode): $message';
}

/// Minimal transport so tests can inject a fake without a socket.
/// The production implementation is [_HttpClientTransport].
abstract class QalamixTransport {
  /// JSON request. Returns (statusCode, decoded body as text).
  Future<(int, String)> request(
    Uri uri, {
    String method = 'GET',
    Map<String, String>? headers,
    String? body,
  });

  /// Binary download. Returns (statusCode, bytes).
  Future<(int, List<int>)> download(
    Uri uri, {
    Map<String, String>? headers,
  });
}

class _HttpClientTransport implements QalamixTransport {
  @override
  Future<(int, String)> request(
    Uri uri, {
    String method = 'GET',
    Map<String, String>? headers,
    String? body,
  }) async {
    final client = HttpClient();
    try {
      final req = await client
          .openUrl(method, uri)
          .timeout(const Duration(seconds: 15));
      headers?.forEach(req.headers.set);
      if (body != null) req.write(body);
      final res = await req.close().timeout(const Duration(seconds: 20));
      final text = await res.transform(utf8.decoder).join();
      return (res.statusCode, text);
    } finally {
      client.close();
    }
  }

  @override
  Future<(int, List<int>)> download(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    final client = HttpClient();
    try {
      final req = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      headers?.forEach(req.headers.set);
      final res = await req.close().timeout(const Duration(seconds: 60));
      final bytes = await res.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      return (res.statusCode, bytes);
    } finally {
      client.close();
    }
  }
}

/// Logged-in user, as returned by /auth/* and /me.
class QalamixUser {
  const QalamixUser({
    required this.id,
    required this.name,
    required this.email,
    required this.premium,
    this.premiumUntil,
  });

  factory QalamixUser.fromJson(Map<String, dynamic> json) {
    return QalamixUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      premium: json['premium'] == true,
      premiumUntil: json['premiumUntil'] == null
          ? null
          : DateTime.tryParse(json['premiumUntil'].toString()),
    );
  }

  final String id;
  final String name;
  final String email;

  /// Server premium flag.
  final bool premium;

  /// When premium lapses, or null for a non-expiring grant.
  final DateTime? premiumUntil;

  /// True only while the server flag is set AND the grant has not
  /// expired. A premium user whose grant lapsed is a free user.
  bool get isPremiumActive {
    if (!premium) return false;
    final until = premiumUntil;
    if (until == null) return true;
    return until.isAfter(DateTime.now());
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'premium': premium,
        if (premiumUntil != null)
          'premiumUntil': premiumUntil!.toIso8601String(),
      };

  @override
  String toString() => 'QalamixUser($email, premium=$premium)';
}

/// Result of a successful register / login call.
class QalamixAuthResult {
  const QalamixAuthResult({required this.token, required this.user});

  factory QalamixAuthResult.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    return QalamixAuthResult(
      token: json['token']?.toString() ?? '',
      user: userJson is Map<String, dynamic>
          ? QalamixUser.fromJson(userJson)
          : const QalamixUser(id: '', name: '', email: '', premium: false),
    );
  }

  final String token;
  final QalamixUser user;
}

/// One admin announcement.
class QalamixAnnouncement {
  const QalamixAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    this.createdAt,
  });

  factory QalamixAnnouncement.fromJson(Map<String, dynamic> json) {
    return QalamixAnnouncement(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'].toString()),
    );
  }

  final String id;
  final String title;
  final String body;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'body': body,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };
}

/// Signed download link for a premium template.
///
/// GET the template's `fileUrl` (the signed-url endpoint) with a
/// Bearer token returns this: `{url, expiresAt, expiresIn}`. The
/// `url` carries its signature in the query string, so the follow-up
/// GET needs NO auth header — and it must happen within 5 minutes
/// (`expiresIn` seconds), after which the link is dead and a fresh
/// one has to be requested. Never cache the signed URL itself, only
/// the downloaded file.
class QalamixSignedUrl {
  const QalamixSignedUrl({
    required this.url,
    this.expiresAt,
    this.expiresIn,
  });

  factory QalamixSignedUrl.fromJson(Map<String, dynamic> json) {
    return QalamixSignedUrl(
      url: json['url']?.toString() ?? '',
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.tryParse(json['expiresAt'].toString()),
      expiresIn: json['expiresIn'] is num
          ? (json['expiresIn'] as num).toInt()
          : int.tryParse(json['expiresIn']?.toString() ?? ''),
    );
  }

  /// The signed file URL (signature in the query string).
  final String url;
  final DateTime? expiresAt;

  /// Seconds until the link expires (5 minutes = 300).
  final int? expiresIn;
}

/// One server template. `isPremium` decides the lock in the app:
/// free users see the template with a lock and get the paywall prompt;
/// premium users open it. `enabled == false` hides it everywhere.
///
/// Download shape (verified live 3 Dec 2026):
/// * Free (`isPremium == false`): `fileUrl` is the file itself —
///   GET it directly, no auth. `thumbnailUrl` is the same file.
/// * Premium: `thumbnailUrl` is null (locked placeholder, no preview
///   of the real file) and `fileUrl` is NOT the file — it is the
///   signed-url endpoint. GET it with `Authorization: Bearer <token>`
///   to receive `{url, expiresAt, expiresIn}`, then GET `url` with
///   no auth header within 5 minutes. A direct download without a
///   valid signed link returns 403.
class QalamixRemoteTemplate {
  const QalamixRemoteTemplate({
    required this.id,
    required this.name,
    required this.category,
    this.thumbnailUrl,
    this.fileUrl,
    required this.isPremium,
    required this.enabled,
  });

  factory QalamixRemoteTemplate.fromJson(Map<String, dynamic> json) {
    return QalamixRemoteTemplate(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Templates',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      fileUrl: json['fileUrl']?.toString(),
      isPremium: json['isPremium'] == true,
      enabled: json['enabled'] != false,
    );
  }

  final String id;
  final String name;
  final String category;
  final String? thumbnailUrl;
  final String? fileUrl;
  final bool isPremium;
  final bool enabled;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'category': category,
        if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
        if (fileUrl != null) 'fileUrl': fileUrl,
        'isPremium': isPremium,
        'enabled': enabled,
      };
}

/// One server sticker.
class QalamixRemoteSticker {
  const QalamixRemoteSticker({
    required this.id,
    required this.name,
    required this.category,
    this.thumbnailUrl,
    this.fileUrl,
    required this.enabled,
  });

  factory QalamixRemoteSticker.fromJson(Map<String, dynamic> json) {
    return QalamixRemoteSticker(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Stickers',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      fileUrl: json['fileUrl']?.toString(),
      enabled: json['enabled'] != false,
    );
  }

  final String id;
  final String name;
  final String category;
  final String? thumbnailUrl;
  final String? fileUrl;
  final bool enabled;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'category': category,
        if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
        if (fileUrl != null) 'fileUrl': fileUrl,
        'enabled': enabled,
      };
}

/// True when [json] looks like a layered-template design payload
/// (GET /api/qalamix/templates/:id/design): a `page` map holding
/// the canvas size / background, plus a non-empty TOP-level
/// `layers` list (the layers are siblings of `page`, not inside
/// it). Used by [QalamixApi.templateDesign] and by the session's
/// design cache, so both agree on "usable".
bool qalamixIsTemplateDesignJson(Map<String, dynamic> json) {
  final page = json['page'];
  if (page is! Map) return false;
  final layers = json['layers'];
  return layers is List && layers.isNotEmpty;
}

/// Thin client for the Qalamix backend. One instance per app is
/// enough; pass a fake [QalamixTransport] in tests.
class QalamixApi {
  QalamixApi({
    this.baseUrl = qalamixApiBaseUrl,
    QalamixTransport? transport,
  }) : _transport = transport ?? _HttpClientTransport();

  final String baseUrl;
  final QalamixTransport _transport;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Resolves a URL the server returned: absolute URLs pass through,
  /// relative paths are resolved against the API base.
  Uri? resolveUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return Uri.tryParse('$baseUrl$path');
  }

  Map<String, String> _authHeaders(String? token) => <String, String>{
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty)
          'Authorization': 'Bearer $token',
      };

  /// Pulls a human message out of an error body, or [fallback].
  static String extractErrorMessage(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'] ?? decoded['error'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } catch (_) {}
    return fallback;
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    String? token,
  }) async {
    late (int, String) result;
    try {
      result = await _transport.request(
        _uri(path),
        headers: _authHeaders(token),
      );
    } on TimeoutException {
      throw const QalamixApiException(
        'Server took too long to respond. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, text) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        extractErrorMessage(text, 'Server error ($status).'),
        statusCode: status,
      );
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const QalamixApiException('Unexpected server response.');
    } on FormatException {
      throw const QalamixApiException('Unexpected server response.');
    }
  }

  Future<List<dynamic>> _getJsonList(String path) async {
    late (int, String) result;
    try {
      result = await _transport.request(
        _uri(path),
        headers: _authHeaders(null),
      );
    } on TimeoutException {
      throw const QalamixApiException(
        'Server took too long to respond. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, text) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        extractErrorMessage(text, 'Server error ($status).'),
        statusCode: status,
      );
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) return decoded;
      // Some backends wrap the list: { "data": [...] }.
      if (decoded is Map<String, dynamic> && decoded['data'] is List) {
        return decoded['data'] as List<dynamic>;
      }
      throw const QalamixApiException('Unexpected server response.');
    } on FormatException {
      throw const QalamixApiException('Unexpected server response.');
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    late (int, String) result;
    try {
      result = await _transport.request(
        _uri(path),
        method: 'POST',
        headers: _authHeaders(null),
        body: jsonEncode(body),
      );
    } on TimeoutException {
      throw const QalamixApiException(
        'Server took too long to respond. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, text) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        extractErrorMessage(text, 'Server error ($status).'),
        statusCode: status,
      );
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const QalamixApiException('Unexpected server response.');
    } on FormatException {
      throw const QalamixApiException('Unexpected server response.');
    }
  }

  /// POST /api/qalamix/auth/register
  Future<QalamixAuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final json = await _postJson('/api/qalamix/auth/register', <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
    });
    final result = QalamixAuthResult.fromJson(json);
    if (result.token.isEmpty) {
      throw const QalamixApiException(
        'Registration succeeded but no session was returned.',
      );
    }
    return result;
  }

  /// POST /api/qalamix/auth/login
  Future<QalamixAuthResult> login({
    required String email,
    required String password,
  }) async {
    final json = await _postJson('/api/qalamix/auth/login', <String, dynamic>{
      'email': email,
      'password': password,
    });
    final result = QalamixAuthResult.fromJson(json);
    if (result.token.isEmpty) {
      throw const QalamixApiException(
        'Login succeeded but no session was returned.',
      );
    }
    return result;
  }

  /// GET /api/qalamix/me — validates a stored token and returns the
  /// current user (incl. premium flag).
  Future<QalamixUser> me(String token) async {
    final json = await _getJson('/api/qalamix/me', token: token);
    final userJson = json['user'];
    if (userJson is Map<String, dynamic>) {
      return QalamixUser.fromJson(userJson);
    }
    return QalamixUser.fromJson(json);
  }

  /// GET /api/qalamix/announcements (public).
  Future<List<QalamixAnnouncement>> announcements() async {
    final list = await _getJsonList('/api/qalamix/announcements');
    return list
        .whereType<Map<String, dynamic>>()
        .map(QalamixAnnouncement.fromJson)
        .toList();
  }

  /// GET /api/qalamix/templates (public list; premium files still
  /// need a premium token on download).
  Future<List<QalamixRemoteTemplate>> templates() async {
    final list = await _getJsonList('/api/qalamix/templates');
    return list
        .whereType<Map<String, dynamic>>()
        .map(QalamixRemoteTemplate.fromJson)
        .where((t) => t.enabled && t.id.isNotEmpty)
        .toList();
  }

  /// GET /api/qalamix/templates/:id/design — the layered design for
  /// one template: `{version, templateId, name, page: {width, height,
  /// backgroundColor}, layers: [...]}` — the layers are TOP-level,
  /// siblings of `page`, and each one is plain DesignLayer JSON.
  /// Free templates are public; premium templates need the same
  /// auth + premium check as the signed-url flow (Bearer token; the
  /// server answers 401 with no token, 403 for a free user). Throws
  /// [QalamixApiException] with a human-readable message when the
  /// template has no usable design yet.
  Future<Map<String, dynamic>> templateDesign(
    QalamixRemoteTemplate template, {
    String? token,
  }) async {
    if (template.isPremium) {
      if (token == null || token.isEmpty) {
        throw const QalamixApiException(
          'Log in with a premium account to open this template.',
        );
      }
    }
    final json = await _getJson(
      '/api/qalamix/templates/${template.id}/design',
      token: token,
    );
    if (!qalamixIsTemplateDesignJson(json)) {
      throw const QalamixApiException(
        'This template has no layered design yet.',
      );
    }
    return json;
  }

  /// GET /api/qalamix/stickers (public list).
  Future<List<QalamixRemoteSticker>> stickers() async {
    final list = await _getJsonList('/api/qalamix/stickers');
    return list
        .whereType<Map<String, dynamic>>()
        .map(QalamixRemoteSticker.fromJson)
        .where((s) => s.enabled && s.id.isNotEmpty)
        .toList();
  }

  /// Downloads one template file's bytes.
  ///
  /// * Free template: GET `fileUrl` directly, no auth.
  /// * Premium template: GET `fileUrl` (the signed-url endpoint)
  ///   with the user's Bearer token → `{url, expiresAt, expiresIn}`
  ///   → GET `url` with no auth header, immediately (the link lives
  ///   5 minutes). Throws [QalamixApiException] when there is no
  ///   token, the account is not premium (server answers 401/403),
  ///   or the signed link is missing.
  Future<List<int>> downloadTemplate(
    QalamixRemoteTemplate template, {
    String? token,
  }) async {
    if (template.isPremium) {
      if (token == null || token.isEmpty) {
        throw const QalamixApiException(
          'Log in with a premium account to download this template.',
        );
      }
      final signed = await _signedTemplateUrl(template, token);
      return _downloadUri(signed.url);
    }
    final fileUrl = template.fileUrl;
    if (fileUrl != null && fileUrl.isNotEmpty) {
      final uri = resolveUrl(fileUrl);
      if (uri != null) return _downloadUri(uri.toString());
    }
    return _download('/api/qalamix/templates/${template.id}/download');
  }

  /// GETs the signed download link for a premium template.
  /// `fileUrl` is the signed-url endpoint; when it is missing the
  /// legacy `/download` path is tried with auth instead.
  Future<QalamixSignedUrl> _signedTemplateUrl(
    QalamixRemoteTemplate template,
    String token,
  ) async {
    final endpoint = template.fileUrl;
    final uri = endpoint != null && endpoint.isNotEmpty
        ? resolveUrl(endpoint)
        : _uri('/api/qalamix/templates/${template.id}/download');
    if (uri == null) {
      throw const QalamixApiException(
        'This premium template has no download link.',
      );
    }
    late (int, String) result;
    try {
      result = await _transport.request(
        uri,
        headers: _authHeaders(token),
      );
    } on TimeoutException {
      throw const QalamixApiException(
        'Server took too long to respond. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, text) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        extractErrorMessage(text, 'Server error ($status).'),
        statusCode: status,
      );
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        final signed = QalamixSignedUrl.fromJson(decoded);
        if (signed.url.isNotEmpty) return signed;
      }
      throw const QalamixApiException(
        'The server did not return a download link.',
      );
    } on FormatException {
      throw const QalamixApiException(
        'The server did not return a download link.',
      );
    }
  }

  /// Downloads one sticker file's bytes. Sticker packs are free:
  /// `fileUrl` is the file itself, GET it directly with no auth
  /// (verified live 3 Dec 2026).
  Future<List<int>> downloadSticker(
    QalamixRemoteSticker sticker, {
    String? token,
  }) async {
    final fileUrl = sticker.fileUrl;
    if (fileUrl != null && fileUrl.isNotEmpty) {
      final uri = resolveUrl(fileUrl);
      if (uri != null) return _downloadUri(uri.toString());
    }
    return _download('/api/qalamix/stickers/${sticker.id}/download',
        token: token);
  }

  /// Binary GET of an absolute URL with no auth header (used for
  /// signed links, whose signature is in the query string).
  Future<List<int>> _downloadUri(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      throw const QalamixApiException('Invalid download link.');
    }
    late (int, List<int>) result;
    try {
      result = await _transport.download(uri);
    } on TimeoutException {
      throw const QalamixApiException(
        'Download took too long. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, bytes) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        'Download failed ($status).',
        statusCode: status,
      );
    }
    return bytes;
  }

  Future<List<int>> _download(String path, {String? token}) async {
    late (int, List<int>) result;
    try {
      result = await _transport.download(
        _uri(path),
        headers: token == null || token.isEmpty
            ? null
            : <String, String>{'Authorization': 'Bearer $token'},
      );
    } on TimeoutException {
      throw const QalamixApiException(
        'Download took too long. Check your connection.',
      );
    } on SocketException {
      throw const QalamixApiException(
        'No connection to the Qalamix server. You are offline.',
      );
    }
    final (status, bytes) = result;
    if (status < 200 || status >= 300) {
      throw QalamixApiException(
        'Download failed ($status).',
        statusCode: status,
      );
    }
    return bytes;
  }
}
