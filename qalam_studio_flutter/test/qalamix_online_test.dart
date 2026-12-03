// Qalamix online backend — API client + session unit tests.
//
// Covers the contract with https://api.traceverisys.com/api/qalamix
// using a fake transport (no network): model parsing, premium
// expiry, the premium signed-URL download flow, the free direct
// download flow, and error-message extraction. The live API was
// verified separately with curl on 3 Dec 2026 (41 templates: 5 free
// + 36 premium; 1 sticker pack; announcements empty).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qalam_studio/online/qalamix_api.dart';
import 'package:qalam_studio/online/qalamix_session.dart';
import 'package:qalam_studio/ui/templates_screen.dart';

/// Fake transport: canned (status, body/bytes) per method + URL, and
/// a log of the headers each call carried (so tests can assert the
/// Bearer token is sent — or deliberately NOT sent — per flow).
class FakeTransport implements QalamixTransport {
  final Map<String, (int, String)> jsonResponses = {};
  final Map<String, (int, List<int>)> downloadResponses = {};
  final List<(String, Uri, Map<String, String>?)> requests = [];
  final List<(Uri, Map<String, String>?)> downloads = [];

  @override
  Future<(int, String)> request(
    Uri uri, {
    String method = 'GET',
    Map<String, String>? headers,
    String? body,
  }) async {
    requests.add((method, uri, headers));
    final key = '$method $uri';
    final response = jsonResponses[key];
    if (response == null) return (404, '{"error":"not found"}');
    return response;
  }

  @override
  Future<(int, List<int>)> download(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    downloads.add((uri, headers));
    final response = downloadResponses[uri.toString()];
    if (response == null) return (404, <int>[]);
    return response;
  }
}

void main() {
  group('QalamixUser', () {
    test('parses /me payload and reports premium active', () {
      final user = QalamixUser.fromJson(<String, dynamic>{
        'id': 'u1',
        'name': 'Huzaifa',
        'email': 'h@example.com',
        'premium': true,
        'premiumUntil': '2099-01-01T00:00:00.000Z',
      });
      expect(user.id, 'u1');
      expect(user.isPremiumActive, isTrue);
    });

    test('expired premiumUntil means not premium', () {
      final user = QalamixUser.fromJson(<String, dynamic>{
        'id': 'u1',
        'name': 'Huzaifa',
        'email': 'h@example.com',
        'premium': true,
        'premiumUntil': '2020-01-01T00:00:00.000Z',
      });
      expect(user.isPremiumActive, isFalse);
    });

    test('premium without expiry stays active; free stays free', () {
      final noExpiry = QalamixUser.fromJson(<String, dynamic>{
        'id': 'u1',
        'name': 'A',
        'email': 'a@b.c',
        'premium': true,
      });
      expect(noExpiry.isPremiumActive, isTrue);
      const free = QalamixUser(
        id: 'u2',
        name: 'B',
        email: 'b@c.d',
        premium: false,
      );
      expect(free.isPremiumActive, isFalse);
    });

    test('round-trips through toJson/fromJson', () {
      const user = QalamixUser(
        id: 'u3',
        name: 'C',
        email: 'c@d.e',
        premium: true,
        premiumUntil: null,
      );
      final restored = QalamixUser.fromJson(user.toJson());
      expect(restored.email, 'c@d.e');
      expect(restored.isPremiumActive, isTrue);
    });
  });

  group('QalamixApi parsing', () {
    test('auth result parses token + user', () {
      final result = QalamixAuthResult.fromJson(<String, dynamic>{
        'token': 'tok123',
        'user': <String, dynamic>{
          'id': 'u1',
          'name': 'H',
          'email': 'h@x.y',
          'premium': false,
        },
      });
      expect(result.token, 'tok123');
      expect(result.user.email, 'h@x.y');
    });

    test('announcement parses with and without createdAt', () {
      final withDate = QalamixAnnouncement.fromJson(<String, dynamic>{
        'id': 'a1',
        'title': 'New templates',
        'body': '41 new designs',
        'createdAt': '2026-12-03T10:00:00.000Z',
      });
      expect(withDate.createdAt, isNotNull);
      final withoutDate = QalamixAnnouncement.fromJson(<String, dynamic>{
        'id': 'a2',
        'title': 'Hi',
        'body': 'Hello',
      });
      expect(withoutDate.createdAt, isNull);
    });

    test('premium template has null thumbnail and signed fileUrl', () {
      final template = QalamixRemoteTemplate.fromJson(<String, dynamic>{
        'id': 't-premium',
        'name': 'Wedding Invitation Gold',
        'category': 'Wedding',
        'thumbnailUrl': null,
        'fileUrl':
            'https://api.traceverisys.com/api/qalamix/templates/t-premium/signed-url',
        'isPremium': true,
        'enabled': true,
      });
      expect(template.thumbnailUrl, isNull);
      expect(template.isPremium, isTrue);
      expect(template.fileUrl, contains('signed-url'));
    });

    test('free template parses thumbnail + file URLs', () {
      final template = QalamixRemoteTemplate.fromJson(<String, dynamic>{
        'id': 't-free',
        'name': 'Simple Birthday Card',
        'category': 'Birthday',
        'thumbnailUrl': 'https://example.com/t-free/download',
        'fileUrl': 'https://example.com/t-free/download',
        'isPremium': false,
        'enabled': true,
      });
      expect(template.isPremium, isFalse);
      expect(template.thumbnailUrl, isNotNull);
    });

    test('signed URL parses url + expiry', () {
      final signed = QalamixSignedUrl.fromJson(<String, dynamic>{
        'url': 'https://cdn.example.com/file.svg?sig=abc',
        'expiresAt': '2026-12-03T10:05:00.000Z',
        'expiresIn': 300,
      });
      expect(signed.url, contains('sig=abc'));
      expect(signed.expiresIn, 300);
    });

    test('extractErrorMessage prefers server message/error fields', () {
      expect(
        QalamixApi.extractErrorMessage(
          '{"message":"Email already registered"}',
          'fallback',
        ),
        'Email already registered',
      );
      expect(
        QalamixApi.extractErrorMessage(
          '{"error":"Login required for premium templates"}',
          'fallback',
        ),
        'Login required for premium templates',
      );
      expect(
        QalamixApi.extractErrorMessage('not json', 'fallback'),
        'fallback',
      );
    });

    test('resolveUrl passes absolute URLs through, resolves relative', () {
      final api = QalamixApi();
      expect(
        api.resolveUrl('https://cdn.example.com/a.svg').toString(),
        'https://cdn.example.com/a.svg',
      );
      expect(
        api.resolveUrl('/api/qalamix/templates/x/download').toString(),
        'https://api.traceverisys.com/api/qalamix/templates/x/download',
      );
      expect(api.resolveUrl(null), isNull);
      expect(api.resolveUrl(''), isNull);
    });
  });

  group('QalamixApi with fake transport', () {
    late FakeTransport transport;
    late QalamixApi api;

    setUp(() {
      transport = FakeTransport();
      api = QalamixApi(transport: transport);
    });

    test('login posts credentials and returns token + user', () async {
      transport.jsonResponses['POST https://api.traceverisys.com/api/qalamix/auth/login'] =
          (200, jsonEncode(<String, dynamic>{
            'token': 'jwt-1',
            'user': <String, dynamic>{
              'id': 'u1',
              'name': 'H',
              'email': 'h@x.y',
              'premium': true,
            },
          }));
      final result = await api.login(
        email: 'h@x.y',
        password: 'secret123',
      );
      expect(result.token, 'jwt-1');
      expect(result.user.isPremiumActive, isTrue);
    });

    test('me sends Bearer token and parses user', () async {
      transport.jsonResponses['GET https://api.traceverisys.com/api/qalamix/me'] =
          (200, jsonEncode(<String, dynamic>{
            'user': <String, dynamic>{
              'id': 'u1',
              'name': 'H',
              'email': 'h@x.y',
              'premium': false,
            },
          }));
      final user = await api.me('jwt-1');
      expect(user.email, 'h@x.y');
      final authHeader = transport.requests.single.$3?['Authorization'];
      expect(authHeader, 'Bearer jwt-1');
    });

    test('failed login surfaces the server message', () async {
      transport.jsonResponses['POST https://api.traceverisys.com/api/qalamix/auth/login'] =
          (401, '{"error":"Invalid email or password"}');
      expect(
        () => api.login(email: 'h@x.y', password: 'wrong'),
        throwsA(
          isA<QalamixApiException>().having(
            (e) => e.message,
            'message',
            'Invalid email or password',
          ),
        ),
      );
    });

    test('templates list skips disabled entries', () async {
      transport.jsonResponses['GET https://api.traceverisys.com/api/qalamix/templates'] =
          (200, jsonEncode(<dynamic>[
            <String, dynamic>{
              'id': 't1',
              'name': 'Free One',
              'category': 'Birthday',
              'isPremium': false,
              'enabled': true,
            },
            <String, dynamic>{
              'id': 't2',
              'name': 'Hidden',
              'category': 'Birthday',
              'isPremium': false,
              'enabled': false,
            },
          ]));
      final templates = await api.templates();
      expect(templates.map((t) => t.id), ['t1']);
    });

    test('free template downloads straight from fileUrl, no auth', () async {
      const template = QalamixRemoteTemplate(
        id: 't-free',
        name: 'Simple Birthday Card',
        category: 'Birthday',
        thumbnailUrl: 'https://api.traceverisys.com/api/qalamix/templates/t-free/download',
        fileUrl: 'https://api.traceverisys.com/api/qalamix/templates/t-free/download',
        isPremium: false,
        enabled: true,
      );
      transport.downloadResponses[
              'https://api.traceverisys.com/api/qalamix/templates/t-free/download'] =
          (200, <int>[0x89, 0x50, 0x4E, 0x47]);
      final bytes = await api.downloadTemplate(template);
      expect(bytes, <int>[0x89, 0x50, 0x4E, 0x47]);
      // No auth header on a free direct download.
      expect(transport.downloads.single.$2, isNull);
    });

    test('premium template uses the signed-URL flow with auth', () async {
      const template = QalamixRemoteTemplate(
        id: 't-premium',
        name: 'Wedding Invitation Gold',
        category: 'Wedding',
        fileUrl:
            'https://api.traceverisys.com/api/qalamix/templates/t-premium/signed-url',
        isPremium: true,
        enabled: true,
      );
      transport.jsonResponses['GET https://api.traceverisys.com/api/qalamix/templates/t-premium/signed-url'] =
          (200, jsonEncode(<String, dynamic>{
            'url': 'https://cdn.example.com/wedding.svg?sig=abc',
            'expiresAt': '2026-12-03T10:05:00.000Z',
            'expiresIn': 300,
          }));
      transport.downloadResponses['https://cdn.example.com/wedding.svg?sig=abc'] =
          (200, <int>[1, 2, 3]);
      final bytes = await api.downloadTemplate(
        template,
        token: 'jwt-premium',
      );
      expect(bytes, <int>[1, 2, 3]);
      // Step 1 (signed-url endpoint) carries the Bearer token…
      final signedRequest = transport.requests.single;
      expect(signedRequest.$3?['Authorization'], 'Bearer jwt-premium');
      // …step 2 (the signed link) carries NO auth header.
      expect(transport.downloads.single.$2, isNull);
      expect(
        transport.downloads.single.$1.toString(),
        'https://cdn.example.com/wedding.svg?sig=abc',
      );
    });

    test('premium template without a token throws before any request',
        () async {
      const template = QalamixRemoteTemplate(
        id: 't-premium',
        name: 'Wedding Invitation Gold',
        category: 'Wedding',
        fileUrl:
            'https://api.traceverisys.com/api/qalamix/templates/t-premium/signed-url',
        isPremium: true,
        enabled: true,
      );
      expect(
        () => api.downloadTemplate(template),
        throwsA(isA<QalamixApiException>()),
      );
      expect(transport.requests, isEmpty);
      expect(transport.downloads, isEmpty);
    });

    test('sticker downloads straight from fileUrl, no auth', () async {
      const sticker = QalamixRemoteSticker(
        id: 's1',
        name: 'Islamic Calligraphy Pack',
        category: 'Islamic',
        thumbnailUrl:
            'https://api.traceverisys.com/api/qalamix/stickers/s1/download',
        fileUrl:
            'https://api.traceverisys.com/api/qalamix/stickers/s1/download',
        enabled: true,
      );
      transport.downloadResponses[
              'https://api.traceverisys.com/api/qalamix/stickers/s1/download'] =
          (200, <int>[9, 9, 9]);
      final bytes = await api.downloadSticker(sticker);
      expect(bytes, <int>[9, 9, 9]);
      expect(transport.downloads.single.$2, isNull);
    });
  });

  group('qalamixSafeId', () {
    test('sanitises ids for cache file names', () {
      expect(qalamixSafeId('abc-123_X.y'), 'abc-123_X.y');
      expect(qalamixSafeId('a/b?c=d&e'), 'a_b_c_d_e');
      expect(qalamixSafeId('126af3a9-0801-402d-b58a-114843bd4eb3'),
          '126af3a9-0801-402d-b58a-114843bd4eb3');
    });
  });

  group('template file obfuscation', () {
    test('round-trips and actually changes the bytes', () {
      const original = <int>[0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 250, 0, 17];
      final stored = qalamixObfuscateBytes(original, 'tpl-1');
      expect(stored, isNot(original));
      expect(qalamixDeobfuscateBytes(stored, 'tpl-1'), original);
    });

    test('different template ids obfuscate differently', () {
      // 40 bytes: long enough that the key cycles past the shared
      // salt and reaches the template-id part of the key.
      const original = <int>[
        10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140,
        150, 160, 170, 180, 190, 200, 210, 220, 230, 240, 250, 10,
        20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150,
      ];
      expect(
        qalamixObfuscateBytes(original, 'tpl-a'),
        isNot(qalamixObfuscateBytes(original, 'tpl-b')),
      );
    });

    test('wrong id does not restore the bytes', () {
      const original = <int>[
        10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140,
        150, 160, 170, 180, 190, 200, 210, 220, 230, 240, 250, 10,
        20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150,
      ];
      final stored = qalamixObfuscateBytes(original, 'tpl-a');
      expect(qalamixDeobfuscateBytes(stored, 'tpl-b'), isNot(original));
    });

    test('empty input stays empty', () {
      expect(qalamixObfuscateBytes(<int>[], 'tpl-1'), <int>[]);
    });
  });

  group('qalamixFilterRemoteTemplates', () {
    const catalog = <QalamixRemoteTemplate>[
      QalamixRemoteTemplate(
        id: 't1',
        name: 'Simple Birthday Card',
        category: 'Birthday',
        isPremium: false,
        enabled: true,
      ),
      QalamixRemoteTemplate(
        id: 't2',
        name: 'Wedding Invitation Gold',
        category: 'Wedding',
        isPremium: true,
        enabled: true,
      ),
      QalamixRemoteTemplate(
        id: 't3',
        name: 'Eid Mubarak Poster',
        category: 'Festive',
        isPremium: false,
        enabled: true,
      ),
    ];

    test('All + empty query returns the whole catalog', () {
      expect(qalamixFilterRemoteTemplates(catalog, '', 'All'), catalog);
    });

    test('category narrows to that category only', () {
      final found = qalamixFilterRemoteTemplates(catalog, '', 'Wedding');
      expect(found.map((t) => t.id), ['t2']);
    });

    test('query matches case-insensitively on the name', () {
      final found = qalamixFilterRemoteTemplates(catalog, 'BIRTHDAY', 'All');
      expect(found.map((t) => t.id), ['t1']);
    });

    test('query and category combine', () {
      expect(
        qalamixFilterRemoteTemplates(catalog, 'poster', 'Festive')
            .map((t) => t.id),
        ['t3'],
      );
      expect(
        qalamixFilterRemoteTemplates(catalog, 'poster', 'Birthday'),
        isEmpty,
      );
    });

    test('unknown category matches nothing', () {
      expect(
        qalamixFilterRemoteTemplates(catalog, '', 'No Such Category'),
        isEmpty,
      );
    });
  });

  group('QalamixSession premium download gate', () {
    test('premium download is refused before any network or disk use',
        () async {
      final transport = FakeTransport();
      final session =
          QalamixSession.testInstance(QalamixApi(transport: transport));
      expect(session.isPremium, isFalse);
      const premium = QalamixRemoteTemplate(
        id: 't-premium',
        name: 'Wedding Invitation Gold',
        category: 'Wedding',
        fileUrl:
            'https://api.traceverisys.com/api/qalamix/templates/t-premium/signed-url',
        isPremium: true,
        enabled: true,
      );
      expect(
        () => session.downloadTemplateFile(premium),
        throwsA(
          isA<QalamixApiException>().having(
            (e) => e.message,
            'message',
            'This template needs Qalamix PRO.',
          ),
        ),
      );
      // Nothing was requested and nothing touched disk.
      expect(transport.requests, isEmpty);
      expect(transport.downloads, isEmpty);
    });
  });
}
