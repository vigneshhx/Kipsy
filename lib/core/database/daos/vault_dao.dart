import 'package:drift/drift.dart';

import '../app_database.dart';

part 'vault_dao.g.dart';

class ItemWithTags {
  const ItemWithTags({required this.item, required this.tags});

  final Item item;
  final List<Tag> tags;
}

@DriftAccessor(tables: [Items, ItemCollections, ItemTags, Tags])
class VaultDao extends DatabaseAccessor<AppDatabase> with _$VaultDaoMixin {
  VaultDao(super.db);

  Future<int> insertItem({
    required String title,
    required String content,
    required String url,
    required String type,
    required String localPath,
    DateTime? createdAt,
  }) {
    return into(items).insert(
      ItemsCompanion.insert(
        title: title,
        content: content,
        url: url,
        type: type,
        localPath: localPath,
        createdAt: createdAt == null ? const Value.absent() : Value(createdAt),
      ),
    );
  }

  Future<Set<String>> getStoredLocalPaths() async {
    final itemsWithPaths = await select(items).get();
    return itemsWithPaths
        .map((item) => item.localPath)
        .where((path) => path.isNotEmpty)
        .toSet();
  }

  Future<void> updateItemTags(int itemId, Iterable<String> tagNames) {
    return db.transaction(() async {
      await _ensureItemExists(itemId);
      await (delete(itemTags)..where((link) => link.itemId.equals(itemId)))
          .go();

      for (final name in tagNames.toSet()) {
        await into(tags).insert(
          TagsCompanion.insert(name: name),
          onConflict: DoUpdate(
            (existing) => TagsCompanion.custom(name: existing.name),
            target: [tags.name],
          ),
        );
        final tag = await (select(tags)..where((tag) => tag.name.equals(name)))
            .getSingle();
        await into(itemTags).insert(
          ItemTagsCompanion.insert(itemId: itemId, tagId: tag.id),
        );
      }
    });
  }

  Future<void> moveItemToCollection(int itemId, int collectionId) {
    return db.transaction(() async {
      await _ensureItemExists(itemId);
      final collection = await (select(collections)
            ..where((row) => row.id.equals(collectionId)))
          .getSingleOrNull();
      if (collection == null) {
        throw StateError('Collection $collectionId does not exist');
      }

      await (delete(itemCollections)
            ..where((link) => link.itemId.equals(itemId)))
          .go();
      await into(itemCollections).insert(
        ItemCollectionsCompanion.insert(
          itemId: itemId,
          collectionId: collectionId,
        ),
      );
    });
  }

  Future<void> deleteItem(int itemId) {
    return db.transaction(() async {
      await (delete(itemTags)..where((link) => link.itemId.equals(itemId)))
          .go();
      await (delete(itemCollections)
            ..where((link) => link.itemId.equals(itemId)))
          .go();
      await (delete(items)..where((item) => item.id.equals(itemId))).go();
    });
  }

  Future<void> _ensureItemExists(int itemId) async {
    final item = await (select(items)..where((row) => row.id.equals(itemId)))
        .getSingleOrNull();
    if (item == null) {
      throw StateError('Item $itemId does not exist');
    }
  }

  Stream<List<Item>> watchAllItems() {
    return (select(items)..orderBy([(item) => OrderingTerm.asc(item.id)]))
        .watch();
  }

  Stream<List<Item>> watchItemsByCollectionId(int collectionId) {
    final query = select(items).join([
      innerJoin(
        itemCollections,
        itemCollections.itemId.equalsExp(items.id),
      ),
    ])
      ..where(itemCollections.collectionId.equals(collectionId))
      ..orderBy([OrderingTerm.asc(items.id)]);

    return query.watch().map(
          (rows) => rows.map((row) => row.readTable(items)).toList(),
        );
  }

  Stream<ItemWithTags?> watchItemById(int id) {
    final query = select(items).join([
      leftOuterJoin(
        itemTags,
        itemTags.itemId.equalsExp(items.id),
      ),
      leftOuterJoin(
        tags,
        tags.id.equalsExp(itemTags.tagId),
      ),
    ])
      ..where(items.id.equals(id));

    return query.watch().map((rows) {
      if (rows.isEmpty) return null;

      final item = rows.first.readTable(items);
      final itemTags = <Tag>[];
      final seenTagIds = <int>{};
      for (final row in rows) {
        final tag = row.readTableOrNull(tags);
        if (tag != null && seenTagIds.add(tag.id)) {
          itemTags.add(tag);
        }
      }

      return ItemWithTags(item: item, tags: itemTags);
    });
  }
}
