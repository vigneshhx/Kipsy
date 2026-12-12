import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/database/vault_repository.dart';
import 'package:kipsy/core/services/metadata_service.dart';
import 'package:kipsy/core/services/share_intent_service.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

void main() {
  late AppDatabase database;
  late StreamController<List<SharedMediaFile>> mediaController;
  late Directory tempDirectory;
  late MetadataService metadataService;
  late ShareIntentService shareIntentService;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    tempDirectory = await Directory.systemTemp.createTemp('share-intent-test');
    mediaController = StreamController<List<SharedMediaFile>>.broadcast(
      sync: true,
    );
    metadataService = MetadataService(
      client: MockClient((_) async => http.Response(
            '''
            <meta property="og:title" content="Shared article">
            <meta property="og:description" content="Article summary">
            ''',
            200,
          )),
    );
    ReceiveSharingIntent.setMockValues(
      initialMedia: [
        SharedMediaFile(
          path: 'Text received on cold start',
          type: SharedMediaType.text,
        ),
      ],
      mediaStream: mediaController.stream,
    );
    shareIntentService = ShareIntentService(
      vaultRepository: VaultRepository(database),
      metadataService: metadataService,
      documentsDirectory: Directory('${tempDirectory.path}/documents'),
    );
  });

  tearDown(() async {
    await shareIntentService.dispose();
    await mediaController.close();
    metadataService.close();
    await database.close();
    await tempDirectory.delete(recursive: true);
  });

  test('saves cold-start text, background URLs, and shared images', () async {
    await shareIntentService.start();
    await shareIntentService.pendingWork;

    mediaController.add([
      SharedMediaFile(
        path: 'Read this https://example.com/article',
        type: SharedMediaType.text,
      ),
    ]);
    await shareIntentService.pendingWork;

    final sourceImage = File('${tempDirectory.path}/photo.png');
    await sourceImage.writeAsBytes([1, 2, 3]);
    mediaController.add([
      SharedMediaFile(
        path: sourceImage.path,
        type: SharedMediaType.image,
        mimeType: 'image/png',
      ),
    ]);
    await shareIntentService.pendingWork;

    final items = await database.select(database.items).get();
    expect(items, hasLength(3));

    expect(items[0].title, 'Text received on cold start');
    expect(items[0].content, 'Text received on cold start');
    expect(items[0].type, 'text');

    expect(items[1].title, 'Shared article');
    expect(items[1].content, 'Article summary');
    expect(items[1].url, 'https://example.com/article');
    expect(items[1].type, 'link');

    expect(items[2].title, 'photo');
    expect(items[2].type, 'image');
    expect(items[2].localPath, isNotEmpty);
    expect(await File(items[2].localPath).readAsBytes(), [1, 2, 3]);
  });
}
