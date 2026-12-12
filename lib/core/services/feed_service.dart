import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/public_collection.dart';
import 'safety_service.dart';

class FeedService {
  FeedService({
    required this.revocationListUrl,
    required this.safetyService,
    http.Client? client,
    SharedPreferences? preferences,
    this.cacheTtl = const Duration(minutes: 15),
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _preferences = preferences == null
           ? SharedPreferences.getInstance()
           : Future.value(preferences),
       _clock = clock ?? DateTime.now;

  static const _revokedCollectionUrlsKey = 'revokedCollectionUrls';
  static const _cacheKeyPrefix = 'public_collection_';

  final Uri revocationListUrl;
  final http.Client _client;
  final SafetyService safetyService;
  final Future<SharedPreferences> _preferences;
  final Duration cacheTtl;
  final DateTime Function() _clock;

  Future<PublicCollection?> fetchCollection(Uri collectionUrl) async {
    _validateUrl(collectionUrl, 'collection');
    _validateUrl(revocationListUrl, 'revocation list');

    final preferences = await _preferences;
    final cacheKey = _cacheKey(collectionUrl);
    final revokedUrls = await _fetchRevokedUrls();
    final collectionUrlString = collectionUrl.toString();
    if (revokedUrls.contains(collectionUrlString)) {
      if (preferences.containsKey(cacheKey)) {
        final removed = await preferences.remove(cacheKey);
        if (!removed) {
          throw StateError('Unable to remove revoked collection from cache');
        }
      }
      return null;
    }

    final cached = await _readCache(preferences, cacheKey);
    if (cached != null) {
      final allowed = await safetyService.isCollectionAllowed(
        collection: cached.collection,
        payload: cached.body,
      );
      if (allowed) return cached.collection;
      await _removeCache(preferences, cacheKey);
      return null;
    }

    final response = await _client.get(collectionUrl);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Unable to fetch collection: HTTP ${response.statusCode}',
        collectionUrl,
      );
    }

    final collection = _parseCollection(response.body);
    final allowed = await safetyService.isCollectionAllowed(
      collection: collection,
      payload: response.body,
    );
    if (!allowed) return null;

    final cacheValue = jsonEncode({
      'cachedAt': _clock().millisecondsSinceEpoch,
      'body': response.body,
    });
    final cachedSuccessfully = await preferences.setString(
      cacheKey,
      cacheValue,
    );
    if (!cachedSuccessfully) {
      throw StateError('Unable to cache public collection');
    }
    return collection;
  }

  Future<Set<String>> _fetchRevokedUrls() async {
    final response = await _client.get(revocationListUrl);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Unable to fetch revocation list: HTTP ${response.statusCode}',
        revocationListUrl,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Revocation list must be a JSON object');
    }
    final rawUrls = decoded[_revokedCollectionUrlsKey];
    if (rawUrls is! List || rawUrls.any((url) => url is! String)) {
      throw const FormatException(
        'Revocation list revokedCollectionUrls must be a list of URLs',
      );
    }
    return rawUrls.cast<String>().toSet();
  }

  Future<({String body, PublicCollection collection})?> _readCache(
    SharedPreferences preferences,
    String cacheKey,
  ) async {
    final cachedValue = preferences.getString(cacheKey);
    if (cachedValue == null) return null;

    try {
      final decoded = jsonDecode(cachedValue);
      if (decoded is! Map<String, dynamic> ||
          decoded['cachedAt'] is! int ||
          decoded['body'] is! String) {
        throw const FormatException('Invalid collection cache entry');
      }

      final cachedAt = DateTime.fromMillisecondsSinceEpoch(
        decoded['cachedAt'] as int,
      );
      if (!_clock().isBefore(cachedAt.add(cacheTtl))) {
        await preferences.remove(cacheKey);
        return null;
      }
      final body = decoded['body'] as String;
      return (body: body, collection: _parseCollection(body));
    } on FormatException {
      await preferences.remove(cacheKey);
      return null;
    }
  }

  Future<void> _removeCache(
    SharedPreferences preferences,
    String cacheKey,
  ) async {
    if (preferences.containsKey(cacheKey)) {
      final removed = await preferences.remove(cacheKey);
      if (!removed) {
        throw StateError('Unable to remove filtered collection from cache');
      }
    }
  }

  PublicCollection _parseCollection(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Collection must be a JSON object');
    }
    return PublicCollection.fromJson(decoded);
  }

  String _cacheKey(Uri collectionUrl) =>
      '$_cacheKeyPrefix${Uri.encodeComponent(collectionUrl.toString())}';

  void _validateUrl(Uri url, String description) {
    if (!url.hasAuthority ||
        url.host.isEmpty ||
        (url.scheme != 'http' && url.scheme != 'https')) {
      throw FormatException('Invalid $description URL', url);
    }
  }

  void close() => _client.close();
}
