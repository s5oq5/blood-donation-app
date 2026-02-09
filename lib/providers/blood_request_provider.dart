import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:rxdart/rxdart.dart';

class BloodRequestProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  Future<void> createBloodRequest({
    required String userId,
    required String bloodType,
    required int units,
    required String hospitalId,
    required String reason,
    File? doctorReport,
    required DateTime time,
    required String hospitalLocation,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      String? reportUrl;
      if (doctorReport != null) {
        final ref = _storage.ref().child('doctor_reports/${DateTime.now().millisecondsSinceEpoch}');
        await ref.putFile(doctorReport);
        reportUrl = await ref.getDownloadURL();
      }

      // Get the current user's ID
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final docRef = await _firestore.collection('blood_requests').add({
        'userId': userId,
        'bloodType': bloodType,
        'units': units,
        'hospitalId': hospitalId,
        'reason': reason,
        'doctorReport': reportUrl,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'time': time,
        'hospitalLocation': hospitalLocation,
        'doctorId': currentUser.uid, // Add the doctor's ID
      });

      // Notify all doctors
      final doctors = await _firestore.collection('users').where('userType', isEqualTo: 'doctor').get();
      for (var doc in doctors.docs) {
        print('Sending notification to doctor: ${doc.id} for request ${docRef.id}');
        await sendNotificationToDoctor(
          doctorId: doc.id,
          requestId: docRef.id,
          message: 'New blood request submitted.',
        );
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateBloodRequestStatus({
    required String requestId,
    required String status,
    String? doctorId,
    String? doctorName,
    String? rejectionReason,
  }) async {
    try {
      print('Starting updateBloodRequestStatus for request: $requestId');
      
      // Get the request document
      final requestDoc = await _firestore.collection('blood_requests').doc(requestId).get();
      if (!requestDoc.exists) {
        throw Exception('Blood request not found');
      }

      final requestData = requestDoc.data() as Map<String, dynamic>;
      final userId = requestData['userId'] as String;
      print('Found user ID: $userId');

      // First, ensure the user document exists
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        print('User document does not exist, creating it...');
        await _firestore.collection('users').doc(userId).set({
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Update the request status
      print('Updating request status to: $status');
      await _firestore.collection('blood_requests').doc(requestId).update({
        'status': status,
        'approvedBy': doctorId,
        'approvedByName': doctorName,
        'approvedAt': FieldValue.serverTimestamp(),
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      });

      // Prepare notification message
      String message;
      if (status == 'approved') {
        message = 'Your blood request has been approved by Dr. $doctorName';
      } else if (status == 'rejected') {
        message = 'Your blood request has been rejected. Reason: $rejectionReason';
      } else {
        message = 'Your blood request status has been updated to $status';
      }

      // Create the notification in the user's subcollection
      print('Creating notification for user $userId');
      final notificationRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(); // Create a new document reference

      await notificationRef.set({
        'type': 'request_$status',
        'requestId': requestId,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });

      print('Notification created successfully with ID: ${notificationRef.id}');

    } catch (e, stack) {
      print('Error in updateBloodRequestStatus: $e');
      print('Stack trace: $stack');
      rethrow;
    }
  }

  Stream<QuerySnapshot> getBloodRequests() {
    return _firestore
        .collection('blood_requests')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getUserBloodRequests(String userId) {
    return _firestore
        .collection('blood_requests')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> updateBloodAvailability({
    required String hospitalId,
    required String bloodType,
    required int units,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _firestore.collection('blood_inventory').doc('${hospitalId}_$bloodType').set({
        'hospitalId': hospitalId,
        'bloodType': bloodType,
        'units': units,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Stream<QuerySnapshot> getBloodAvailability(String hospitalId) {
    return _firestore
        .collection('blood_inventory')
        .where('hospitalId', isEqualTo: hospitalId)
        .snapshots();
  }

  // Get current blood availability
  Stream<Map<String, int>> getCurrentBloodAvailability() {
    return _firestore
        .collection('blood_inventory')
        .doc('current')
        .snapshots()
        .map((doc) async {
      if (!doc.exists) {
        // Initialize with zero values if document doesn't exist
        final initialData = {
          'A+': 0,
          'A-': 0,
          'B+': 0,
          'B-': 0,
          'AB+': 0,
          'AB-': 0,
          'O+': 0,
          'O-': 0,
        };
        await _firestore.collection('blood_inventory').doc('current').set(initialData);
        return initialData;
      }
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final bloodTypes = [
        'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
      ];
      return {
        for (var type in bloodTypes) type: (data[type] as int?) ?? 0
      };
    }).asyncMap((future) => future);
  }

  // Update blood inventory
  Future<void> updateBloodInventory(Map<String, int> updates) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final batch = _firestore.batch();
    final currentRef = _firestore.collection('blood_inventory').doc('current');
    final historyRef = _firestore.collection('inventory_history').doc();

    // Get current inventory
    final currentDoc = await currentRef.get();
    final currentData = currentDoc.data() as Map<String, dynamic>? ?? {};

    // Update current inventory
    final newData = Map<String, dynamic>.from(currentData);
    updates.forEach((type, value) {
      newData[type] = (newData[type] as int? ?? 0) + value;
    });
    batch.set(currentRef, newData);

    // Add to history
    batch.set(historyRef, {
      'updatedBy': user.displayName ?? user.email,
      'updatedAt': FieldValue.serverTimestamp(),
      'changes': updates,
    });

    await batch.commit();
  }

  // Get inventory history
  Stream<List<InventoryUpdate>> getInventoryHistory() {
    return _firestore
        .collection('inventory_history')
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return InventoryUpdate(
          updatedBy: data['updatedBy'] as String,
          updatedAt: data['updatedAt'] as Timestamp,
          changes: Map<String, int>.from(data['changes'] as Map),
        );
      }).toList();
    });
  }

  Stream<QuerySnapshot> getHospitals() {
    return _firestore
        .collection('hospitals')
        .orderBy('name')
        .snapshots();
  }

  Future<void> submitBloodDonation({
    required String userId,
    required String bloodType,
    required int units,
    required String reason,
    required DateTime time,
    required String hospitalLocation,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final donationDocRef = await _firestore.collection('blood_donations').add({
        'userId': userId,
        'bloodType': bloodType,
        'units': units,
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'time': time,
        'hospitalLocation': hospitalLocation,
        'doctorId': _auth.currentUser?.uid,
      });

      // Notify all doctors
      final doctors = await _firestore.collection('users').where('userType', isEqualTo: 'doctor').get();
      for (var doc in doctors.docs) {
        print('Sending notification to doctor: ${doc.id} for donation ${donationDocRef.id}');
        await sendNotificationToDoctor(
          doctorId: doc.id,
          requestId: donationDocRef.id,
          message: 'New blood donation submitted.',
          type: 'new_donation',
        );
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Stream<QuerySnapshot> getBloodDonations() {
    return _firestore
        .collection('blood_donations')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Stream to get blood donations for a specific user
  Stream<QuerySnapshot> getUserBloodDonations(String userId) {
    return _firestore
        .collection('blood_donations')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Add method to update blood donation status
  Future<void> updateBloodDonationStatus({
    required String donationId,
    required String status,
    String? rejectionReason,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Get current user (doctor) information
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final donationRef = _firestore.collection('blood_donations').doc(donationId);
      final donationDoc = await donationRef.get();
      
      if (!donationDoc.exists) {
        throw Exception('Donation not found');
      }

      final donationData = donationDoc.data() as Map<String, dynamic>;

      // If the donation is being approved, also save to approved_items collection
      if (status == 'approved') {
        // Add approval info to the donation data
        final approvedData = {
          ...donationData,
          'type': 'donation', // Add type to distinguish between requests and donations
          'status': status,
          'approvedAt': FieldValue.serverTimestamp(),
          'approvedBy': {
            'doctorId': currentUser.uid,
            'doctorName': currentUser.displayName ?? 'Unknown Doctor',
            'doctorEmail': currentUser.email,
          },
        };

        // Create approved_items collection and add document
        await _firestore.collection('approved_items').doc(donationId).set(approvedData);

        // Update the original donation
        await donationRef.update({
          'status': status,
          'approvedAt': FieldValue.serverTimestamp(),
          'approvedBy': {
            'doctorId': currentUser.uid,
            'doctorName': currentUser.displayName ?? 'Unknown Doctor',
            'doctorEmail': currentUser.email,
          },
        });

        // Update doctor's statistics
        final doctorStatsRef = _firestore.collection('doctor_statistics').doc(currentUser.uid);
        await doctorStatsRef.set({
          'totalApprovedDonations': FieldValue.increment(1),
          'lastApprovedDonationAt': FieldValue.serverTimestamp(),
          'bloodTypesDonated': {
            donationData['bloodType']: FieldValue.increment(1),
          },
        }, SetOptions(merge: true));

        print('Sending notification to user: ${donationData['userId']} for donation $donationId');
        await sendNotificationToUser(
          userId: donationData['userId'],
          requestId: donationId,
          message: 'Your blood donation was approved!',
          type: 'donation_approved',
        );
      } else if (status == 'rejected') {
        // Add rejection info to the donation data
        final rejectedData = {
          ...donationData,
          'type': 'donation', // Add type to distinguish between requests and donations
          'status': status,
          'rejectedAt': FieldValue.serverTimestamp(),
          'rejectedBy': {
            'doctorId': currentUser.uid,
            'doctorName': currentUser.displayName ?? 'Unknown Doctor',
            'doctorEmail': currentUser.email,
          },
          if (rejectionReason != null) 'rejectionReason': rejectionReason,
        };

        // Create rejected_items collection and add document
        await _firestore.collection('rejected_items').doc(donationId).set(rejectedData);

        // Update the original donation
        await donationRef.update({
          'status': status,
          if (rejectionReason != null) 'rejectionReason': rejectionReason,
          'rejectedAt': FieldValue.serverTimestamp(),
          'rejectedBy': {
            'doctorId': currentUser.uid,
            'doctorName': currentUser.displayName ?? 'Unknown Doctor',
            'doctorEmail': currentUser.email,
          },
        });
      } else {
        // For other status updates, just update the original donation
        await donationRef.update({
          'status': status,
          if (rejectionReason != null) 'rejectionReason': rejectionReason,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Update method to get approved items (both requests and donations)
  Stream<List<Map<String, dynamic>>> getApprovedItems() {
    return _firestore
        .collection('approved_items')
        .orderBy('approvedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final items = await Future.wait(
            snapshot.docs.map((doc) async {
              final data = doc.data();
              final userId = data['userId'] as String?;

              // Fetch user data if userId exists
              Map<String, dynamic> userData = {};
              if (userId != null) {
                try {
                   final userDoc = await _firestore.collection('users').doc(userId).get();
                   userData = userDoc.data() as Map<String, dynamic>? ?? {};
                } catch (e) {
                   print('Error fetching user data for ID $userId: $e');
                   // Provide default or partial user data if fetch fails
                   userData = {'name': 'User Not Found', 'email': 'N/A', 'phone': 'N/A', 'dateOfBirth': null};
                }
              }

              return {
                ...data,
                'id': doc.id,
                'type': data['type'] ?? 'request',
                'userData': userData, // Include user data
              };
            }),
          );
          return items;
        });
  }

  // Update method to get rejected items (both requests and donations)
  Stream<QuerySnapshot> getRejectedItems() {
    return _firestore
        .collection('rejected_items')
        .orderBy('rejectedAt', descending: true)
        .snapshots();
  }

  // Add method to update reservation outcome and notes
  Future<void> updateReservationOutcome({
    required String itemId,
    required String itemType,
    required String outcome,
    String? notes,
    String? reason,
  }) async {
    String collectionPath = '';
    if (itemType == 'request') {
      collectionPath = 'blood_requests';
    } else if (itemType == 'donation') {
      collectionPath = 'blood_donations';
    } else {
      throw Exception('Unknown item type');
    }

    // Get current user (doctor) information
    final currentUser = _auth.currentUser;
    final doctorName = currentUser?.displayName ?? 'Unknown Doctor';
    final doctorEmail = currentUser?.email ?? 'N/A';

    // Update the original request/donation document
    await _firestore.collection(collectionPath).doc(itemId).update({
      'outcome': outcome,
      'notes': notes,
      'reason': reason,
      'outcomeDoctorName': doctorName,
      'outcomeDoctorEmail': doctorEmail,
    });

    // Also update the approved_items document
    await _firestore.collection('approved_items').doc(itemId).update({
      'outcome': outcome,
      'notes': notes,
      'reason': reason,
      'outcomeDoctorName': doctorName,
      'outcomeDoctorEmail': doctorEmail,
    });

    // Inventory logic: only if outcome is 'completed'
    if (outcome.toLowerCase() == 'completed') {
      final docSnap = await _firestore.collection(collectionPath).doc(itemId).get();
      final data = docSnap.data() as Map<String, dynamic>?;
      if (data != null) {
        final String bloodType = data['bloodType'];
        final int units = data['units'] is int ? data['units'] : int.tryParse(data['units'].toString()) ?? 0;
        final inventoryRef = _firestore.collection('blood_inventory').doc('current');
        await _firestore.runTransaction((transaction) async {
          final inventorySnap = await transaction.get(inventoryRef);
          final inventoryData = inventorySnap.data() as Map<String, dynamic>? ?? {};
          final currentUnits = inventoryData[bloodType] is int ? inventoryData[bloodType] : int.tryParse(inventoryData[bloodType]?.toString() ?? '0') ?? 0;
          int newUnits = currentUnits;
          if (itemType == 'request') {
            newUnits = (currentUnits - units).clamp(0, 9999);
          } else if (itemType == 'donation') {
            newUnits = (currentUnits + units).clamp(0, 9999);
          }
          transaction.update(inventoryRef, {bloodType: newUnits});
        });
      }
    }

    notifyListeners();
  }

  // Combine blood requests and donations streams
  Stream<List<Map<String, dynamic>>> getAllRequestsAndDonations() {
    final requestsStream = getBloodRequests().map((snapshot) =>
        snapshot.docs.map((doc) => {
          ...doc.data() as Map<String, dynamic>,
          'id': doc.id,
          'type': 'request',
        }).toList());

    final donationsStream = getBloodDonations().map((snapshot) =>
        snapshot.docs.map((doc) => {
          ...doc.data() as Map<String, dynamic>,
          'id': doc.id,
          'type': 'donation',
        }).toList());

    // Combine the streams and sort by timestamp
    return CombineLatestStream.combine2(
      requestsStream,
      donationsStream,
      (requests, donations) {
        final combinedList = [...requests, ...donations];
        // Sort the combined list by creation date (newest first)
        combinedList.sort((a, b) {
          final DateTime dateA = (a['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 1000)); // Put null dates at the end
          final DateTime dateB = (b['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 1000));
          return dateB.compareTo(dateA); // Descending order
        });

        return Future.wait(combinedList.map((item) async {
          final userId = item['userId'] as String;
          final userDoc = await _firestore.collection('users').doc(userId).get();
          final userData = userDoc.data() as Map<String, dynamic>? ?? {};
          return {...item, 'userData': userData}; // Add user data to the item map
        })).asStream(); // Convert the Future<List<Map>> back to a Stream<List<Map>>
      },
    ).switchMap((list) => list); // Flatten the stream of lists
  }

  // New method to get only reservations
  Stream<List<Map<String, dynamic>>> getReservations() {
    return _firestore
        .collection('blood_requests')
        .where('status', isEqualTo: 'approved')
        .orderBy('approvedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    });
  }

  // Add new method to get approved requests
  Stream<QuerySnapshot> getApprovedRequests() {
    return _firestore
        .collection('approved_requests')
        .orderBy('approvedAt', descending: true)
        .snapshots();
  }

  // Add new method to get rejected requests
  Stream<QuerySnapshot> getRejectedRequests() {
    return _firestore
        .collection('rejected_requests')
        .orderBy('rejectedAt', descending: true)
        .snapshots();
  }

  // Get all pending items (both requests and donations)
  Stream<List<Map<String, dynamic>>> getAllPendingItems() {
    final requestsStream = _firestore
        .collection('blood_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              data['type'] = 'request';
              return data;
            }).toList());

    final donationsStream = _firestore
        .collection('blood_donations')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              data['type'] = 'donation';
              return data;
            }).toList());

    return Rx.combineLatest2(
      requestsStream,
      donationsStream,
      (List<Map<String, dynamic>> requests, List<Map<String, dynamic>> donations) {
        return [...requests, ...donations];
      },
    );
  }

  Future<void> sendNotificationToDoctor({
    required String doctorId,
    required String requestId,
    required String message,
    String type = 'new_request',
  }) async {
    await _firestore.collection('notifications').add({
      'toUserId': doctorId,
      'type': type,
      'requestId': requestId,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });
  }

  Future<void> sendNotificationToUser({
    required String userId,
    required String requestId,
    required String message,
    String type = 'request_approved',
  }) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .add({
      'type': type,
      'requestId': requestId,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });
  }

  Stream<QuerySnapshot> getDonationHistory() {
    return _firestore
        .collection('donations')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> createDonation({
    required String bloodType,
    required int units,
    required String reason,
    required String hospitalLocation,
    required Timestamp time,
    required String userId,
    required String userName,
    required int userAge,
  }) async {
    await _firestore.collection('donations').add({
      'bloodType': bloodType,
      'units': units,
      'reason': reason,
      'hospitalLocation': hospitalLocation,
      'time': time,
      'userId': userId,
      'userName': userName,
      'userAge': userAge,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateDonationStatus(String donationId, String status, {String? rejectionReason}) async {
    final update = {
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (rejectionReason != null) {
      update['rejectionReason'] = rejectionReason;
    }

    await _firestore.collection('donations').doc(donationId).update(update);
  }
}

class InventoryUpdate {
  final String updatedBy;
  final Timestamp updatedAt;
  final Map<String, int> changes;

  InventoryUpdate({
    required this.updatedBy,
    required this.updatedAt,
    required this.changes,
  });
} 