import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/services/publish_service.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  test('serializes only the selected collection without local paths', () async {
    final collectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Reading'));
    final otherCollectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Other'));
    final itemId = await database
        .into(database.items)
        .insert(
          ItemsCompanion.insert(
            title: 'Article',
            content: 'Useful content',
            url: 'https://example.com/article',
            type: 'article',
            localPath: '/private/device/image.jpg',
            extractedText: const Value('Extracted content'),
          ),
        );
    final otherItemId = await database
        .into(database.items)
        .insert(
          ItemsCompanion.insert(
            title: 'Private item',
            content: 'Not part of this collection',
            url: 'https://example.com/private',
            type: 'article',
            localPath: '/private/device/other.jpg',
          ),
        );
    await database
        .into(database.itemCollections)
        .insert(
          ItemCollectionsCompanion.insert(
            itemId: itemId,
            collectionId: collectionId,
          ),
        );
    await database
        .into(database.itemCollections)
        .insert(
          ItemCollectionsCompanion.insert(
            itemId: otherItemId,
            collectionId: otherCollectionId,
          ),
        );
    final tagId = await database
        .into(database.tags)
        .insert(TagsCompanion.insert(name: 'Research'));
    await database
        .into(database.itemTags)
        .insert(ItemTagsCompanion.insert(itemId: itemId, tagId: tagId));

    final service = PublishService(
      database: database,
      endpoint: Uri.https('example.com', '/publish'),
    );
    final payload =
        jsonDecode(
              await service.serializeCollection(
                collectionId,
                authorId: 'owner-1',
              ),
            )
            as Map<String, dynamic>;

    expect(payload['schemaVersion'], PublishService.schemaVersion);
    expect((payload['collection'] as Map)['name'], 'Reading');
    expect((payload['collection'] as Map)['authorId'], 'owner-1');
    final items = payload['items'] as List;
    expect(items, hasLength(1));
    final item = items.single as Map<String, dynamic>;
    expect(item['title'], 'Article');
    expect(item['extractedText'], 'Extracted content');
    expect(item['tags'], ['Research']);
    expect(item.containsKey('localPath'), isFalse);
    expect(jsonEncode(payload), isNot(contains('/private/device/image.jpg')));
    expect(jsonEncode(payload), isNot(contains('Not part of this collection')));
    expect(jsonEncode(payload), isNot(contains('/private/device/other.jpg')));
    service.close();
  });

  test('uploads the serialized payload with the user bearer token', () async {
    final collectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Reading'));
    Map<String, String>? requestHeaders;
    Map<String, dynamic>? requestPayload;
    final service = PublishService(
      database: database,
      endpoint: Uri.https('example.com', '/publish'),
      client: MockClient((request) async {
        requestHeaders = request.headers;
        requestPayload = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('Published', 201);
      }),
    );

    final response = await service.upload(
      collectionId: collectionId,
      authorId: 'owner-1',
      authToken: 'user-token',
    );

    expect(response.statusCode, 201);
    expect(requestHeaders?['authorization'], 'Bearer user-token');
    expect(requestHeaders?['content-type'], 'application/json');
    expect(requestPayload?['schemaVersion'], PublishService.schemaVersion);
    service.close();
  });

  test('reports failed server responses', () async {
    final collectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Reading'));
    final service = PublishService(
      database: database,
      endpoint: Uri.https('example.com', '/publish'),
      client: MockClient((_) async => http.Response('Unavailable', 503)),
    );

    await expectLater(
      service.upload(
        collectionId: collectionId,
        authorId: 'owner-1',
        authToken: 'user-token',
      ),
      throwsA(isA<http.ClientException>()),
    );
    service.close();
  });
}
