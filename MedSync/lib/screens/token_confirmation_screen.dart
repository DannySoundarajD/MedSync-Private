import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/health_provider.dart';
import '../models/patient_model.dart';
import 'package:google_fonts/google_fonts.dart';

class TokenConfirmationScreen extends StatelessWidget {
  final PatientDetails patient;

  const TokenConfirmationScreen({super.key, required this.patient});

  // Patient Lavender Palette
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _white = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<HealthProvider>(
        builder: (context, provider, child) {
          if (patient.tokenId == null) {
            return const Center(child: Text('No token generated.'));
          }

          String hospitalName = 'General Waitlist';
          DateTime appointmentTime =
              DateTime.now().add(const Duration(minutes: 15));

          if (patient.assignedHospitalId != null) {
            try {
              final hospital = provider.hospitals.firstWhere(
                (h) => h.id == patient.assignedHospitalId,
              );
              hospitalName = hospital.name;
              appointmentTime = DateTime.now().add(hospital.estimatedWaitTime);
            } catch (_) {}
          }

          return Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF4A2E8F),
                  Color(0xFF5B3FA0),
                  Color(0xFF7355B8),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    if (Navigator.canPop(context)) ...[
                      Align(
                        alignment: Alignment.topLeft,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _white.withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: _white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      const SizedBox(height: 40),
                    ],
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 80,
                      color: _white,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Registration Successful!',
                      style: GoogleFonts.manrope(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _white,
                      ),
                    ),
                    const SizedBox(height: 40),
                    _buildTokenCard(
                      context,
                      patient.tokenId!,
                      appointmentTime,
                      hospitalName,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: _white),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Please arrive 10 minutes before your slot. No need to stand in line!',
                              style: GoogleFonts.manrope(
                                fontSize: 13,
                                color: _white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _white.withValues(alpha: 0.15),
                          foregroundColor: _white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: _white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'BACK TO HOME',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
        color: _white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A2E8F).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'DIGITAL TOKEN',
            style: GoogleFonts.manrope(
              color: Colors.black.withValues(alpha: 0.5),
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tokenId,
            style: GoogleFonts.manrope(
              color: _lavenderDeep,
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
            style: GoogleFonts.manrope(
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),
          Text(
            DateFormat('hh:mm a').format(time),
            style: GoogleFonts.manrope(
              color: Colors.black,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hospitalName,
            style: GoogleFonts.manrope(
              color: _lavenderDeep,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}





