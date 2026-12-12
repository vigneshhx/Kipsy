import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../database/vault_repository.dart';
import 'metadata_service.dart';

class ShareIntentService {
  ShareIntentService({
    required VaultRepository vaultRepository,
    required MetadataService metadataService,
    Directory? documentsDirectory,
  })  : _vaultRepository = vaultRepository,
        _metadataService = metadataService,
        _documentsDirectory = documentsDirectory,
        _intent = ReceiveSharingIntent.instance;

  final VaultRepository _vaultRepository;
  final MetadataService _metadataService;
  final Directory? _documentsDirectory;
  final ReceiveSharingIntent _intent;
  final List<StreamSubscription<List<SharedMediaFile>>> _subscriptions = [];

  Future<void> _pendingWork = Future<void>.value();
  bool _started = false;

  @visibleForTesting
  Future<void> get pendingWork => _pendingWork;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      _subscriptions.add(
        _intent.getMediaStream().listen(
          _receiveMedia,
          onError: (Object error, StackTrace stackTrace) {
            _reportError(error, stackTrace);
          },
        ),
      );

      final initialMedia = await _intent.getInitialMedia();
      for (final media in initialMedia) {
        _enqueue(media);
      }
      if (initialMedia.isNotEmpty) {
        unawaited(_resetAfter(_pendingWork));
      }
    } on Object catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await Future.wait(
        _subscriptions.map((subscription) => subscription.cancel()));
    await _pendingWork;
  }

  Future<void> saveSharedText(String sharedText) async {
    final text = sharedText.trim();
    if (text.isEmpty) return;

    final url = _findUrl(text);
    if (url == null) {
      await _vaultRepository.insertItem(
        title: _titleFromText(text),
        content: text,
        url: '',
        type: 'text',
        localPath: '',
      );
      return;
    }

    final metadata = await _metadataService.fetchMetadata(url);
    final uri = Uri.parse(url);
    await _vaultRepository.insertItem(
      title: metadata?.title ?? uri.host,
      content: metadata?.description ?? text.replaceFirst(url, '').trim(),
      url: url,
      type: 'link',
      localPath: '',
    );
  }

  Future<void> saveSharedImage(SharedMediaFile sharedImage) async {
    final imagePath = _filePath(sharedImage.path);
    final source = File(imagePath);
    if (!await source.exists()) {
      throw FileSystemException('Shared image does not exist', imagePath);
    }

    final documentsDirectory =
        _documentsDirectory ?? await getApplicationDocumentsDirectory();
    final imageDirectory =
        Directory(p.join(documentsDirectory.path, 'shared_images'));
    await imageDirectory.create(recursive: true);

    final extension = p.extension(imagePath).isNotEmpty
        ? p.extension(imagePath)
        : _extensionForMimeType(sharedImage.mimeType);
    final storedFile = File(
      p.join(
        imageDirectory.path,
        '${DateTime.now().microsecondsSinceEpoch}$extension',
      ),
    );
    await source.copy(storedFile.path);

    await _vaultRepository.insertItem(
      title: p.basenameWithoutExtension(imagePath).isEmpty
          ? 'Shared image'
          : p.basenameWithoutExtension(imagePath),
      content: sharedImage.message?.trim() ?? '',
      url: '',
      type: 'image',
      localPath: storedFile.path,
    );
  }

  void _receiveMedia(List<SharedMediaFile> media) {
    for (final item in media) {
      _enqueue(item);
    }
  }

  void _enqueue(SharedMediaFile item) {
    _pendingWork = _pendingWork.then((_) async {
      try {
        if (_isImage(item)) {
          await saveSharedImage(item);
        } else if (item.type == SharedMediaType.text ||
            item.type == SharedMediaType.url) {
          final text = [item.path, item.message]
              .whereType<String>()
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)
              .join('\n');
          await saveSharedText(text);
        }
      } on Object catch (error, stackTrace) {
        _reportError(error, stackTrace);
      }
    });
  }

  Future<void> _resetAfter(Future<void> processing) async {
    await processing;
    try {
      await _intent.reset();
    } on Object catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  bool _isImage(SharedMediaFile item) {
    if (item.type == SharedMediaType.image ||
        item.mimeType?.startsWith('image/') == true) {
      return true;
    }
    return const {
      '.bmp',
      '.gif',
      '.heic',
      '.jpeg',
      '.jpg',
      '.png',
      '.tif',
      '.tiff',
      '.webp',
    }.contains(p.extension(item.path).toLowerCase());
  }

  String _filePath(String path) {
    final uri = Uri.tryParse(path);
    return uri?.scheme == 'file' ? uri!.toFilePath() : path;
  }

  String _extensionForMimeType(String? mimeType) {
    return switch (mimeType) {
      'image/jpeg' => '.jpg',
      'image/png' => '.png',
      'image/gif' => '.gif',
      'image/webp' => '.webp',
      'image/heic' => '.heic',
      _ => '.img',
    };
  }

  String? _findUrl(String text) {
    final match = RegExp(
      r'''https?://[^\s<>"']+''',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;

    final candidate = match.group(0)!.replaceFirst(
          RegExp(r'[),.;!?]+$'),
          '',
        );
    final uri = Uri.tryParse(candidate);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return candidate;
  }

  String _titleFromText(String text) {
    final firstLine = text.split('\n').first.trim();
    return firstLine.length > 80
        ? '${firstLine.substring(0, 77)}...'
        : firstLine;
  }

  void _reportError(Object error, StackTrace stackTrace) {
    debugPrint('Share intent processing failed: $error\n$stackTrace');
  }
}
