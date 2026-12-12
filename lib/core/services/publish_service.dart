import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../database/app_database.dart';

class PublishService {
  PublishService({
    required this.database,
    required this.endpoint,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const schemaVersion = 2;

  final AppDatabase database;
  final Uri endpoint;
  final http.Client _client;

  Future<String> serializeCollection(
    int collectionId, {
    required String authorId,
  }) async {
    if (authorId.trim().isEmpty) {
      throw const FormatException('Author ID cannot be empty');
    }

    final collection = await (database.select(
      database.collections,
    )..where((row) => row.id.equals(collectionId))).getSingleOrNull();
    if (collection == null) {
      throw StateError('Collection $collectionId does not exist');
    }

    final itemRows =
        await (database.select(database.items).join([
                innerJoin(
                  database.itemCollections,
                  database.itemCollections.itemId.equalsExp(database.items.id),
                ),
              ])
              ..where(
                database.itemCollections.collectionId.equals(collectionId),
              )
              ..orderBy([OrderingTerm.asc(database.items.id)]))
            .get();
    final items = itemRows.map((row) => row.readTable(database.items)).toList();
    final tagsByItemId = await _tagsByItemId(items.map((item) => item.id));

    final payload = <String, Object?>{
      'schemaVersion': schemaVersion,
      'collection': {
        'id': collection.id,
        'name': collection.name,
        'authorId': authorId,
        'createdAt': collection.createdAt.toIso8601String(),
      },
      'items': [
        for (final item in items)
          {
            'id': item.id,
            'title': item.title,
            'content': item.content,
            'url': item.url,
            'type': item.type,
            'extractedText': item.extractedText,
            'createdAt': item.createdAt.toIso8601String(),
            'tags': tagsByItemId[item.id] ?? const <String>[],
          },
      ],
    };

    return jsonEncode(payload);
  }

  Future<http.Response> upload({
    required int collectionId,
    required String authorId,
    required String authToken,
  }) async {
    final response = await _client.post(
      endpoint,
      headers: {
        'Authorization': 'Bearer $authToken',
        'Content-Type': 'application/json',
      },
      body: await serializeCollection(collectionId, authorId: authorId),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Publishing failed with HTTP ${response.statusCode}',
        endpoint,
      );
    }
    return response;
  }

  Future<Map<int, List<String>>> _tagsByItemId(Iterable<int> itemIds) async {
    final ids = itemIds.toList();
    if (ids.isEmpty) return {};

    final rows =
        await (database.select(database.itemTags).join([
                innerJoin(
                  database.tags,
                  database.tags.id.equalsExp(database.itemTags.tagId),
                ),
              ])
              ..where(database.itemTags.itemId.isIn(ids))
              ..orderBy([OrderingTerm.asc(database.tags.name)]))
            .get();

    final tagsByItemId = <int, List<String>>{};
    for (final row in rows) {
      final itemId = row.readTable(database.itemTags).itemId;
      final tag = row.readTable(database.tags);
      tagsByItemId.putIfAbsent(itemId, () => []).add(tag.name);
    }
    return tagsByItemId;
  }

  void close() => _client.close();
}
