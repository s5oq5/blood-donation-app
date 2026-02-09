import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'reservation_detail_screen.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart' as my_auth;

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userType = Provider.of<my_auth.AuthProvider>(context).userType;
    final isDoctor = userType == 'doctor';
    if (currentUser == null) {
      return const Center(child: Text('Not logged in'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.red[900],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: isDoctor 
          ? FirebaseFirestore.instance
              .collection('notifications')
              .where('toUserId', isEqualTo: currentUser.uid)
              .orderBy('timestamp', descending: true)
              .snapshots()
          : FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .collection('notifications')
              .orderBy('timestamp', descending: true)
              .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            print('Error fetching notifications: ${snapshot.error}');
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final docs = snapshot.data?.docs ?? [];
          print('Number of notifications: ${docs.length}');
          if (docs.isNotEmpty) {
            print('First notification: ${docs.first.data()}');
          }
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text('No notifications', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final message = data['message'] ?? '';
              final type = data['type'] ?? '';
              final timestamp = data['timestamp'] as Timestamp?;
              final timeString = timestamp != null
                  ? DateFormat('MMM d, y h:mm a').format(timestamp.toDate())
                  : '';
              final relativeTime = timestamp != null
                  ? timeago.format(timestamp.toDate())
                  : '';
              final isRead = data['read'] == true;
              final requestId = data['requestId'];

              IconData icon;
              Color iconColor;
              switch (type) {
                case 'new_request':
                  icon = Icons.notifications_active;
                  iconColor = Colors.orange;
                  break;
                case 'request_approved':
                  icon = Icons.check_circle_outline;
                  iconColor = Colors.green;
                  break;
                case 'request_rejected':
                  icon = Icons.cancel_outlined;
                  iconColor = Colors.red;
                  break;
                case 'new_donation':
                  icon = Icons.favorite;
                  iconColor = Colors.red;
                  break;
                default:
                  icon = Icons.notifications;
                  iconColor = Colors.blueGrey;
              }

              return Card(
                elevation: isRead ? 1 : 4,
                color: isRead ? Colors.white : Colors.red[50],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    leading: Icon(icon, color: iconColor, size: 32),
                    title: Text(
                      message,
                      style: TextStyle(
                        fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              timeString,
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '($relativeTime)',
                              style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: !isRead
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                    onTap: () async {
                      try {
                        print('Tapped notification: type=$type, requestId=$requestId');
                        await doc.reference.update({'read': true});
                        if (isDoctor && requestId != null) {
                          String collection = (type == 'new_request' || type == 'request_approved' || type == 'request_rejected')
                              ? 'blood_requests'
                              : 'blood_donations';
                          print('Fetching from $collection, id: $requestId');
                          final detailDoc = await FirebaseFirestore.instance.collection(collection).doc(requestId).get();
                          print('Detail doc exists: ${detailDoc.exists}');
                          if (detailDoc.exists) {
                            final reservationData = detailDoc.data()!..['id'] = requestId;
                            reservationData['type'] = (collection == 'blood_requests') ? 'request' : 'donation';
                            print('Navigating to ReservationDetailScreen with type: ${reservationData['type']}');
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReservationDetailScreen(reservationData: reservationData),
                              ),
                            );
                          } else {
                            print('Details not found for this notification.');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Details not found for this notification.')),
                            );
                          }
                        }
                      } catch (e, stack) {
                        print('Error in notification tap: $e');
                        print(stack);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}   