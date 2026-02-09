import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../providers/blood_request_provider.dart';
import '../../../widgets/screen_header.dart';
import '../../../screens/home/doctor/reservation_detail_screen.dart';
import 'package:intl/intl.dart';

class ManageRequests extends StatefulWidget {
  const ManageRequests({super.key, this.initialFilter = 'all'});

  final String initialFilter;

  @override
  _ManageRequestsState createState() => _ManageRequestsState();
}

class _ManageRequestsState extends State<ManageRequests> {
  String _selectedFilter = 'all';
  String _selectedBloodType = 'all';
  DateTime? _startDate;
  DateTime? _endDate;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _selectedFilter = 'all';
      _selectedBloodType = 'all';
      _startDate = null;
      _endDate = null;
      _searchController.clear();
      _searchQuery = '';
    });
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedFilter,
                  decoration: InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Status')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'approved', child: Text('Approved')),
                    DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedFilter = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedBloodType,
                  decoration: InputDecoration(
                    labelText: 'Blood Type',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('All Blood Types')),
                    ...['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'].map(
                      (type) => DropdownMenuItem(value: type, child: Text(type)),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedBloodType = value ?? 'all';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Search by name or ID',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () async {
                  final DateTimeRange? dateRange = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    initialDateRange: _startDate != null && _endDate != null
                        ? DateTimeRange(start: _startDate!, end: _endDate!)
                        : null,
                  );
                  if (dateRange != null) {
                    setState(() {
                      _startDate = dateRange.start;
                      _endDate = dateRange.end;
                    });
                  }
                },
                icon: const Icon(Icons.date_range),
                tooltip: 'Select Date Range',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  padding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh),
                tooltip: 'Reset Filters',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          if (_startDate != null && _endDate != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.date_range, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    '${DateFormat('MMM d, y').format(_startDate!)} - ${DateFormat('MMM d, y').format(_endDate!)}',
                    style: TextStyle(color: Colors.grey[800]),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () {
                      setState(() {
                        _startDate = null;
                        _endDate = null;
                      });
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _matchesFilters(Map<String, dynamic> item) {
    // Status filter
    if (_selectedFilter != 'all' && item['status'] != _selectedFilter) {
      return false;
    }

    // Blood type filter
    if (_selectedBloodType != 'all' && item['bloodType'] != _selectedBloodType) {
      return false;
    }

    // Date range filter
    if (_startDate != null && _endDate != null) {
      final createdAt = (item['createdAt'] as Timestamp?)?.toDate();
      if (createdAt == null ||
          createdAt.isBefore(_startDate!) ||
          createdAt.isAfter(_endDate!)) {
        return false;
      }
    }

    // Search query filter
    if (_searchQuery.isNotEmpty) {
      final userData = item['userData'] as Map<String, dynamic>? ?? {};
      final userName = userData['name']?.toString().toLowerCase() ?? '';
      final userId = item['userId']?.toString().toLowerCase() ?? '';
      final searchLower = _searchQuery.toLowerCase();
      
      if (!userName.contains(searchLower) && !userId.contains(searchLower)) {
        return false;
      }
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bloodRequestProvider = Provider.of<BloodRequestProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Requests'),
        backgroundColor: Colors.red[900],
        elevation: 0,
      ),
      body: Column(
        children: [
          const ScreenHeader(
            title: 'Manage Requests',
            subtitle: 'View and manage blood requests and donations',
            icon: Icons.medical_services,
          ),
          _buildFilterBar(),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: bloodRequestProvider.getAllRequestsAndDonations(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final items = snapshot.data ?? [];
                print('Fetched items: ${items.length}');
                if (items.isNotEmpty) {
                   print('First item example: ${items.first}');
                }

                final filteredItems = items.where(_matchesFilters).toList();

                if (filteredItems.isEmpty) {
                  return const Center(
                    child: Text('No requests found matching the filters'),
                  );
                }

                return ListView.builder(
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final itemId = item['id'] as String;
                    final itemType = item['type'] as String;
                    final userData = item['userData'] as Map<String, dynamic>?;
                    final userName = userData?['name'] as String? ?? 'N/A';
                    final userDateOfBirth = userData?['dateOfBirth'] as Timestamp?;
                    final userAge = userDateOfBirth != null
                        ? (DateTime.now().difference(userDateOfBirth.toDate()).inDays / 365).floor()
                        : 'N/A';
                    final status = item['status'] as String;
                    final bloodType = item['bloodType'] as String;
                    final units = item['units'] as int;
                    final reason = item['reason'] as String?;
                    final createdAt = item['createdAt'] as Timestamp?;
                    final doctorReport = item['doctorReport'] as String?;
                    final rejectionReason = item['rejectionReason'] as String?;
                    final approvedBy = item['approvedBy'] as Map<String, dynamic>?;
                    final approvedAt = item['approvedAt'] as Timestamp?;

                    return InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReservationDetailScreen(reservationData: item),
                          ),
                        );
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                                      itemType == 'request'
                                          ? 'Blood Request - $bloodType'
                                          : 'Blood Donation - $bloodType',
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
                              _buildInfoRow(context, 'User Name', userName, Icons.person_outline),
                              const SizedBox(height: 8),
                              _buildInfoRow(context, 'Age', '$userAge', Icons.cake_outlined),
                              const SizedBox(height: 8),
                              _buildInfoRow(context, 'Type', itemType == 'request' ? 'Blood Request' : 'Blood Donation', itemType == 'request' ? Icons.bloodtype_outlined : Icons.favorite_border_outlined),
                              const SizedBox(height: 8),
                              _buildInfoRow(context, 'Units', '$units', Icons.format_list_numbered_outlined),
                              const SizedBox(height: 8),
                              _buildInfoRow(context, 'Reason', reason ?? 'N/A', Icons.info_outline),
                              if (doctorReport != null) ...[
                                const SizedBox(height: 8),
                                _buildInfoRow(context, 'Doctor Report', 'Available', Icons.medical_services_outlined),
                              ],
                              if (status == 'pending') ...[
                                const Divider(height: 24, thickness: 1),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () async {
                                        final rejectionReason = await _showRejectionReasonDialog(context);
                                        if (rejectionReason != null && rejectionReason.isNotEmpty) {
                                          final currentUser = FirebaseAuth.instance.currentUser;
                                          if (currentUser == null) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('User not authenticated')),
                                            );
                                            return;
                                          }
                                          await Provider.of<BloodRequestProvider>(context, listen: false)
                                              .updateBloodRequestStatus(
                                            requestId: itemId,
                                            status: 'rejected',
                                            doctorId: currentUser.uid,
                                            doctorName: currentUser.displayName ?? 'Unknown Doctor',
                                            rejectionReason: rejectionReason,
                                          );
                                        }
                                      },
                                      child: const Text('Reject'),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () async {
                                        final currentUser = FirebaseAuth.instance.currentUser;
                                        if (currentUser == null) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('User not authenticated')),
                                          );
                                          return;
                                        }
                                        await Provider.of<BloodRequestProvider>(context, listen: false)
                                            .updateBloodRequestStatus(
                                          requestId: itemId,
                                          status: 'approved',
                                          doctorId: currentUser.uid,
                                          doctorName: currentUser.displayName ?? 'Unknown Doctor',
                                        );
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Request approved successfully')),
                                          );
                                        }
                                      },
                                      child: const Text('Approve'),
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
                            ],
                          ),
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
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'pending':
        color = Colors.orange;
        break;
      case 'approved':
        color = Colors.green;
        break;
      case 'rejected':
        color = Colors.red;
        break;
      case 'completed':
        color = Colors.blue;
        break;
      case 'cancelled':
        color = Colors.blueGrey; // Using blue grey for cancelled status
        break;
      default:
        color = Colors.grey;
    }

    return Chip(
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
      backgroundColor: color,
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

  // Dialog to get rejection reason
  Future<String?> _showRejectionReasonDialog(BuildContext context) async {
    String? rejectionReason;
    return showDialog<String>( // Specify return type
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Enter Rejection Reason'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Reason'),
            onChanged: (value) {
              rejectionReason = value;
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Submit'),
              onPressed: () {
                Navigator.of(context).pop(rejectionReason); // Pass the reason back
              },
            ),
          ],
        );
      },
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
} 