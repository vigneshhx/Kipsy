import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/models/public_collection.dart';
import 'package:kipsy/core/services/safety_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;
  late SafetyService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = SafetyService(
      database: database,
      preferences: await SharedPreferences.getInstance(),
    );
  });

  tearDown(() => database.close());

  test('blocks and unblocks authors in the local Drift blocklist', () async {
    final blockedAt = DateTime.utc(2026, 12, 12);

    await service.blockUser('owner-1', blockedAt: blockedAt);

    expect(await service.isUserBlocked('owner-1'), isTrue);
    final entry = await database.select(database.blocklist).getSingle();
    expect(entry.userId, 'owner-1');
    expect(entry.blockedAt.isAtSameMomentAs(blockedAt), isTrue);

    await service.unblockUser('owner-1');

    expect(await service.isUserBlocked('owner-1'), isFalse);
  });

  test('syncs and checks SHA-256 hashes of collection payloads', () async {
    const payload = '{"schemaVersion":2}';
    final hash = SafetyService.hashPayload(payload);

    expect(
      SafetyService.hashPayload('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    await service.syncBannedHashes([hash.toUpperCase(), hash]);

    expect(await service.isPayloadBanned(payload), isTrue);
    expect(await service.isPayloadBanned('{"schemaVersion":3}'), isFalse);
    await expectLater(
      service.syncBannedHashes(['not-a-sha256-hash']),
      throwsA(isA<FormatException>()),
    );
  });

  test('allows a collection only when its author is unblocked and payload '
      'is not banned', () async {
    const payload = '{"schemaVersion":2}';
    final collection = PublicCollection(
      id: 1,
      name: 'Reading',
      authorId: 'owner-1',
      createdAt: DateTime.utc(2026, 12, 12),
      items: const [],
    );

    expect(
      await service.isCollectionAllowed(
        collection: collection,
        payload: payload,
      ),
      isTrue,
    );

    await service.blockUser('owner-1');
    expect(
      await service.isCollectionAllowed(
        collection: collection,
        payload: payload,
      ),
      isFalse,
    );

    await service.unblockUser('owner-1');
    await service.syncBannedHashes([SafetyService.hashPayload(payload)]);
    expect(
      await service.isCollectionAllowed(
        collection: collection,
        payload: payload,
      ),
      isFalse,
    );
  });
}
