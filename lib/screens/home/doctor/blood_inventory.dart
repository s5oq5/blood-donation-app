import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/blood_request_provider.dart';
import '../../../widgets/screen_header.dart';
import 'update_inventory.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BloodInventory extends StatelessWidget {
  const BloodInventory({super.key});

  @override
  Widget build(BuildContext context) {
    final bloodRequestProvider = Provider.of<BloodRequestProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood Inventory'),
        backgroundColor: Colors.red[900],
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.red[50]!,
              Colors.white,
            ],
          ),
        ),
        child: Column(
          children: [
            const ScreenHeader(
              title: 'Blood Inventory',
              subtitle: 'Current blood stock levels',
              icon: Icons.bloodtype,
            ),
            Expanded(
              child: StreamBuilder<Map<String, int>>(
                stream: bloodRequestProvider.getCurrentBloodAvailability(),
                builder: (context, snapshot) {
                  final currentUser = FirebaseAuth.instance.currentUser;
                  print('BloodInventory Read - Current User UID: ${currentUser?.uid}');
                  if (currentUser != null) {
                    FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get().then((userDoc) {
                       print('BloodInventory Read - User document exists: ${userDoc.exists}');
                       if (userDoc.exists) {
                         print('BloodInventory Read - User type from doc: ${userDoc.data()?['userType']}');
                       }
                    });
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Something went wrong'),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final bloodTypes = [
                    'A+',
                    'A-',
                    'B+',
                    'B-',
                    'AB+',
                    'AB-',
                    'O+',
                    'O-',
                  ];

                  final currentInventory = snapshot.data ?? {};

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.0,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: bloodTypes.length,
                    itemBuilder: (context, index) {
                      final bloodType = bloodTypes[index];
                      final availability = currentInventory[bloodType] ?? 0;

                      // Log the availability for this blood type
                      print('Blood Type: $bloodType, Availability: $availability');

                      return Card(
                        elevation: 2.0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          side: BorderSide(
                            color: availability > 10
                                ? Colors.green
                                : availability >= 5
                                    ? Colors.orange
                                    : Colors.red,
                            width: 2.0,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: availability > 10
                                      ? Colors.green.withOpacity(0.1)
                                      : availability >= 5
                                          ? Colors.orange.withOpacity(0.1)
                                          : Colors.red.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  bloodType,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: availability > 10
                                        ? Colors.green[700]
                                        : availability >= 5
                                            ? Colors.orange[700]
                                            : Colors.red[700],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '$availability',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: availability > 10
                                      ? Colors.green[700]
                                      : availability >= 5
                                          ? Colors.orange[700]
                                          : Colors.red[700],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'units available',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const UpdateInventory(),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red[900],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
          child: const Text('Update Inventory'),
        ),
      ),
    );
  }
} 