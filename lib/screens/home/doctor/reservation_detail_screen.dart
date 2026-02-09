import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../providers/blood_request_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore for Timestamp
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class ReservationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> reservationData;

  const ReservationDetailScreen({
    Key? key,
    required this.reservationData,
  }) : super(key: key);

  @override
  State<ReservationDetailScreen> createState() => _ReservationDetailScreenState();
}

class _ReservationDetailScreenState extends State<ReservationDetailScreen> {
  late Map<String, dynamic> _reservationData;

  @override
  void initState() {
    super.initState();
    _reservationData = Map<String, dynamic>.from(widget.reservationData);
  }

  // Helper function to build info rows
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0), // Added vertical padding
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start, // Align items to the start
        children: [
          Icon(icon, size: 20, color: Colors.blueGrey[600]), // Changed icon color
          const SizedBox(width: 12), // Increased spacing
          Text(
            '$label:',
            style: TextStyle(
              color: Colors.blueGrey[800], // Changed label color
              fontWeight: FontWeight.bold,
              fontSize: 16, // Adjusted font size
            ),
          ),
          const SizedBox(width: 8), // Added spacing between label and value
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16), // Adjusted font size
              overflow: TextOverflow.ellipsis,
              maxLines: 2, // Allow value to span two lines before ellipsis
            ),
          ),
        ],
      ),
    );
  }

  // Helper function to build status chip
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

  // Dialog to get rejection reason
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

  // Dialog to get cancellation reason
  Future<String?> _showCancellationReasonDialog(BuildContext context) async {
    String? cancellationReason;
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Enter Cancellation Reason'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Please provide a reason for cancellation',
            ),
            maxLines: 3,
            onChanged: (value) {
              cancellationReason = value;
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
                Navigator.of(context).pop(cancellationReason);
              },
            ),
          ],
        );
      },
    );
  }

  // Handle Reject action
  Future<void> _handleReject(BuildContext context) async {
    final reason = await _showRejectionReasonDialog(context);
    if (reason != null && reason.isNotEmpty) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) {
          throw Exception('User not authenticated');
        }

        final bloodRequestProvider = Provider.of<BloodRequestProvider>(context, listen: false);
        if (_reservationData['type'] == 'request') {
          await bloodRequestProvider.updateBloodRequestStatus(
            requestId: _reservationData['id'],
            status: 'rejected',
            doctorId: currentUser.uid,
            doctorName: currentUser.displayName ?? 'Unknown Doctor',
            rejectionReason: reason,
          );
        } else if (_reservationData['type'] == 'donation') {
          await bloodRequestProvider.updateBloodDonationStatus(
            donationId: _reservationData['id'],
            status: 'rejected',
            rejectionReason: reason,
          );
        }

        // Update local state immediately
        setState(() {
          _reservationData['status'] = 'rejected';
          _reservationData['rejectionReason'] = reason;
        });
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Item rejected successfully')),
           );
         }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error rejecting item: ${e.toString()}')),
          );
        }
      }
    }
  }

  // Handle Approve action
  Future<void> _handleApprove(BuildContext context) async {
    try {
      print('Starting _handleApprove...');
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print('Error: User not authenticated');
        throw Exception('User not authenticated');
      }
      print('Current user: ${currentUser.uid}');

      final bloodRequestProvider = Provider.of<BloodRequestProvider>(context, listen: false);
      print('Reservation type: ${_reservationData['type']}');
      print('Reservation ID: ${_reservationData['id']}');

      if (_reservationData['type'] == 'request') {
        print('Approving blood request...');
        await bloodRequestProvider.updateBloodRequestStatus(
          requestId: _reservationData['id'],
          status: 'approved',
          doctorId: currentUser.uid,
          doctorName: currentUser.displayName ?? 'Unknown Doctor',
        );
        print('Blood request approved successfully');
      } else if (_reservationData['type'] == 'donation') {
        print('Approving blood donation...');
        await bloodRequestProvider.updateBloodDonationStatus(
          donationId: _reservationData['id'],
          status: 'approved',
        );
        print('Blood donation approved successfully');
      }

      // Update local state immediately
      setState(() {
        _reservationData['status'] = 'approved';
      });
      print('Local state updated');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item approved successfully')),
        );
      }
    } catch (e, stack) {
      print('Error in _handleApprove: $e');
      print('Stack trace: $stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving item: ${e.toString()}')),
        );
      }
    }
  }

  // Handle Record Outcome action
  Future<void> _handleOutcome(BuildContext context, String outcome) async {
    try {
      String? doctorNotes;
      if (outcome == 'cancelled') {
        doctorNotes = await _showCancellationReasonDialog(context);
        if (doctorNotes == null || doctorNotes.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cancellation reason is required')),
            );
          }
          return;
        }
      }

      final bloodRequestProvider = Provider.of<BloodRequestProvider>(context, listen: false);
      await bloodRequestProvider.updateReservationOutcome(
        itemId: _reservationData['id'],
        itemType: _reservationData['type'],
        outcome: outcome,
        notes: doctorNotes,
      );

      // Update local state immediately
      setState(() {
        _reservationData['outcome'] = outcome;
        _reservationData['status'] = outcome;
        if (doctorNotes != null) {
          _reservationData['doctorNotes'] = doctorNotes;
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Outcome recorded: ${outcome.toUpperCase()}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error recording outcome: ${e.toString()}')),
        );
      }
    }
  }

  void _showOutcomeBottomSheet(BuildContext context) {
    String? selectedOutcome;
    final TextEditingController reasonController = TextEditingController();
    final TextEditingController notesController = TextEditingController();
    final _formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Record Outcome',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      children: [
                        ChoiceChip(
                          label: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green[700]),
                              const SizedBox(width: 6),
                              const Text('Completed'),
                            ],
                          ),
                          selected: selectedOutcome == 'completed',
                          selectedColor: Colors.green[100],
                          onSelected: (_) => setState(() => selectedOutcome = 'completed'),
                        ),
                        ChoiceChip(
                          label: Row(
                            children: [
                              Icon(Icons.cancel, color: Colors.blueGrey[700]),
                              const SizedBox(width: 6),
                              const Text('Cancelled'),
                            ],
                          ),
                          selected: selectedOutcome == 'cancelled',
                          selectedColor: Colors.blueGrey[100],
                          onSelected: (_) => setState(() => selectedOutcome = 'cancelled'),
                        ),
                        ChoiceChip(
                          label: Row(
                            children: [
                              Icon(Icons.warning, color: Colors.orange[700]),
                              const SizedBox(width: 6),
                              const Text('Problem'),
                            ],
                          ),
                          selected: selectedOutcome == 'problem',
                          selectedColor: Colors.orange[100],
                          onSelected: (_) => setState(() => selectedOutcome = 'problem'),
                        ),
                        ChoiceChip(
                          label: Row(
                            children: [
                              Icon(Icons.person_off, color: Colors.red[700]),
                              const SizedBox(width: 6),
                              const Text('No Show'),
                            ],
                          ),
                          selected: selectedOutcome == 'no show',
                          selectedColor: Colors.red[100],
                          onSelected: (_) => setState(() => selectedOutcome = 'no show'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (selectedOutcome == 'cancelled' || selectedOutcome == 'problem')
                      TextFormField(
                        controller: reasonController,
                        decoration: const InputDecoration(
                          labelText: 'Reason (required)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if ((selectedOutcome == 'cancelled' || selectedOutcome == 'problem') && (value == null || value.isEmpty)) {
                            return 'Reason is required for this outcome.';
                          }
                          return null;
                        },
                      ),
                    if (selectedOutcome == 'cancelled' || selectedOutcome == 'problem')
                      const SizedBox(height: 16),
                    TextFormField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Doctor Notes (optional)',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            if (selectedOutcome == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please select an outcome.')),
                              );
                              return;
                            }
                            if (!_formKey.currentState!.validate()) return;
                            await Provider.of<BloodRequestProvider>(context, listen: false).updateReservationOutcome(
                              itemId: _reservationData['id'],
                              itemType: _reservationData['type'],
                              outcome: selectedOutcome!,
                              notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                              reason: reasonController.text.trim().isEmpty ? null : reasonController.text.trim(),
                            );
                            setState(() {
                              _reservationData['outcome'] = selectedOutcome;
                              _reservationData['notes'] = notesController.text.trim();
                              _reservationData['reason'] = reasonController.text.trim();
                            });
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Outcome recorded successfully!')),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[900],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                          ),
                          child: const Text('Save Outcome'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloodRequestProvider = Provider.of<BloodRequestProvider>(context);
    final userData = _reservationData['userData'] as Map<String, dynamic>? ?? {};
    final userName = userData['name'] as String? ?? 'N/A';
    final userEmail = userData['email'] as String? ?? 'N/A';
    final userPhone = userData['phone'] as String? ?? 'N/A';
    final userDateOfBirth = userData['dateOfBirth'] as Timestamp?;
    final userAge = userDateOfBirth != null
        ? (DateTime.now().difference(userDateOfBirth.toDate()).inDays / 365).floor()
        : 'N/A';
    final itemType = _reservationData['type'] == 'request' ? 'Blood Request' : 'Blood Donation';

    return Scaffold(
      appBar: AppBar(
        title: Text(itemType + ' Details'),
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
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Status Card
            Card(
              margin: EdgeInsets.zero,
              elevation: 2.0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 20.0),
                decoration: BoxDecoration(
                  color: _getStatusColor(
                    (_reservationData['outcome'] != null && _reservationData['outcome'].toString().isNotEmpty)
                      ? _reservationData['outcome'] as String
                      : 'pending',
                  ).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Current Status',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(
                          (_reservationData['outcome'] != null && _reservationData['outcome'].toString().isNotEmpty)
                            ? _reservationData['outcome'] as String
                            : 'pending',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: _buildStatusChip(
                          (_reservationData['outcome'] != null && _reservationData['outcome'].toString().isNotEmpty)
                            ? _reservationData['outcome'] as String
                            : 'pending',
                        ),
                      ),
                    ),
                    if (_reservationData['outcome'] != null && _reservationData['outcome'].toString().isNotEmpty &&
                        _reservationData['outcomeDoctorName'] != null && _reservationData['outcomeDoctorEmail'] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Center(
                          child: Text(
                            'Recorded by: Dr.${_reservationData['outcomeDoctorName']} (Email: ${_reservationData['outcomeDoctorEmail']})',
                            style: const TextStyle(fontSize: 14, color: Colors.blueGrey),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // User Info Section
            Card(
              margin: EdgeInsets.zero,
              elevation: 2.0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.person_outline, color: Colors.red[900], size: 24),
                        const SizedBox(width: 12),
                        Text(
                          'User Information',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.red[900],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, thickness: 1),
                    _buildInfoRow('Name', userName, Icons.person_outline),
                    const SizedBox(height: 12),
                    _buildInfoRow('Email', userEmail, Icons.email_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Phone', userPhone, Icons.phone_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Age', '$userAge', Icons.cake_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Request/Donation Details Section
            Card(
              margin: EdgeInsets.zero,
              elevation: 2.0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          itemType == 'Blood Request' ? Icons.bloodtype_outlined : Icons.favorite_border_outlined,
                          color: Colors.red[900],
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Details',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.red[900],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, thickness: 1),
                    _buildInfoRow('Type', itemType, itemType == 'Blood Request' ? Icons.bloodtype_outlined : Icons.favorite_border_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Blood Type', _reservationData['bloodType'] ?? 'N/A', Icons.opacity_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Units', '${_reservationData['units'] ?? 'N/A'}', Icons.format_list_numbered_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Reason', _reservationData['reason'] ?? 'N/A', Icons.info_outline),
                    const SizedBox(height: 12),
                    _buildInfoRow('Hospital', _reservationData['hospitalLocation'] ?? 'N/A', Icons.local_hospital_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Date', DateFormat('MMMM d, y').format((_reservationData['time'] as Timestamp).toDate()), Icons.calendar_today_outlined),
                    const SizedBox(height: 12),
                    _buildInfoRow('Time', DateFormat('h:mm a').format((_reservationData['time'] as Timestamp).toDate()), Icons.access_time_outlined),
                    if (_reservationData['doctorReport'] != null && _reservationData['doctorReport'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Center(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.picture_as_pdf),
                            label: const Text('View Doctor Report'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[900],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                            onPressed: () async {
                              final url = _reservationData['doctorReport'];
                              if (await canLaunch(url)) {
                                await launch(url);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Could not open the report.')),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Rejection/Cancellation Reason Display
            if ((_reservationData['status'] == 'rejected' && _reservationData['rejectionReason'] != null) ||
                (_reservationData['status'] == 'cancelled' && _reservationData['doctorNotes'] != null)) ...[
              Card(
                margin: EdgeInsets.zero,
                elevation: 2.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _reservationData['status'] == 'rejected' ? Icons.cancel_outlined : Icons.event_busy_outlined,
                            color: Colors.red[900],
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _reservationData['status'] == 'rejected' ? 'Rejection Reason' : 'Cancellation Reason',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red[900],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, thickness: 1),
                      Text(
                        _reservationData['status'] == 'rejected' ? _reservationData['rejectionReason'] : _reservationData['doctorNotes'],
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.red[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Action Buttons
            if (_reservationData['status'] == 'pending')
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: OutlinedButton(
                        onPressed: bloodRequestProvider.isLoading ? null : () => _handleReject(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: bloodRequestProvider.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Reject'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: ElevatedButton(
                        onPressed: bloodRequestProvider.isLoading ? null : () => _handleApprove(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: bloodRequestProvider.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                              )
                            : const Text('Approve'),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 24),

            if (_reservationData['outcome'] == null || _reservationData['outcome'].toString().isEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => _showOutcomeBottomSheet(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('Record Outcome'),
              ),
            ],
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

  // Helper function to get status color
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.blueGrey;
      case 'problem':
        return Colors.orange;
      case 'no show':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
} 
