import 'dart:async';

import 'app_database.dart';
import 'daos/vault_dao.dart';

class VaultRepository {
  VaultRepository(AppDatabase database) : _dao = VaultDao(database);

  final VaultDao _dao;

  Stream<List<Item>> watchAllItems() => _dao.watchAllItems();

  Stream<List<Item>> watchItemsByCollectionId(int collectionId) =>
      _dao.watchItemsByCollectionId(collectionId);

  Stream<ItemWithTags?> watchItemById(int id) => _dao.watchItemById(id);

  Future<Set<String>> getStoredLocalPaths() => _dao.getStoredLocalPaths();

  Future<int> insertItem({
    required String title,
    required String content,
    required String url,
    required String type,
    required String localPath,
    DateTime? createdAt,
  }) =>
      _dao.insertItem(
        title: title,
        content: content,
        url: url,
        type: type,
        localPath: localPath,
        createdAt: createdAt,
      );

  Future<void> updateItemTags(int itemId, Iterable<String> tagNames) =>
      _dao.updateItemTags(itemId, tagNames);

  Future<void> moveItemToCollection(int itemId, int collectionId) =>
      _dao.moveItemToCollection(itemId, collectionId);

  Future<void> deleteItem(int itemId) => _dao.deleteItem(itemId);
}
