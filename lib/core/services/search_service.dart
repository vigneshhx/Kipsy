import 'package:drift/drift.dart';

import '../database/app_database.dart';

class SearchService {
  SearchService(this._database);

  final AppDatabase _database;

  Future<List<Item>> search(String query) async {
    final sanitizedQuery = query
        .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true), '')
        .trim();
    if (sanitizedQuery.isEmpty) return [];

    final matchQuery = sanitizedQuery
        .split(RegExp(r'\s+'))
        .map((term) => '"$term"*')
        .join(' AND ');

    return _database
        .customSelect(
          '''
          SELECT items.*
          FROM items
          JOIN items_fts ON items_fts.rowid = items.id
          WHERE items_fts MATCH ?
          ORDER BY bm25(items_fts), items.id
          ''',
          variables: [Variable.withString(matchQuery)],
          readsFrom: {_database.items},
        )
        .map((row) => _database.items.map(row.data))
        .get();
  }
}
