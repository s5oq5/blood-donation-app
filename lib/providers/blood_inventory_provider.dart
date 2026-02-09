import 'package:cloud_firestore/cloud_firestore.dart';

class BloodInventoryProvider {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<Map<String, int>> getInventory() {
    return _firestore.collection('blood_inventory').doc('current').snapshots().map((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      return Map<String, int>.from(data);
    });
  }

  Future<void> updateInventory(Map<String, int> inventory) async {
    await _firestore.collection('blood_inventory').doc('current').set(inventory);
  }
} 