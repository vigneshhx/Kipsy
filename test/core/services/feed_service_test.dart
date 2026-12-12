import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/models/public_collection.dart';
import 'package:kipsy/core/services/feed_service.dart';
import 'package:kipsy/core/services/safety_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const collectionUrl = 'https://cdn.example.com/collections/reading.json';
  const revocationListUrl = 'https://cdn.example.com/revocation_list.json';
  final collectionUri = Uri.parse(collectionUrl);
  final revocationListUri = Uri.parse(revocationListUrl);
  late AppDatabase database;
  late SharedPreferences preferences;
  late SafetyService safetyService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase.forTesting(NativeDatabase.memory());
    preferences = await SharedPreferences.getInstance();
    safetyService = SafetyService(database: database, preferences: preferences);
  });

  tearDown(() => database.close());

  test(
    'fetches and parses a public collection, then uses its TTL cache',
    () async {
      var now = DateTime.utc(2026, 12, 12);
      var collectionRequests = 0;
      var revocationRequests = 0;
      final service = FeedService(
        revocationListUrl: revocationListUri,
        safetyService: safetyService,
        preferences: preferences,
        clock: () => now,
        client: MockClient((request) async {
          if (request.url == revocationListUri) {
            revocationRequests++;
            return http.Response('{"revokedCollectionUrls":[]}', 200);
          }
          collectionRequests++;
          return http.Response(_collectionJson, 200);
        }),
      );

      final first = await service.fetchCollection(collectionUri);
      final cached = await service.fetchCollection(collectionUri);

      expect(first, isA<PublicCollection>());
      expect(first?.name, 'Reading');
      expect(first?.items.single.tags, ['Research']);
      expect(first?.items.single.content, 'Useful content');
      expect(cached?.id, first?.id);
      expect(collectionRequests, 1);
      expect(revocationRequests, 2);

      now = now.add(const Duration(minutes: 16));
      await service.fetchCollection(collectionUri);

      expect(collectionRequests, 2);
      service.close();
    },
  );

  test('drops and evicts a cached collection when revoked by URL', () async {
    var isRevoked = false;
    var collectionRequests = 0;
    final service = FeedService(
      revocationListUrl: revocationListUri,
      safetyService: safetyService,
      preferences: preferences,
      client: MockClient((request) async {
        if (request.url == revocationListUri) {
          return http.Response(
            jsonEncode({
              'revokedCollectionUrls': isRevoked ? [collectionUrl] : [],
            }),
            200,
          );
        }
        collectionRequests++;
        return http.Response(_collectionJson, 200);
      }),
    );

    expect(await service.fetchCollection(collectionUri), isNotNull);
    isRevoked = true;

    expect(await service.fetchCollection(collectionUri), isNull);
    expect(collectionRequests, 1);
    service.close();
  });

  test(
    'fails closed if the remote revocation list cannot be checked',
    () async {
      final service = FeedService(
        revocationListUrl: revocationListUri,
        safetyService: safetyService,
        preferences: preferences,
        client: MockClient((_) async => http.Response('Unavailable', 503)),
      );

      await expectLater(
        service.fetchCollection(collectionUri),
        throwsA(isA<http.ClientException>()),
      );
      service.close();
    },
  );

  test('rejects unsupported collection schema versions', () async {
    final service = FeedService(
      revocationListUrl: revocationListUri,
      safetyService: safetyService,
      preferences: preferences,
      client: MockClient((request) async {
        if (request.url == revocationListUri) {
          return http.Response('{"revokedCollectionUrls":[]}', 200);
        }
        return http.Response('{"schemaVersion":3}', 200);
      }),
    );

    await expectLater(
      service.fetchCollection(collectionUri),
      throwsA(isA<FormatException>()),
    );
    service.close();
  });

  test('rejects collections with an empty author ID', () async {
    final payload = jsonDecode(_collectionJson) as Map<String, dynamic>;
    (payload['collection'] as Map<String, dynamic>)['authorId'] = ' ';
    final service = FeedService(
      revocationListUrl: revocationListUri,
      safetyService: safetyService,
      preferences: preferences,
      client: MockClient((request) async {
        if (request.url == revocationListUri) {
          return http.Response('{"revokedCollectionUrls":[]}', 200);
        }
        return http.Response(jsonEncode(payload), 200);
      }),
    );

    await expectLater(
      service.fetchCollection(collectionUri),
      throwsA(isA<FormatException>()),
    );
    service.close();
  });

  test('drops blocked authors before returning a collection', () async {
    await safetyService.blockUser('owner-1');
    final service = FeedService(
      revocationListUrl: revocationListUri,
      safetyService: safetyService,
      preferences: preferences,
      client: MockClient((request) async {
        if (request.url == revocationListUri) {
          return http.Response('{"revokedCollectionUrls":[]}', 200);
        }
        return http.Response(_collectionJson, 200);
      }),
    );

    expect(await service.fetchCollection(collectionUri), isNull);
    service.close();
  });

  test('drops a cached collection when its payload hash is banned', () async {
    var collectionRequests = 0;
    final service = FeedService(
      revocationListUrl: revocationListUri,
      safetyService: safetyService,
      preferences: preferences,
      client: MockClient((request) async {
        if (request.url == revocationListUri) {
          return http.Response('{"revokedCollectionUrls":[]}', 200);
        }
        collectionRequests++;
        return http.Response(_collectionJson, 200);
      }),
    );

    expect(await service.fetchCollection(collectionUri), isNotNull);
    await safetyService.syncBannedHashes([
      SafetyService.hashPayload(_collectionJson),
    ]);

    expect(await service.fetchCollection(collectionUri), isNull);
    expect(collectionRequests, 1);
    service.close();
  });
}

const _collectionJson = '''
{
  "schemaVersion": 2,
  "collection": {
    "id": 7,
    "name": "Reading",
    "authorId": "owner-1",
    "createdAt": "2026-12-01T10:00:00.000Z"
  },
  "items": [
    {
      "id": 12,
      "title": "Article",
      "content": "Useful content",
      "url": "https://example.com/article",
      "type": "article",
      "extractedText": "Extracted content",
      "createdAt": "2026-12-02T10:00:00.000Z",
      "tags": ["Research"],
      "localPath": "/private/device/image.jpg"
    }
  ]
}
''';
