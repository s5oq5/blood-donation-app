import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../providers/blood_request_provider.dart';
import '../../../widgets/screen_header.dart';
import '../../../screens/home/doctor/reservation_detail_screen.dart';
import 'package:intl/intl.dart';

class Reservations extends StatefulWidget {
  const Reservations({super.key});

  @override
  _ReservationsState createState() => _ReservationsState();
}

class _ReservationsState extends State<Reservations> {
  // Add filtering state variables back
  String _selectedFilter = 'all';
  String _selectedBloodType = 'all';
  DateTime? _startDate;
  DateTime? _endDate;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<void> _launchURL(String url) async {
    if (!await launchUrl(Uri.parse(url))) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  void dispose() {
    _searchController.dispose(); // Dispose search controller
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

  bool _matchesFilters(Map<String, dynamic> item) {
    // Status filter (by outcome)
    final outcome = (item['outcome'] as String?)?.toLowerCase() ?? '';
    if (_selectedFilter != 'all') {
      if (_selectedFilter == 'pending') {
        if (outcome.isNotEmpty) return false;
      } else {
        if (outcome != _selectedFilter) return false;
      }
    }

    // Blood type filter
    if (_selectedBloodType != 'all' && item['bloodType'] != _selectedBloodType) {
      return false;
    }

    // Date range filter (using approvedAt timestamp)
    if (_startDate != null && _endDate != null) {
      final approvedAt = (item['approvedAt'] as Timestamp?)?.toDate();
      // Filter based on approvedAt timestamp
      if (approvedAt == null || approvedAt.isBefore(_startDate!) || approvedAt.isAfter(_endDate!)) {
        return false;
      }
    }

    // Search query filter (on user name or userId)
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservations'),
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
              title: 'Reservations',
              subtitle: 'Manage blood donation and request appointments',
              icon: Icons.calendar_today,
            ),
            _buildFilterBar(),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: Provider.of<BloodRequestProvider>(context, listen: false)
                    .getApprovedItems(), // Removed .map() to process user data
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final items = snapshot.data ?? [];
                  // Log the fetched items before filtering
                  print('Fetched approved items from approved_items collection: ${items.length}');
                  if (items.isNotEmpty) {
                     print('First approved item example: ${items.first}');
                  }

                  // Apply local filters
                  final filteredItems = items.where(_matchesFilters).toList();

                  if (filteredItems.isEmpty) {
                    return const Center(child: Text('No approved items found matching filters'));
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
                      final approvedBy = item['approvedBy'] as Map<String, dynamic>?;
                      final approvedAt = item['approvedAt'] as Timestamp?;
                      final hospitalLocation = item['hospitalLocation'] as String?;
                      final time = item['time'] as Timestamp?;

                      return Card(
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

  Widget _buildInfoRow(BuildContext context, String label, String value, IconData icon, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: Theme.of(context).iconTheme.color),
            const SizedBox(width: 8),
            Text(
              '$label: ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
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
        color = Colors.green;
        break;
      case 'cancelled':
        color = Colors.blueGrey;
        break;
      case 'problem':
        color = Colors.orange;
        break;
      case 'no show':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<String?> _showRejectionReasonDialog(BuildContext context) async {
    String? rejectionReason;
    return showDialog<String>(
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
                Navigator.of(context).pop(rejectionReason);
              },
            ),
          ],
        );
      },
    );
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
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'completed', child: Text('Completed')),
                    DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                    DropdownMenuItem(value: 'problem', child: Text('Problem')),
                    DropdownMenuItem(value: 'no show', child: Text('No Show')),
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
                     suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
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
                       _endDate = dateRange.end.add(const Duration(days: 1)).subtract(const Duration(microseconds: 1)); // Adjust end date
                    });
                  }
                },
                icon: const Icon(Icons.date_range),
                tooltip: 'Select Date Range',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200], // Use a subtle background color
                  padding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh),
                tooltip: 'Reset Filters',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200], // Use a subtle background color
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
                    '${DateFormat('MMM d, yyyy').format(_startDate!)} - ${DateFormat('MMM d, yyyy').format(_endDate!)}',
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

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, h:mm a').format(dateTime);
  }
} 