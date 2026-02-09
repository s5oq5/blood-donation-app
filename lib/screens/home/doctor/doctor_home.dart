import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart' as AppAuthProvider;
import '../../../providers/blood_request_provider.dart';
import 'manage_requests.dart';
import 'update_inventory.dart';
import 'reservations.dart';
import 'doctor_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'blood_inventory.dart';
import 'add_user_screen.dart';
import '../donor/nearby_centers.dart';
import '../home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DoctorHome extends StatelessWidget {
  const DoctorHome({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AppAuthProvider.AuthProvider>(context).user;
    final bloodRequestProvider = Provider.of<BloodRequestProvider>(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text('Hospital Dashboard'),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.red[900]!,
                      Colors.red[700]!,
                    ],
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.local_hospital,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hospital Info Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.red[100],
                                child: Icon(
                                  Icons.local_hospital,
                                  color: Colors.red[900],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Blood Bank Center',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red[900],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Bartın, Merkez',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Quick Stats
                  const Text(
                    'Quick Stats',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: StreamBuilder<Map<String, int>>(
                          stream: bloodRequestProvider.getCurrentBloodAvailability(),
                          builder: (context, snapshot) {
                            final currentUser = FirebaseAuth.instance.currentUser;
                            print('DoctorHome Inventory Read - Current User UID: ${currentUser?.uid}');
                            if (currentUser != null) {
                               FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get().then((userDoc) {
                                  print('DoctorHome Inventory Read - User document exists: ${userDoc.exists}');
                                  if (userDoc.exists) {
                                    print('DoctorHome Inventory Read - User type from doc: ${userDoc.data()?['userType']}');
                                  }
                               });
                            }

                            if (snapshot.hasError) {
                              return _buildStatCard(
                                'Total Blood Units',
                                'Error',
                                Icons.bloodtype,
                                Colors.red[900]!,
                              );
                            }

                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return _buildStatCard(
                                'Total Blood Units',
                                '...',
                                Icons.bloodtype,
                                Colors.red[900]!,
                              );
                            }

                            final totalUnits = snapshot.data?.values.fold<int>(
                                  0,
                                  (sum, units) => sum + units,
                                ) ??
                                0;

                            return _buildStatCard(
                              'Total Blood Units',
                              '$totalUnits',
                              Icons.bloodtype,
                              Colors.red[900]!,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: bloodRequestProvider.getAllPendingItems(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return _buildStatCard(
                                'Pending Requests',
                                'Error',
                                Icons.pending_actions,
                                Colors.orange[700]!,
                              );
                            }

                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return _buildStatCard(
                                'Pending Requests',
                                '...',
                                Icons.pending_actions,
                                Colors.orange[700]!,
                              );
                            }

                            final pendingCount = snapshot.data?.length ?? 0;

                            return _buildStatCard(
                              'Pending Items',
                              '$pendingCount',
                              Icons.pending_actions,
                              Colors.orange[700]!,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: bloodRequestProvider.getAllRequestsAndDonations(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return _buildStatCard(
                                "Today's Appointment",
                                'Error',
                                Icons.calendar_today,
                                Colors.blue[700]!,
                              );
                            }

                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return _buildStatCard(
                                "Today's Appointment",
                                '...',
                                Icons.calendar_today,
                                Colors.blue[700]!,
                              );
                            }

                            final today = DateTime.now();
                            final todayStart = DateTime(today.year, today.month, today.day);
                            final todayEnd = todayStart.add(const Duration(days: 1));

                            final todayAppointments = snapshot.data?.where((item) {
                              final timeData = item['time'];
                              if (timeData == null) return false;
                              
                              DateTime itemTime;
                              if (timeData is Timestamp) {
                                itemTime = timeData.toDate();
                              } else if (timeData is DateTime) {
                                itemTime = timeData;
                              } else {
                                return false;
                              }

                              return itemTime.isAfter(todayStart) && itemTime.isBefore(todayEnd);
                            }).length ?? 0;

                            return _buildStatCard(
                              "Today's Appointment",
                              '$todayAppointments',
                              Icons.calendar_today,
                              Colors.blue[700]!,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Quick Actions
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    children: [
                      _buildActionCard(
                        context,
                        'Manage Requests',
                        Icons.medical_services,
                        Colors.red[900]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ManageRequests(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        'Blood Inventory',
                        Icons.bloodtype,
                        Colors.red[900]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BloodInventory(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        'Rejected Items',
                        Icons.cancel,
                        Colors.red[700]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ManageRequests(initialFilter: 'rejected'),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        'Reservations',
                        Icons.calendar_today,
                        Colors.orange[700]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const Reservations(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        'Profile',
                        Icons.person,
                        Colors.green[700]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DoctorProfile(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        'Add New User',
                        Icons.person_add,
                        Colors.purple[700]!,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddUserScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 32,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
} 