import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import 'patient_dashboard_screen.dart';
import 'doctor_list_screen.dart';
import 'profile_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'hospital_dashboard_screen.dart';
import '../providers/health_provider.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<local_auth.AuthProvider>(context, listen: false).loadUser();
      Provider.of<HealthProvider>(context, listen: false).loadPatientData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<local_auth.AuthProvider>(builder: (context, auth, child) {
      final user = auth.currentUser;
      final List<Widget> pages;
      final List<BottomNavigationBarItem> navItems;

      if (user?.role == UserRole.doctor) {
        pages = [const DoctorDashboardScreen(), const DoctorListScreen(), const ProfileScreen()];
        navItems = const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_outlined), activeIcon: Icon(Icons.chat_rounded), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ];
      } else if (user?.role == UserRole.hospital) {
        pages = [const HospitalDashboardScreen(), const ProfileScreen()];
        navItems = const [
          BottomNavigationBarItem(icon: Icon(Icons.hub_outlined), activeIcon: Icon(Icons.hub_rounded), label: 'Panel'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ];
      } else {
        // Patient role
        pages = [
          const PatientDashboardScreen(),
          const DoctorListScreen(),
          const ProfileScreen(),
        ];
        navItems = const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_outlined), activeIcon: Icon(Icons.chat_rounded), label: 'Chat Doctor'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ];
      }

      return Scaffold(
        body: IndexedStack(index: _currentIndex, children: pages),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            boxShadow: [BoxShadow(color: Colors.black.withAlpha((255 * 0.3).toInt()), blurRadius: 16, offset: const Offset(0, -4))],
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: AppTheme.primaryColor,
            unselectedItemColor: Colors.white38,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            items: navItems,
          ),
        ),
      );
    });
  }
}
