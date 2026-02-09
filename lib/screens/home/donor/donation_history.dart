import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../providers/blood_request_provider.dart';
import 'package:intl/intl.dart';

class DonationHistory extends StatelessWidget {
  const DonationHistory({super.key});

  @override
  Widget build(BuildContext context) {
    final bloodRequestProvider = Provider.of<BloodRequestProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation History'),
        backgroundColor: Colors.red[900],
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: bloodRequestProvider.getDonationHistory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final donations = snapshot.data?.docs ?? [];

          if (donations.isEmpty) {
            return const Center(
              child: Text('No donation history available'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: donations.length,
            itemBuilder: (context, index) {
              final donation = donations[index].data() as Map<String, dynamic>;
              final donationId = donations[index].id;
              final bloodType = donation['bloodType'] as String;
              final units = donation['units'] as int;
              final reason = donation['reason'] as String?;
              final createdAt = donation['createdAt'] as Timestamp?;
              final status = donation['status'] as String;
              final hospitalLocation = donation['hospitalLocation'] as String?;
              final time = donation['time'] as Timestamp?;
              final approvedBy = donation['approvedBy'] as Map<String, dynamic>?;
              final approvedAt = donation['approvedAt'] as Timestamp?;
              final rejectionReason = donation['rejectionReason'] as String?;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Blood Donation - $bloodType',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildStatusChip(status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatRelativeTime(createdAt?.toDate()),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const Divider(height: 20, thickness: 1),
                      _buildInfoRow(context, 'Units', '$units', Icons.format_list_numbered_outlined),
                      const SizedBox(height: 8),
                      _buildInfoRow(context, 'Reason', reason ?? 'N/A', Icons.info_outline),
                      if (hospitalLocation != null) ...[
                        const SizedBox(height: 8),
                        _buildInfoRow(context, 'Location', hospitalLocation, Icons.location_on_outlined),
                      ],
                      if (time != null) ...[
                        const SizedBox(height: 8),
                        _buildInfoRow(context, 'Scheduled Time', _formatDateTime(time.toDate()), Icons.access_time),
                      ],
                      if (status == 'approved') ...[
                        const Divider(height: 24, thickness: 1),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(
                              'Approved By:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(approvedBy?['doctorName'] as String? ?? 'Unknown Doctor'),
                            const SizedBox(height: 4),
                            Text(
                              'Approved At: ${_formatRelativeTime(approvedAt?.toDate())}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (status == 'rejected' && rejectionReason != null) ...[
                        const Divider(height: 24, thickness: 1),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(
                              'Rejection Reason:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red[700],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(rejectionReason),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    String chipText;

    switch (status) {
      case 'pending':
        chipColor = Colors.orange;
        chipText = 'Pending';
        break;
      case 'approved':
        chipColor = Colors.green;
        chipText = 'Approved';
        break;
      case 'rejected':
        chipColor = Colors.red;
        chipText = 'Rejected';
        break;
      case 'completed':
        chipColor = Colors.blue;
        chipText = 'Completed';
        break;
      case 'cancelled':
        chipColor = Colors.blueGrey;
        chipText = 'Cancelled';
        break;
      default:
        chipColor = Colors.grey;
        chipText = status;
    }

    return Chip(
      label: Text(
        chipText,
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: chipColor,
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey[600],
            fontWeight: FontWeight.bold,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatRelativeTime(DateTime? dateTime) {
    if (dateTime == null) {
      return 'N/A';
    }

    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} years ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else if (difference.inDays > 7) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, h:mm a').format(dateTime);
  }
} 