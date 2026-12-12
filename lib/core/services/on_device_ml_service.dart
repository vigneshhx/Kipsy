import 'dart:io';
import 'dart:ui' show DartPluginRegistrant, RootIsolateToken;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../database/app_database.dart';

class OnDeviceMlService {
  OnDeviceMlService(this._database);

  final AppDatabase _database;

  Future<String> analyzeAndUpdateItem({
    required int itemId,
    required String imagePath,
  }) async {
    if (itemId <= 0) {
      throw ArgumentError.value(itemId, 'itemId', 'Must be greater than 0');
    }
    if (imagePath.trim().isEmpty) {
      throw ArgumentError.value(imagePath, 'imagePath', 'Must not be empty');
    }
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError(
        'Google ML Kit text recognition is supported on Android and iOS only.',
      );
    }

    final item = await (_database.select(
      _database.items,
    )..where((row) => row.id.equals(itemId))).getSingleOrNull();
    if (item == null) {
      throw StateError('Item $itemId does not exist');
    }

    if (!await File(imagePath).exists()) {
      throw FileSystemException('Image file does not exist', imagePath);
    }

    final rootIsolateToken = RootIsolateToken.instance;
    if (rootIsolateToken == null) {
      throw StateError('Image analysis must be started from the root isolate');
    }

    final extractedText = await compute(
      _analyzeImageInBackground,
      _ImageAnalysisRequest(
        imagePath: imagePath,
        rootIsolateToken: rootIsolateToken,
      ),
      debugLabel: 'OnDeviceMlService.analyzeImage',
    );

    final updatedRows =
        await (_database.update(_database.items)
              ..where((row) => row.id.equals(itemId)))
            .write(ItemsCompanion(extractedText: Value(extractedText)));
    if (updatedRows == 0) {
      throw StateError('Item $itemId no longer exists');
    }

    return extractedText;
  }
}

class _ImageAnalysisRequest {
  const _ImageAnalysisRequest({
    required this.imagePath,
    required this.rootIsolateToken,
  });

  final String imagePath;
  final RootIsolateToken rootIsolateToken;
}

Future<String> _analyzeImageInBackground(_ImageAnalysisRequest request) async {
  DartPluginRegistrant.ensureInitialized();
  BackgroundIsolateBinaryMessenger.ensureInitialized(request.rootIsolateToken);

  final imageClassifier = await ImageClassifier.create(
    ImageClassifierOptions(
      model: VisionModels.imageClassifier,
      maxResults: 5,
      scoreThreshold: 0.2,
    ),
  );
  final textRecognizer = TextRecognizer();

  try {
    final recognizedText = await textRecognizer.processImage(
      InputImage.fromFilePath(request.imagePath),
    );
    final classifications = await imageClassifier.classify(
      VisionImage.fromFile(request.imagePath),
    );
    final concepts = classifications.classifications
        .expand((classification) => classification.categories)
        .map(
          (category) =>
              (category.displayName ?? category.categoryName)?.trim() ?? '',
        )
        .where((name) => name.isNotEmpty)
        .toSet()
        .take(5)
        .join(', ');

    final sections = <String>[];
    final text = recognizedText.text.trim();
    if (text.isNotEmpty) sections.add('Text:\n$text');
    if (concepts.isNotEmpty) sections.add('Visual concepts: $concepts');
    return sections.join('\n\n');
  } finally {
    try {
      await textRecognizer.close();
    } finally {
      await imageClassifier.dispose();
    }
  }
}
