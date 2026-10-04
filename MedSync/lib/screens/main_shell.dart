import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../services/permission_service.dart';
import '../widgets/permission_gate_screen.dart' show PermissionGateOverlay;
import 'patient_dashboard_screen.dart';
import 'doctor_list_screen.dart';
import 'profile_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'hospital_dashboard_screen.dart';
import 'doctor_slot_requests_screen.dart';
import 'doctor_approved_slots_screen.dart';
import 'hospital_slot_management_screen.dart';
import 'hipaa_data_entry_screen.dart';
import 'resource_management_screen.dart';
import 'compliance_status_screen.dart';
import '../providers/health_provider.dart';
import 'chat_list_screen.dart';
import 'your_appointments_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  /// Tri-state: null = still checking, false = needs permissions, true = all granted.
  bool? _permissionsGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      if (!mounted) return;
      final authProvider = Provider.of<local_auth.AuthProvider>(context, listen: false);
      await authProvider.loadUser();
      Provider.of<HealthProvider>(context, listen: false).loadPatientData();

      final user = authProvider.currentUser;
      if (user != null && (user.role == UserRole.doctor || user.role == UserRole.hospital)) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'isActive': false});
        } catch (e) {
          debugPrint('Error setting isActive to false on init: $e');
        }
      }
    });
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      final authProvider = Provider.of<local_auth.AuthProvider>(context, listen: false);
      final user = authProvider.currentUser;
      if (user != null && (user.role == UserRole.doctor || user.role == UserRole.hospital)) {
        try {
          FirebaseFirestore.instance.collection('users').doc(user.uid).update({'isActive': false});
        } catch (e) {
          debugPrint('Error setting isActive to false on lifecycle change: $e');
        }
      }
    }
  }

  /// Determines which permissions are needed for the current user role,
  /// then checks whether they are already granted.
  Future<void> _checkPermissions() async {
    // We need to wait for the auth provider to load the user,
    // but we can start with a generic check right away.
    final required = _requiredPermissionsForRole(null);
    final granted = await PermissionService.areAllGranted(required);
    if (mounted) setState(() => _permissionsGranted = granted);
  }

  /// Returns the required permissions for a given role.
  List<AppPermissionType> _requiredPermissionsForRole(UserRole? role) {
    switch (role) {
      case UserRole.hospital:
        // Hospitals only need location (no calls).
        return [AppPermissionType.location];
      case UserRole.doctor:
        // Doctors need location + phone (to call patients).
        return [AppPermissionType.location, AppPermissionType.phone];
      case UserRole.patient:
      case null:
        // Patients need location + phone (to call doctors / SOS).
        return [AppPermissionType.location, AppPermissionType.phone];
    }
  }

  List<_ShellDestination> _destinationsFor(UserRole? role, MedSyncUser? user) {
    if (role == UserRole.doctor) {
      return [
        _ShellDestination(
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Dashboard',
          pageBuilder: _doctorDashboardPage,
        ),
        _ShellDestination(
          icon: Icons.calendar_month_outlined,
          activeIcon: Icons.calendar_month_rounded,
          label: 'Slot Requests',
          pageBuilder: _doctorSlotRequestsPage,
        ),
        _ShellDestination(
          icon: Icons.event_available_outlined,
          activeIcon: Icons.event_available_rounded,
          label: 'Approved',
          pageBuilder: _doctorApprovedSlotsPage,
        ),
        _ShellDestination(
          icon: Icons.chat_bubble_outline_rounded,
          activeIcon: Icons.chat_bubble_rounded,
          label: 'Chats',
          pageBuilder: (_) => const ChatListScreen(),
        ),
        _ShellDestination(
          icon: Icons.person_outline,
          activeIcon: Icons.person_rounded,
          label: 'Profile',
          pageBuilder: _profilePage,
        ),
      ];
    }

    if (role == UserRole.hospital) {
      return [
        _ShellDestination(
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Dashboard',
          pageBuilder: _hospitalDashboardPage,
        ),
        _ShellDestination(
          icon: Icons.event_note_outlined,
          activeIcon: Icons.event_note_rounded,
          label: 'Slots',
          pageBuilder: _hospitalSlotManagementPage,
        ),
        _ShellDestination(
          icon: Icons.admin_panel_settings_outlined,
          activeIcon: Icons.admin_panel_settings_rounded,
          label: 'HIPAA',
          pageBuilder: _hipaaEntryPage,
        ),
        _ShellDestination(
          icon: Icons.inventory_2_outlined,
          activeIcon: Icons.inventory_2_rounded,
          label: 'Resources',
          pageBuilder: _resourceManagementPage,
        ),
        _ShellDestination(
          icon: Icons.verified_user_outlined,
          activeIcon: Icons.verified_user_rounded,
          label: 'Compliance',
          pageBuilder: _complianceStatusPage,
        ),
        _ShellDestination(
          icon: Icons.person_outline,
          activeIcon: Icons.person_rounded,
          label: 'Profile',
          pageBuilder: _profilePage,
        ),
      ];
    }

    return [
      _ShellDestination(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: 'Dashboard',
        pageBuilder: _patientDashboardPage,
      ),
      _ShellDestination(
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month_rounded,
        label: 'Appointments',
        pageBuilder: _yourAppointmentsPage,
      ),
      _ShellDestination(
        icon: Icons.search_rounded,
        activeIcon: Icons.search_rounded,
        label: 'Doctors',
        pageBuilder: _doctorListPage,
      ),
      _ShellDestination(
        icon: Icons.person_outline,
        activeIcon: Icons.person_rounded,
        label: 'Profile',
        pageBuilder: _profilePage,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<local_auth.AuthProvider>(
      builder: (context, auth, child) {
        final user = auth.currentUser;

        if (FirebaseAuth.instance.currentUser != null && user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // ---- Permission gate ----
        // While still checking → show a simple loading overlay.
        if (_permissionsGranted == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        // --------------------------

        final navItems = _destinationsFor(user?.role, user);
        final pages = navItems.map((item) => item.pageBuilder(user)).toList();

        if (_currentIndex >= pages.length) {
          _currentIndex = 0;
        }

        final width = MediaQuery.of(context).size.width;
        final bool useRail = width >= 720;
        final bool isPatient = user?.role == UserRole.patient || user?.role == null;
        final bool isHospital = user?.role == UserRole.hospital;
        final roleAccent = _roleAccent(user?.role);

        // ---- Build real shell + optional permission overlay ----
        final role = user?.role;
        final accent = _roleAccent(role);
        final shell = _buildAppShell(
          user: user,
          navItems: navItems,
          pages: pages,
          isPatient: isPatient,
          isHospital: isHospital,
          roleAccent: roleAccent,
          useRail: useRail,
        );

        // If permissions still needed → float the overlay on top.
        if (_permissionsGranted == false) {
          final roleLabel = role == UserRole.doctor
              ? 'Doctor'
              : role == UserRole.hospital
                  ? 'Hospital'
                  : 'User';
          return Stack(
            children: [
              shell,
              PermissionGateOverlay(
                requiredPermissions: _requiredPermissionsForRole(role),
                accentColor: accent,
                roleLabel: roleLabel,
                appName: 'MedSync',
                onPermissionsGranted: () {
                  setState(() => _permissionsGranted = true);
                },
              ),
            ],
          );
        }

        return shell;
      },
    );
  }

  /// Builds the actual navigation shell (rail on wide screens, bottom bar on mobile).
  Widget _buildAppShell({
    required MedSyncUser? user,
    required List<_ShellDestination> navItems,
    required List<Widget> pages,
    required bool isPatient,
    required bool isHospital,
    required Color roleAccent,
    required bool useRail,
  }) {
    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  right: BorderSide(color: AppTheme.borderColor),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryDark.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: NavigationRail(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _currentIndex = i),
                  backgroundColor: Colors.transparent,
                  selectedIconTheme: IconThemeData(
                    color: roleAccent,
                    size: 26,
                  ),
                  unselectedIconTheme: IconThemeData(
                    color: AppTheme.lavLightTextTertiary,
                    size: 24,
                  ),
                  selectedLabelTextStyle: GoogleFonts.manrope(
                    color: roleAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  unselectedLabelTextStyle: GoogleFonts.manrope(
                    color: AppTheme.lavLightTextTertiary,
                    fontSize: 12,
                  ),
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: roleAccent.withValues(alpha: 0.12),
                  destinations: navItems
                      .map(
                        (item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.activeIcon),
                          label: Text(item.label),
                          padding: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: pages,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      extendBody: true,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: 8,
          ),
          child: Container(
            height: isPatient ? 60 : 68,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: roleAccent.withValues(alpha: 0.15),
                  blurRadius: 24,
                  offset: const Offset(0, -4),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: roleAccent.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: navItems.length >= 6 ? 6.0 : 0.0),
                child: Row(
                  mainAxisAlignment: isHospital
                      ? MainAxisAlignment.spaceAround
                      : MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    navItems.length,
                    (index) {
                      final item = navItems[index];
                      final isSelected = _currentIndex == index;
                      final bool manyItems = navItems.length == 5;
                      final bool veryManyItems = navItems.length >= 6;

                      final double hPadding = isPatient
                          ? 8.0
                          : (veryManyItems ? 4.0 : (manyItems ? 8.0 : 14.0));
                      final double vPadding = isPatient
                          ? 3.0
                          : (veryManyItems ? 3.0 : (manyItems ? 4.0 : 5.0));
                      final double iconSize = isPatient
                          ? 19.0
                          : (veryManyItems ? 18.0 : (manyItems ? 20.0 : 24.0));
                      final double fontSize = isPatient
                          ? 9.5
                          : (veryManyItems ? 8.5 : (manyItems ? 9.5 : 11.0));

                      Widget navButton = GestureDetector(
                        onTap: () => setState(() => _currentIndex = index),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              vertical: isPatient ? 2.0 : 4.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: EdgeInsets.symmetric(
                                  horizontal: hPadding,
                                  vertical: vPadding,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? roleAccent.withValues(alpha: 0.12)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isSelected ? item.activeIcon : item.icon,
                                  color: isSelected
                                      ? roleAccent
                                      : AppTheme.lavLightTextTertiary,
                                  size: iconSize,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  style: GoogleFonts.manrope(
                                    color: isSelected
                                        ? roleAccent
                                        : AppTheme.lavLightTextTertiary,
                                    fontSize: fontSize,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    height: 1.1,
                                  ),
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                      return isHospital
                          ? Expanded(child: navButton)
                          : navButton;
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _patientDashboardPage(MedSyncUser? user) => PatientDashboardScreen(
        onNavigateToProfile: () {
          setState(() => _currentIndex = 3);
        },
        onNavigateToAppointments: () {
          setState(() => _currentIndex = 1);
        },
      );

  Widget _yourAppointmentsPage(MedSyncUser? user) =>
      const YourAppointmentsScreen();

  Widget _doctorDashboardPage(MedSyncUser? user) =>
      const DoctorDashboardScreen();

  Widget _doctorSlotRequestsPage(MedSyncUser? user) =>
      const DoctorSlotRequestsScreen();

  Widget _doctorApprovedSlotsPage(MedSyncUser? user) =>
      const DoctorApprovedSlotsScreen();

  Widget _hospitalDashboardPage(MedSyncUser? user) =>
      const HospitalDashboardScreen();

  Widget _hospitalSlotManagementPage(MedSyncUser? user) =>
      const HospitalSlotManagementScreen();

  Widget _hipaaEntryPage(MedSyncUser? user) => const HIPAADataEntryScreen();

  Widget _resourceManagementPage(MedSyncUser? user) =>
      const ResourceManagementScreen();

  Widget _complianceStatusPage(MedSyncUser? user) =>
      ComplianceStatusScreen(
        onNavigateToHIPAA: () {
          setState(() => _currentIndex = 2);
        },
      );

  Widget _doctorListPage(MedSyncUser? user) => const DoctorListScreen();

  Widget _profilePage(MedSyncUser? user) => const ProfileScreen();

  Color _roleAccent(UserRole? role) {
    switch (role) {
      case UserRole.doctor:
        return AppTheme.primaryColor;
      case UserRole.hospital:
        return const Color(0xFF00897B);
      case UserRole.patient:
      case null:
        return const Color(0xFF5B3FA0); // Patient Lavender
    }
  }


}

class _ShellDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Widget Function(MedSyncUser? user) pageBuilder;

  _ShellDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.pageBuilder,
  });
}







