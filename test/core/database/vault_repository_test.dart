import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/database/vault_repository.dart';

void main() {
  late AppDatabase database;
  late VaultRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = VaultRepository(database);
  });

  tearDown(() => database.close());

  test('watches items by collection and includes joined tags', () async {
    final firstItemId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'First',
            content: 'Content',
            url: 'https://example.com/first',
            type: 'article',
            localPath: '',
          ),
        );
    final secondItemId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'Second',
            content: 'Content',
            url: 'https://example.com/second',
            type: 'article',
            localPath: '',
          ),
        );
    final firstCollectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'First collection'));
    final secondCollectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Second collection'));

    await database.into(database.itemCollections).insert(
          ItemCollectionsCompanion.insert(
            itemId: firstItemId,
            collectionId: firstCollectionId,
          ),
        );
    await database.into(database.itemCollections).insert(
          ItemCollectionsCompanion.insert(
            itemId: firstItemId,
            collectionId: secondCollectionId,
          ),
        );
    await database.into(database.itemCollections).insert(
          ItemCollectionsCompanion.insert(
            itemId: secondItemId,
            collectionId: secondCollectionId,
          ),
        );

    final tagId = await database
        .into(database.tags)
        .insert(TagsCompanion.insert(name: 'Research'));
    await database.into(database.itemTags).insert(
          ItemTagsCompanion.insert(itemId: firstItemId, tagId: tagId),
        );

    expect(
      (await repository.watchAllItems().first).map((item) => item.id),
      [firstItemId, secondItemId],
    );
    expect(
      (await repository.watchItemsByCollectionId(firstCollectionId).first)
          .map((item) => item.id),
      [firstItemId],
    );
    expect(
      (await repository.watchItemsByCollectionId(secondCollectionId).first)
          .map((item) => item.id),
      [firstItemId, secondItemId],
    );

    final itemWithTags = await repository.watchItemById(firstItemId).first;
    expect(itemWithTags?.item.id, firstItemId);
    expect(itemWithTags?.tags.map((tag) => tag.name), ['Research']);
    expect(
      (await repository.watchItemById(secondItemId).first)?.tags,
      isEmpty,
    );
    expect(await repository.watchItemById(-1).first, isNull);
  });

  test('inserts, upserts tags, moves, and deletes an item', () async {
    final itemId = await repository.insertItem(
      title: 'Saved item',
      content: 'Content',
      url: 'https://example.com/saved',
      type: 'article',
      localPath: '',
    );
    final otherItemId = await repository.insertItem(
      title: 'Other item',
      content: 'Content',
      url: 'https://example.com/other',
      type: 'article',
      localPath: '',
    );
    final firstCollectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'First'));
    final secondCollectionId = await database
        .into(database.collections)
        .insert(CollectionsCompanion.insert(name: 'Second'));

    await repository.updateItemTags(itemId, ['Shared', 'Shared', 'Old']);
    await repository.updateItemTags(otherItemId, ['Shared']);
    await repository.updateItemTags(itemId, ['Shared']);

    expect(await database.select(database.tags).get(), hasLength(2));
    expect(
      (await repository.watchItemById(itemId).first)
          ?.tags
          .map((tag) => tag.name),
      ['Shared'],
    );

    await database.into(database.itemCollections).insert(
          ItemCollectionsCompanion.insert(
            itemId: itemId,
            collectionId: firstCollectionId,
          ),
        );
    await database.into(database.itemCollections).insert(
          ItemCollectionsCompanion.insert(
            itemId: itemId,
            collectionId: secondCollectionId,
          ),
        );
    await repository.moveItemToCollection(itemId, secondCollectionId);

    expect(
      await repository.watchItemsByCollectionId(firstCollectionId).first,
      isEmpty,
    );
    expect(
      (await repository.watchItemsByCollectionId(secondCollectionId).first)
          .map((item) => item.id),
      [itemId],
    );

    await repository.deleteItem(itemId);
    expect(await repository.watchItemById(itemId).first, isNull);
    expect(await database.select(database.itemTags).get(), hasLength(1));
  });

  test('keeps the FTS index synchronized with items and tags', () async {
    final itemId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'titleindex',
            content: 'contentindex',
            url: 'https://example.com/urlindex',
            type: 'article',
            localPath: '',
            extractedText: const Value('extractedindex'),
          ),
        );
    final tagId = await database
        .into(database.tags)
        .insert(TagsCompanion.insert(name: 'tagindex'));
    await database.into(database.itemTags).insert(
          ItemTagsCompanion.insert(itemId: itemId, tagId: tagId),
        );

    Future<bool> contains(String term) async {
      final rows = await database.customSelect(
        'SELECT rowid FROM items_fts WHERE items_fts MATCH ?',
        variables: [Variable.withString(term)],
      ).get();
      return rows.any((row) => row.read<int>('rowid') == itemId);
    }

    expect(await contains('titleindex'), isTrue);
    expect(await contains('contentindex'), isTrue);
    expect(await contains('urlindex'), isTrue);
    expect(await contains('tagindex'), isTrue);
    expect(await contains('extractedindex'), isTrue);

    await (database.update(database.items)
          ..where((item) => item.id.equals(itemId)))
        .write(const ItemsCompanion(extractedText: Value('updatedindex')));
    expect(await contains('extractedindex'), isFalse);
    expect(await contains('updatedindex'), isTrue);

    await (database.update(database.tags)..where((tag) => tag.id.equals(tagId)))
        .write(const TagsCompanion(name: Value('renamedindex')));
    expect(await contains('tagindex'), isFalse);
    expect(await contains('renamedindex'), isTrue);

    await (database.delete(database.items)
          ..where((item) => item.id.equals(itemId)))
        .go();
    expect(await contains('updatedindex'), isFalse);
    expect(await contains('renamedindex'), isFalse);
  });
}
