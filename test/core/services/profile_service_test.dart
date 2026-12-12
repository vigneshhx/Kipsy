import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/services/profile_service.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late ProfileService service;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'user-1'));
    service = ProfileService(firestore: firestore, firebaseAuth: auth);
  });

  test('validates lowercase handles with an optional @ prefix', () {
    expect(ProfileService.isValidHandle('abc'), isTrue);
    expect(ProfileService.isValidHandle('@user_123'), isTrue);
    expect(ProfileService.isValidHandle('Abc'), isFalse);
    expect(ProfileService.isValidHandle('ab'), isFalse);
    expect(ProfileService.isValidHandle('a' * 21), isFalse);
  });

  test('atomically claims a handle for the signed-in user', () async {
    await service.claimHandle('@user_123');

    final profile = await firestore
        .collection('profiles')
        .doc('user_123')
        .get();
    expect(profile.data(), {'username': 'user_123', 'userId': 'user-1'});
    expect(await service.isHandleAvailable('user_123'), isTrue);
  });

  test('rejects another user claiming an existing handle', () async {
    await service.claimHandle('taken');

    final anotherUser = ProfileService(
      firestore: firestore,
      firebaseAuth: MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'user-2'),
      ),
    );

    expect(await anotherUser.isHandleAvailable('@taken'), isFalse);
    await expectLater(
      anotherUser.claimHandle('@taken'),
      throwsA(isA<HandleUnavailableException>()),
    );
  });

  test('requires authentication to claim a handle', () async {
    final signedOutService = ProfileService(
      firestore: firestore,
      firebaseAuth: MockFirebaseAuth(),
    );

    await expectLater(
      signedOutService.claimHandle('available'),
      throwsA(isA<StateError>()),
    );
  });
}
