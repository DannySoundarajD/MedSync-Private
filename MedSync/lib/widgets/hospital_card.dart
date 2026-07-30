import 'package:flutter/material.dart';
import '../models/hospital_model.dart';
import '../theme/app_theme.dart';

class HospitalCard extends StatelessWidget {
  final HospitalInfo hospital;
  final VoidCallback onTap;

  const HospitalCard({super.key, required this.hospital, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.glassBox(opacity: 0.1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hospital.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        hospital.location,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hospital.estimatedWaitTime.inMinutes < 30
                        ? Colors.green.withAlpha((255 * 0.2).toInt())
                        : Colors.red.withAlpha((255 * 0.2).toInt()),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.timer_outlined,
                    color: hospital.estimatedWaitTime.inMinutes < 30
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem(
                  context,
                  label: 'Beds',
                  value: '${hospital.availableBeds}/${hospital.totalBeds}',
                  icon: Icons.king_bed_outlined,
                  color: Colors.blueAccent,
                ),
                _buildInfoItem(
                  context,
                  label: 'Doctors',
                  value: '${hospital.freeDoctors} Free',
                  icon: Icons.person_search_outlined,
                  color: Colors.orangeAccent,
                ),
                _buildInfoItem(
                  context,
                  label: 'Wait',
                  value: hospital.waitTimeFormatted,
                  icon: Icons.hourglass_top_outlined,
                  color: Colors.purpleAccent,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.emergency_outlined,
                  size: 16,
                  color: Colors.redAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  'ICU Status: ${hospital.icuAvailable > 0 ? "${hospital.icuAvailable} Beds Available" : "Full"}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: hospital.icuAvailable > 0
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
