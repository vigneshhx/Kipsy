import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/services/search_service.dart';

void main() {
  late AppDatabase database;
  late SearchService service;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = SearchService(database);
  });

  tearDown(() => database.close());

  test('matches prefixes and ranks results by relevance', () async {
    final lessRelevantId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'needlework',
            content: 'A short note',
            url: '',
            type: 'text',
            localPath: '',
          ),
        );
    final moreRelevantId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'A note',
            content: 'needle needle needle needle needle',
            url: '',
            type: 'text',
            localPath: '',
          ),
        );

    final results = await service.search('need');

    expect(results.map((item) => item.id), [moreRelevantId, lessRelevantId]);
    expect(results.first, isA<Item>());
  });

  test('removes FTS syntax characters and handles empty sanitized queries',
      () async {
    final itemId = await database.into(database.items).insert(
          ItemsCompanion.insert(
            title: 'needlework',
            content: '',
            url: '',
            type: 'text',
            localPath: '',
          ),
        );

    expect((await service.search('need"*')).map((item) => item.id), [itemId]);
    expect(await service.search('need" OR *'), isEmpty);
    expect(await service.search('*** : ()'), isEmpty);
    expect(await service.search('   '), isEmpty);
  });
}
