import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/validators.dart';

class ProfileService {
  ProfileService({FirebaseFirestore? firestore, FirebaseAuth? firebaseAuth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  static const _profilesCollection = 'profiles';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  static bool isValidHandle(String handle) =>
      Validators.isValidUsername(_normalizeHandle(handle));

  Future<bool> isHandleAvailable(String handle) async {
    final username = _validatedUsername(handle);
    final profile = await _profileDocument(username).get();
    if (!profile.exists) return true;

    final currentUserId = _firebaseAuth.currentUser?.uid;
    return currentUserId != null && profile.data()?['userId'] == currentUserId;
  }

  Future<void> claimHandle(String handle) async {
    final username = _validatedUsername(handle);
    final userId = _firebaseAuth.currentUser?.uid;
    if (userId == null) {
      throw StateError('Sign in before claiming a handle');
    }

    final profileDocument = _profileDocument(username);
    await _firestore.runTransaction((transaction) async {
      final profile = await transaction.get(profileDocument);
      final existingUserId = profile.data()?['userId'];
      if (profile.exists && existingUserId != userId) {
        throw HandleUnavailableException(username);
      }

      transaction.set(profileDocument, {
        'username': username,
        'userId': userId,
      });
    });
  }

  DocumentReference<Map<String, dynamic>> _profileDocument(String username) =>
      _firestore.collection(_profilesCollection).doc(username);

  static String _validatedUsername(String handle) {
    final username = _normalizeHandle(handle);
    if (!Validators.isValidUsername(username)) {
      throw FormatException(
        'Handle must be 3-20 lowercase letters, numbers, or underscores',
        handle,
      );
    }
    return username;
  }

  static String _normalizeHandle(String handle) {
    final trimmed = handle.trim();
    return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
  }
}

class HandleUnavailableException implements Exception {
  const HandleUnavailableException(this.username);

  final String username;

  @override
  String toString() => 'The handle @$username is already claimed';
}
