import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kipsy/core/services/metadata_service.dart';

void main() {
  test('reads OpenGraph metadata and resolves relative image URLs', () async {
    final service = MetadataService(
      client: MockClient((_) async => http.Response(
            '''
            <html>
              <head>
                <meta property="og:title" content=" Article title ">
                <meta property="og:description" content="Description">
                <meta property="og:image" content="/images/preview.png">
                <title>Fallback title</title>
              </head>
            </html>
            ''',
            200,
          )),
    );

    final metadata =
        await service.fetchMetadata('https://example.com/article/page');

    expect(metadata?.title, 'Article title');
    expect(metadata?.description, 'Description');
    expect(metadata?.imageUrl, 'https://example.com/images/preview.png');
  });

  test('falls back to the standard title when OpenGraph title is absent',
      () async {
    final service = MetadataService(
      client: MockClient((_) async => http.Response(
            '<html><head><title>Page title</title></head></html>',
            200,
          )),
    );

    final metadata = await service.fetchMetadata('https://example.com');

    expect(metadata?.title, 'Page title');
    expect(metadata?.description, isNull);
    expect(metadata?.imageUrl, isNull);
  });

  test('returns null for invalid URLs, HTTP failures, and request errors',
      () async {
    final service = MetadataService(
      client: MockClient((_) async => http.Response('Unavailable', 503)),
    );

    expect(await service.fetchMetadata('not a URL'), isNull);
    expect(await service.fetchMetadata('https://example.com'), isNull);

    final failingService = MetadataService(
      client: MockClient((_) async {
        throw http.ClientException('Connection failed');
      }),
    );
    expect(await failingService.fetchMetadata('https://example.com'), isNull);
  });

  test('returns null when the request times out', () async {
    final service = MetadataService(
      client: MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 1),
    );

    expect(await service.fetchMetadata('https://example.com'), isNull);
  });
}
