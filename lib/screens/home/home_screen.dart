import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart' as my_auth;
import '../profile/profile_screen.dart';
import 'donor/donor_home.dart';
import 'doctor/doctor_home.dart';
import 'main_screen.dart';
import 'donor/donate_blood.dart';
import 'doctor/update_inventory.dart';
import 'doctor/blood_inventory.dart';
import 'donor/nearby_centers.dart';
import 'doctor/notifications_screen.dart';
import 'package:badges/badges.dart' as badges;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show User, FirebaseAuth;
import 'donor/donation_history.dart';
import 'recipient/request_blood.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userType = Provider.of<my_auth.AuthProvider>(context).userType;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            floating: false,
            pinned: true,
            backgroundColor: Colors.red[900],
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              title: const Text('Welcome!'),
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
                    Icons.bloodtype,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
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
                      if (userType == 'donor') ...[
                        _buildActionCard(
                          context,
                          'Donate Blood',
                          Icons.bloodtype,
                          Colors.red,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DonateBlood(),
                              ),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          'View History',
                          Icons.history,
                          Colors.green,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DonationHistory(),
                              ),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          'Nearby Centers',
                          Icons.location_on,
                          Colors.purple,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NearbyCenters(),
                              ),
                            );
                          },
                        ),
                      ] else if (userType == 'recipient') ...[
                        _buildActionCard(
                          context,
                          'Request Blood',
                          Icons.medical_services,
                          Colors.blue,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RequestBlood(),
                              ),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          'View History',
                          Icons.history,
                          Colors.green,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DonationHistory(),
                              ),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          'Nearby Centers',
                          Icons.location_on,
                          Colors.purple,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NearbyCenters(),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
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
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 40,
                color: color,
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationBellWithBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Icon(Icons.notifications);
    }
    final userType = Provider.of<my_auth.AuthProvider>(context).userType;
    Stream<QuerySnapshot> notificationStream;
    if (userType == 'doctor') {
      notificationStream = FirebaseFirestore.instance
          .collection('notifications')
          .where('toUserId', isEqualTo: currentUser.uid)
          .where('read', isEqualTo: false)
          .snapshots();
    } else {
      notificationStream = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('notifications')
          .where('read', isEqualTo: false)
          .snapshots();
    }
    return StreamBuilder<QuerySnapshot>(
      stream: notificationStream,
      builder: (context, snapshot) {
        int unreadCount = snapshot.data?.docs.length ?? 0;
        return badges.Badge(
          showBadge: unreadCount > 0,
          badgeContent: Text(
            unreadCount.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          child: const Icon(Icons.notifications),
        );
      },
    );
  }
} 