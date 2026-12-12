import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/link_metadata.dart';

class MetadataService {
  MetadataService({
    http.Client? client,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<LinkMetadata?> fetchMetadata(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }

    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final document = html_parser.parse(response.body);
      final title = _metaContent(document, 'og:title') ??
          _cleanText(document.querySelector('title')?.text);
      final description = _metaContent(document, 'og:description');
      final image = _metaContent(document, 'og:image');

      return LinkMetadata(
        title: title,
        description: description,
        imageUrl: image == null ? null : uri.resolve(image).toString(),
      );
    } on Exception {
      return null;
    }
  }

  void close() => _client.close();

  String? _metaContent(dom.Document document, String property) {
    final content = document
        .querySelector('meta[property="$property"]')
        ?.attributes['content'];
    return _cleanText(content);
  }

  String? _cleanText(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
