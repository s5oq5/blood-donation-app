import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class NearbyCenters extends StatelessWidget {
  const NearbyCenters({super.key});

  Future<void> _launchURL(String url) async {
    if (!await launchUrl(Uri.parse(url))) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final centers = [
      {
        'name': 'Blood Bank Center',
        'address': '123 Main Street, City',
        'phone': '+1234567890',
        'hours': 'Mon-Fri: 9:00 AM - 5:00 PM',
        'website': 'https://example.com',
        'distance': '2.5 km',
      },
      {
        'name': 'Community Blood Center',
        'address': '456 Oak Avenue, Town',
        'phone': '+1987654321',
        'hours': 'Mon-Sat: 8:00 AM - 6:00 PM',
        'website': 'https://example.com',
        'distance': '3.8 km',
      },
      {
        'name': 'Regional Blood Bank',
        'address': '789 Pine Road, Village',
        'phone': '+1122334455',
        'hours': 'Mon-Sun: 24/7',
        'website': 'https://example.com',
        'distance': '5.2 km',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Centers'),
        backgroundColor: Colors.red[900],
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: centers.length,
        itemBuilder: (context, index) {
          final center = centers[index];
          final name = center['name'] as String;
          final address = center['address'] as String;
          final phone = center['phone'] as String;
          final hours = center['hours'] as String;
          final website = center['website'] as String;
          final distance = center['distance'] as String;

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
                          name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          distance,
                          style: TextStyle(
                            color: Colors.green[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(context, 'Address', address, Icons.location_on_outlined),
                  const SizedBox(height: 8),
                  _buildInfoRow(context, 'Phone', phone, Icons.phone_outlined),
                  const SizedBox(height: 8),
                  _buildInfoRow(context, 'Hours', hours, Icons.access_time_outlined),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildActionButton(
                        context,
                        'Call',
                        Icons.phone,
                        Colors.green,
                        () => _launchURL('tel:$phone'),
                      ),
                      _buildActionButton(
                        context,
                        'Directions',
                        Icons.directions,
                        Colors.blue,
                        () => _launchURL('https://maps.google.com/?q=$address'),
                      ),
                      _buildActionButton(
                        context,
                        'Website',
                        Icons.language,
                        Colors.purple,
                        () => _launchURL(website),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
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

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
} 