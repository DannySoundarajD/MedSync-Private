import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/health_provider.dart';
import '../theme/app_theme.dart';
import 'doctor_dashboard_screen.dart';

class TokenConfirmationScreen extends StatelessWidget {
  const TokenConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<HealthProvider>(
        builder: (context, provider, child) {
          final patient = provider.currentPatient;
          if (patient == null || patient.assignedHospitalId == null) {
            return const Center(child: Text('No token generated.'));
          }

          final hospital = provider.hospitals.firstWhere(
            (h) => h.id == patient.assignedHospitalId,
          );
          final appointmentTime = DateTime.now().add(
            hospital.estimatedWaitTime,
          );

          return Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.backgroundColor,
                  AppTheme.primaryColor.withAlpha((255 * 0.2).toInt()),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 80,
                      color: AppTheme.accentColor,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Registration Successful!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 40),
                    _buildTokenCard(
                      context,
                      patient.tokenId!,
                      appointmentTime,
                      hospital.name,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.glassBox(opacity: 0.1),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Colors.blueAccent,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Please arrive 10 minutes before your slot. No need to stand in line!',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white10,
                        ),
                        child: const Text('BACK TO HOME'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DoctorDashboardScreen(),
                        ),
                      ),
                      child: const Text(
                        'ACCESS DOCTOR DASHBOARD (Demo)',
                        style: TextStyle(color: Colors.indigoAccent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTokenCard(
    BuildContext context,
    String tokenId,
    DateTime time,
    String hospitalName,
  ) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((255 * 0.3).toInt()),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'DIGITAL TOKEN',
            style: TextStyle(
              color: Colors.black.withAlpha((255 * 0.5).toInt()),
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tokenId,
            style: const TextStyle(
              color: AppTheme.backgroundColor,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.black12, thickness: 1),
          const SizedBox(height: 24),
          Text(
            'Your turn:',
            style: TextStyle(color: Colors.black.withValues(alpha: 0.5)),
          ),
          Text(
            DateFormat('hh:mm a').format(time),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hospitalName,
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
