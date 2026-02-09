import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:blood_donation_app/providers/blood_request_provider.dart';

@GenerateMocks([FirebaseFirestore, FirebaseAuth, FirebaseStorage])
void main() {
  late BloodRequestProvider provider;
  late MockFirebaseFirestore mockFirestore;
  late MockFirebaseAuth mockAuth;
  late MockFirebaseStorage mockStorage;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockAuth = MockFirebaseAuth();
    mockStorage = MockFirebaseStorage();
    provider = BloodRequestProvider();
  });

  group('BloodRequestProvider Tests', () {
    test('should create blood request successfully', () async {
      // Arrange
      final mockUser = MockUser();
      when(mockAuth.currentUser).thenReturn(mockUser);
      when(mockUser.uid).thenReturn('test_user_id');

      // Act
      await provider.createBloodRequest(
        userId: 'test_user_id',
        bloodType: 'A+',
        units: 2,
        hospitalId: 'test_hospital',
        reason: 'Test reason',
      );

      // Assert
      verify(mockFirestore.collection('blood_requests').add(any)).called(1);
    });

    test('should update blood request status successfully', () async {
      // Arrange
      const requestId = 'test_request_id';
      const status = 'approved';

      // Act
      await provider.updateBloodRequestStatus(
        requestId: requestId,
        status: status,
      );

      // Assert
      verify(mockFirestore.collection('blood_requests').doc(requestId).update(any)).called(1);
    });

    test('should update blood inventory successfully', () async {
      // Arrange
      final mockUser = MockUser();
      when(mockAuth.currentUser).thenReturn(mockUser);
      when(mockUser.displayName).thenReturn('Test Doctor');

      // Act
      await provider.updateBloodInventory({
        'A+': 5,
        'B+': 3,
      });

      // Assert
      verify(mockFirestore.collection('blood_inventory').doc('current').get()).called(1);
      verify(mockFirestore.batch().commit()).called(1);
    });

    test('should get blood availability stream', () {
      // Act
      final stream = provider.getBloodAvailability();

      // Assert
      expect(stream, isA<Stream<Map<String, int>>>());
    });

    test('should get inventory history stream', () {
      // Act
      final stream = provider.getInventoryHistory();

      // Assert
      expect(stream, isA<Stream<List<InventoryUpdate>>>());
    });
  });
}

class MockUser extends Mock implements User {} 