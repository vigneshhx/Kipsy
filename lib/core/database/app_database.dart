import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get url => text()();
  TextColumn get type => text()();
  TextColumn get localPath => text()();
  TextColumn get extractedText => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Collections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {name},
      ];
}

class ItemTags extends Table {
  IntColumn get itemId =>
      integer().references(Items, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId =>
      integer().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {itemId, tagId};
}

class ItemCollections extends Table {
  IntColumn get itemId =>
      integer().references(Items, #id, onDelete: KeyAction.cascade)();
  IntColumn get collectionId =>
      integer().references(Collections, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {itemId, collectionId};
}

class Blocklist extends Table {
  TextColumn get userId => text()();
  DateTimeColumn get blockedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {userId};
}

@DriftDatabase(tables: [
  Items,
  Collections,
  Tags,
  ItemTags,
  ItemCollections,
  Blocklist,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          await _createItemsFts();
        },
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.createTable(itemCollections);
          }
          if (from < 3) {
            await customStatement('''
              DELETE FROM item_tags
              WHERE EXISTS (
                SELECT 1
                FROM tags AS duplicate
                JOIN tags AS canonical
                  ON canonical.name = duplicate.name
                 AND canonical.id < duplicate.id
                WHERE duplicate.id = item_tags.tag_id
                  AND EXISTS (
                    SELECT 1
                    FROM item_tags AS existing
                    WHERE existing.item_id = item_tags.item_id
                      AND existing.tag_id = canonical.id
                  )
              )
            ''');
            await customStatement('''
              UPDATE item_tags
              SET tag_id = (
                SELECT MIN(canonical.id)
                FROM tags AS duplicate
                JOIN tags AS canonical ON canonical.name = duplicate.name
                WHERE duplicate.id = item_tags.tag_id
              )
              WHERE tag_id IN (
                SELECT duplicate.id
                FROM tags AS duplicate
                WHERE duplicate.id != (
                  SELECT MIN(canonical.id)
                  FROM tags AS canonical
                  WHERE canonical.name = duplicate.name
                )
              )
            ''');
            await customStatement('''
              DELETE FROM tags
              WHERE id NOT IN (
                SELECT MIN(id) FROM tags GROUP BY name
              )
            ''');
            await migrator.alterTable(TableMigration(tags));
          }
          if (from < 4) {
            await migrator.addColumn(items, items.extractedText);
            await _createItemsFts();
          }
          if (from < 5) {
            await migrator.createTable(blocklist);
          }
        },
      );

  Future<void> _createItemsFts() async {
    await customStatement('''
      CREATE VIRTUAL TABLE items_fts USING fts5(
        title,
        content,
        url,
        tags,
        extracted_text
      )
    ''');
    await customStatement('''
      INSERT INTO items_fts(rowid, title, content, url, tags, extracted_text)
      SELECT items.id,
             items.title,
             items.content,
             items.url,
             COALESCE((
               SELECT group_concat(tags.name, ' ')
               FROM item_tags
               JOIN tags ON tags.id = item_tags.tag_id
               WHERE item_tags.item_id = items.id
             ), ''),
             items.extracted_text
      FROM items
    ''');

    await customStatement('''
      CREATE TRIGGER items_fts_after_insert
      AFTER INSERT ON items
      BEGIN
        INSERT INTO items_fts(rowid, title, content, url, tags, extracted_text)
        VALUES (
          NEW.id,
          NEW.title,
          NEW.content,
          NEW.url,
          COALESCE((
            SELECT group_concat(tags.name, ' ')
            FROM item_tags
            JOIN tags ON tags.id = item_tags.tag_id
            WHERE item_tags.item_id = NEW.id
          ), ''),
          NEW.extracted_text
        );
      END
    ''');
    await customStatement('''
      CREATE TRIGGER items_fts_after_update
      AFTER UPDATE ON items
      BEGIN
        DELETE FROM items_fts WHERE rowid = OLD.id;
        INSERT INTO items_fts(rowid, title, content, url, tags, extracted_text)
        VALUES (
          NEW.id,
          NEW.title,
          NEW.content,
          NEW.url,
          COALESCE((
            SELECT group_concat(tags.name, ' ')
            FROM item_tags
            JOIN tags ON tags.id = item_tags.tag_id
            WHERE item_tags.item_id = NEW.id
          ), ''),
          NEW.extracted_text
        );
      END
    ''');
    await customStatement('''
      CREATE TRIGGER items_fts_after_delete
      AFTER DELETE ON items
      BEGIN
        DELETE FROM items_fts WHERE rowid = OLD.id;
      END
    ''');

    await customStatement('''
      CREATE TRIGGER items_fts_after_item_tag_insert
      AFTER INSERT ON item_tags
      BEGIN
        UPDATE items_fts
        SET tags = COALESCE((
          SELECT group_concat(tags.name, ' ')
          FROM item_tags
          JOIN tags ON tags.id = item_tags.tag_id
          WHERE item_tags.item_id = NEW.item_id
        ), '')
        WHERE rowid = NEW.item_id;
      END
    ''');
    await customStatement('''
      CREATE TRIGGER items_fts_after_item_tag_delete
      AFTER DELETE ON item_tags
      BEGIN
        UPDATE items_fts
        SET tags = COALESCE((
          SELECT group_concat(tags.name, ' ')
          FROM item_tags
          JOIN tags ON tags.id = item_tags.tag_id
          WHERE item_tags.item_id = OLD.item_id
        ), '')
        WHERE rowid = OLD.item_id;
      END
    ''');
    await customStatement('''
      CREATE TRIGGER items_fts_after_tag_update
      AFTER UPDATE OF name ON tags
      BEGIN
        UPDATE items_fts
        SET tags = COALESCE((
          SELECT group_concat(tags.name, ' ')
          FROM item_tags
          JOIN tags ON tags.id = item_tags.tag_id
          WHERE item_tags.item_id = items_fts.rowid
        ), '')
        WHERE rowid IN (
          SELECT item_id FROM item_tags WHERE tag_id = NEW.id
        );
      END
    ''');
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'kipsy.sqlite'));

    return NativeDatabase.createInBackground(
      file,
      setup: (database) => database.execute('PRAGMA journal_mode=WAL'),
    );
  });
}
