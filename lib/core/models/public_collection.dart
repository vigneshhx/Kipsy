class PublicCollection {
  PublicCollection({
    required this.id,
    required this.name,
    required this.authorId,
    required this.createdAt,
    required List<PublicCollectionItem> items,
  }) : items = List.unmodifiable(items);

  final int id;
  final String name;
  final String authorId;
  final DateTime createdAt;
  final List<PublicCollectionItem> items;

  factory PublicCollection.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 2) {
      throw FormatException(
        'Unsupported collection schema version: ${json['schemaVersion']}',
      );
    }

    final collection = _asMap(json['collection'], 'collection');
    final authorId = _asString(collection['authorId'], 'collection.authorId');
    if (authorId.trim().isEmpty) {
      throw const FormatException('collection.authorId cannot be empty');
    }
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Collection items must be a list');
    }

    return PublicCollection(
      id: _asInt(collection['id'], 'collection.id'),
      name: _asString(collection['name'], 'collection.name'),
      authorId: authorId,
      createdAt: _asDateTime(collection['createdAt'], 'collection.createdAt'),
      items: rawItems
          .map(
            (item) => PublicCollectionItem.fromJson(
              _asMap(item, 'items[]'),
            ),
          )
          .toList(),
    );
  }
}

class PublicCollectionItem {
  PublicCollectionItem({
    required this.id,
    required this.title,
    required this.content,
    required this.url,
    required this.type,
    required this.extractedText,
    required this.createdAt,
    required List<String> tags,
  }) : tags = List.unmodifiable(tags);

  final int id;
  final String title;
  final String content;
  final String url;
  final String type;
  final String extractedText;
  final DateTime createdAt;
  final List<String> tags;

  factory PublicCollectionItem.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    if (rawTags is! List || rawTags.any((tag) => tag is! String)) {
      throw const FormatException('Item tags must be a list of strings');
    }

    return PublicCollectionItem(
      id: _asInt(json['id'], 'items[].id'),
      title: _asString(json['title'], 'items[].title'),
      content: _asString(json['content'], 'items[].content'),
      url: _asString(json['url'], 'items[].url'),
      type: _asString(json['type'], 'items[].type'),
      extractedText: _asString(json['extractedText'], 'items[].extractedText'),
      createdAt: _asDateTime(json['createdAt'], 'items[].createdAt'),
      tags: rawTags.cast<String>(),
    );
  }
}

Map<String, dynamic> _asMap(Object? value, String field) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('$field must be an object');
}

int _asInt(Object? value, String field) {
  if (value is int) return value;
  throw FormatException('$field must be an integer');
}

String _asString(Object? value, String field) {
  if (value is String) return value;
  throw FormatException('$field must be a string');
}

DateTime _asDateTime(Object? value, String field) {
  if (value is String) {
    final dateTime = DateTime.tryParse(value);
    if (dateTime != null) return dateTime;
  }
  throw FormatException('$field must be an ISO-8601 date');
}
