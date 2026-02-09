import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/blood_request_provider.dart';
import 'donor/donation_history.dart';
import 'recipient/request_blood.dart';
import 'donor/nearby_centers.dart';
import 'donor/donate_blood.dart';
import 'home_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/recipient_profile.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final List<Widget> _screens = [];

  @override
  void initState() {
    super.initState();
    _initializeScreens();
  }

  void _initializeScreens() {
    final userType = Provider.of<AuthProvider>(context, listen: false).userType;
    _screens.addAll([
      const HomeScreen(),
      userType == 'recipient' ? const RecipientProfile() : const ProfileScreen(),
    ]);
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userType = Provider.of<AuthProvider>(context).userType;
    final theme = Theme.of(context);

    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(userType == 'recipient' ? Icons.person_outline : Icons.person_outline),
            activeIcon: Icon(userType == 'recipient' ? Icons.person : Icons.person),
            label: userType == 'recipient' ? 'Profile' : 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: theme.colorScheme.onSurface.withOpacity(0.6),
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 8,
      ),
    );
  }
} 