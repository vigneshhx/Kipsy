import 'dart:io';

import 'package:photo_manager/photo_manager.dart';

import '../database/vault_repository.dart';

abstract interface class ScreenshotMediaProvider {
  Future<PermissionState> requestPermission();

  Future<List<AssetPathEntity>> getScreenshotAlbums();

  Future<List<AssetEntity>> getImagePage(
    AssetPathEntity album, {
    required int page,
    required int pageSize,
  });

  Future<File?> getFile(AssetEntity asset);
}

class ScreenshotScannerService {
  ScreenshotScannerService({
    required VaultRepository vaultRepository,
    ScreenshotMediaProvider? mediaProvider,
  })  : _vaultRepository = vaultRepository,
        _mediaProvider =
            mediaProvider ?? _PhotoManagerScreenshotMediaProvider();

  final VaultRepository _vaultRepository;
  final ScreenshotMediaProvider _mediaProvider;

  Future<PermissionState> requestPermission() =>
      _mediaProvider.requestPermission();

  Future<List<String>> getScreenshotImagePaths({
    int page = 0,
    int pageSize = 50,
  }) async {
    if (page < 0) {
      throw ArgumentError.value(page, 'page', 'Must be zero or greater');
    }
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be greater than 0');
    }

    final permission = await requestPermission();
    if (!permission.hasAccess) return const [];

    final albums = await _mediaProvider.getScreenshotAlbums();
    AssetPathEntity? screenshotsAlbum;
    for (final album in albums) {
      if (_isScreenshotsAlbum(album)) {
        screenshotsAlbum = album;
        break;
      }
    }
    if (screenshotsAlbum == null) return const [];

    final storedPaths = await _vaultRepository.getStoredLocalPaths();
    final assets = await _mediaProvider.getImagePage(
      screenshotsAlbum,
      page: page,
      pageSize: pageSize,
    );
    final paths = <String>[];

    for (final asset in assets) {
      final file = await _mediaProvider.getFile(asset);
      if (file == null || file.path.isEmpty || !storedPaths.add(file.path)) {
        continue;
      }
      paths.add(file.path);
    }
    return paths;
  }

  bool _isScreenshotsAlbum(AssetPathEntity album) {
    return album.name.trim().toLowerCase() == 'screenshots' ||
        album.albumTypeEx?.darwin?.subtype ==
            PMDarwinAssetCollectionSubtype.smartAlbumScreenshots;
  }
}

class _PhotoManagerScreenshotMediaProvider implements ScreenshotMediaProvider {
  static const _permissionRequest = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: false,
    ),
  );
  static final _assetFilter = FilterOptionGroup(
    orders: const [
      OrderOption(type: OrderOptionType.createDate, asc: false),
    ],
  );

  @override
  Future<PermissionState> requestPermission() =>
      PhotoManager.requestPermissionExtend(
        requestOption: _permissionRequest,
      );

  @override
  Future<List<AssetPathEntity>> getScreenshotAlbums() =>
      PhotoManager.getAssetPathList(
        hasAll: false,
        onlyAll: false,
        type: RequestType.image,
        filterOption: _assetFilter,
      );

  @override
  Future<List<AssetEntity>> getImagePage(
    AssetPathEntity album, {
    required int page,
    required int pageSize,
  }) =>
      album.getAssetListPaged(
        page: page,
        size: pageSize,
        type: RequestType.image,
      );

  @override
  Future<File?> getFile(AssetEntity asset) => asset.file;
}
