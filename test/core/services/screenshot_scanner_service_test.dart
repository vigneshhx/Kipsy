import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/database/vault_repository.dart';
import 'package:kipsy/core/services/screenshot_scanner_service.dart';
import 'package:photo_manager/photo_manager.dart';

void main() {
  late AppDatabase database;
  late VaultRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = VaultRepository(database);
  });

  tearDown(() => database.close());

  test('requests one screenshot page and excludes paths already saved',
      () async {
    const storedPath = '/device/screenshots/saved.png';
    const newPath = '/device/screenshots/new.png';
    await repository.insertItem(
      title: 'Saved screenshot',
      content: '',
      url: '',
      type: 'image',
      localPath: storedPath,
    );

    final screenshots = AssetPathEntity(id: 'screenshots', name: 'Screenshots');
    final camera = AssetPathEntity(id: 'camera', name: 'Camera');
    final provider = _FakeScreenshotMediaProvider(
      albums: [camera, screenshots],
      pages: {
        2: [
          _asset('saved'),
          _asset('new'),
        ],
      },
      filePaths: {
        'saved': storedPath,
        'new': newPath,
      },
    );
    final service = ScreenshotScannerService(
      vaultRepository: repository,
      mediaProvider: provider,
    );

    final paths = await service.getScreenshotImagePaths(page: 2, pageSize: 2);

    expect(paths, [newPath]);
    expect(provider.lastPage, 2);
    expect(provider.lastPageSize, 2);
    expect(provider.requestedAlbum?.id, 'screenshots');
  });

  test('does not query albums when media permission is denied', () async {
    final provider = _FakeScreenshotMediaProvider(
      permission: PermissionState.denied,
      albums: [AssetPathEntity(id: 'screenshots', name: 'Screenshots')],
    );
    final service = ScreenshotScannerService(
      vaultRepository: repository,
      mediaProvider: provider,
    );

    expect(await service.getScreenshotImagePaths(), isEmpty);
    expect(provider.albumQueryCount, 0);
  });
}

AssetEntity _asset(String id) => AssetEntity(
      id: id,
      typeInt: AssetType.image.index,
      width: 1,
      height: 1,
    );

class _FakeScreenshotMediaProvider implements ScreenshotMediaProvider {
  _FakeScreenshotMediaProvider({
    this.permission = PermissionState.authorized,
    this.albums = const [],
    this.pages = const {},
    this.filePaths = const {},
  });

  final PermissionState permission;
  final List<AssetPathEntity> albums;
  final Map<int, List<AssetEntity>> pages;
  final Map<String, String> filePaths;

  int albumQueryCount = 0;
  int? lastPage;
  int? lastPageSize;
  AssetPathEntity? requestedAlbum;

  @override
  Future<PermissionState> requestPermission() async => permission;

  @override
  Future<List<AssetPathEntity>> getScreenshotAlbums() async {
    albumQueryCount++;
    return albums;
  }

  @override
  Future<List<AssetEntity>> getImagePage(
    AssetPathEntity album, {
    required int page,
    required int pageSize,
  }) async {
    requestedAlbum = album;
    lastPage = page;
    lastPageSize = pageSize;
    return pages[page] ?? const [];
  }

  @override
  Future<File?> getFile(AssetEntity asset) async {
    final path = filePaths[asset.id];
    return path == null ? null : File(path);
  }
}
