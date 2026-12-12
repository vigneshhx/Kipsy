import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../models/public_collection.dart';

class SafetyService {
  SafetyService({
    required this.database,
    SharedPreferences? preferences,
    DateTime Function()? clock,
  }) : _preferences = preferences == null
           ? SharedPreferences.getInstance()
           : Future.value(preferences),
       _clock = clock ?? DateTime.now;

  static const _bannedHashesKey = 'safety_banned_collection_hashes';
  static final _sha256Pattern = RegExp(r'^[0-9a-fA-F]{64}$');

  final AppDatabase database;
  final Future<SharedPreferences> _preferences;
  final DateTime Function() _clock;

  Future<void> blockUser(String userId, {DateTime? blockedAt}) async {
    if (userId.trim().isEmpty) {
      throw const FormatException('User ID cannot be empty');
    }

    await database
        .into(database.blocklist)
        .insertOnConflictUpdate(
          BlocklistCompanion.insert(
            userId: userId,
            blockedAt: blockedAt ?? _clock(),
          ),
        );
  }

  Future<void> unblockUser(String userId) async {
    await (database.delete(
      database.blocklist,
    )..where((entry) => entry.userId.equals(userId))).go();
  }

  Future<bool> isUserBlocked(String userId) async {
    final entry = await (database.select(
      database.blocklist,
    )..where((row) => row.userId.equals(userId))).getSingleOrNull();
    return entry != null;
  }

  Future<void> syncBannedHashes(Iterable<String> hashes) async {
    final normalizedHashes = <String>{};
    for (final hash in hashes) {
      if (!_sha256Pattern.hasMatch(hash)) {
        throw FormatException('Invalid SHA-256 hash: $hash');
      }
      normalizedHashes.add(hash.toLowerCase());
    }

    final saved = await (await _preferences).setStringList(
      _bannedHashesKey,
      normalizedHashes.toList()..sort(),
    );
    if (!saved) {
      throw StateError('Unable to save banned collection hashes');
    }
  }

  Future<bool> isCollectionAllowed({
    required PublicCollection collection,
    required String payload,
  }) async {
    if (await isUserBlocked(collection.authorId)) return false;
    return !await isPayloadBanned(payload);
  }

  Future<bool> isPayloadBanned(String payload) async {
    final hashes =
        (await _preferences).getStringList(_bannedHashesKey) ?? const [];
    return hashes.contains(hashPayload(payload));
  }

  static String hashPayload(String payload) =>
      sha256.convert(utf8.encode(payload)).toString();
}
