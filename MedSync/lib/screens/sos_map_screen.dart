import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:google_fonts/google_fonts.dart';

class SOSMapScreen extends StatefulWidget {
  const SOSMapScreen({super.key});

  @override
  State<SOSMapScreen> createState() => _SOSMapScreenState();
}

class _SOSMapScreenState extends State<SOSMapScreen> {
  LatLng? _currentPosition;
  bool _isLoading = true;
  String _errorMsg = '';
  final MapController _mapController = MapController();

  // To store nearby active doctors/hospitals
  List<DocumentSnapshot> _nearbyEntities = [];

  @override
  void initState() {
    super.initState();
    _fetchLocationAndNearby();
  }

  Future<void> _fetchLocationAndNearby() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _errorMsg = 'Location services are disabled.';
            _isLoading = false;
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _errorMsg = 'Location permissions are denied.';
              _isLoading = false;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _errorMsg = 'Location permissions are permanently denied.';
            _isLoading = false;
          });
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
      }

      _fetchNearbyEntities(position.latitude, position.longitude);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMsg = 'Error fetching location: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _fetchNearbyEntities(double lat, double lng) {
    FirebaseFirestore.instance
        .collection('users')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;

      const Distance distance = Distance();
      final patientLatLng = LatLng(lat, lng);

      final filtered = snapshot.docs.where((doc) {
        final data = doc.data();
        if (data['role'] != 'doctor' && data['role'] != 'hospital') return false;
        if (data['location'] == null || data['location']['geopoint'] == null) {
          return false;
        }

        final gp = data['location']['geopoint'] as GeoPoint;
        final entityLatLng = LatLng(gp.latitude, gp.longitude);

        final distInMeters =
            distance.as(LengthUnit.Meter, patientLatLng, entityLatLng);
        return (distInMeters / 1000.0) <= 2.0; // 2km radius
      }).toList();

      setState(() {
        _nearbyEntities = filtered;
        _isLoading = false;
      });
    }, onError: (e) {
      if (mounted) {
        setState(() {
          _errorMsg = 'Error fetching nearby helpers: $e';
          _isLoading = false;
        });
      }
    });
  }

  void _recenterMap() {
    if (_currentPosition != null) {
      _mapController.move(_currentPosition!, 14.5);
    } else {
      _fetchLocationAndNearby();
    }
  }

  void _refreshNearby() {
    setState(() {
      _isLoading = true;
      _errorMsg = '';
    });
    _fetchLocationAndNearby();
  }

  void _showEntityDetails(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final name = data['name'] ?? 'Unknown';
        final phone = data['phone'] ?? '';
        final isDoctor = data['role'] == 'doctor';
        final role = isDoctor ? 'Doctor' : 'Hospital';
        final specialization = data['specialization'] ?? '';

        String locationStr = '';
        if (data['address'] != null && data['address'] is Map) {
          final addr = data['address'] as Map<String, dynamic>;
          if (addr['city'] != null && addr['state'] != null) {
            locationStr = "${addr['city']}, ${addr['state']}";
          } else if (addr['full'] != null) {
            locationStr = addr['full'];
          }
        }

        // Calculate distance
        String distanceStr = '';
        if (_currentPosition != null &&
            data['location'] != null &&
            data['location']['geopoint'] != null) {
          final gp = data['location']['geopoint'] as GeoPoint;
          final distance = const Distance().as(
            LengthUnit.Meter,
            _currentPosition!,
            LatLng(gp.latitude, gp.longitude),
          );
          distanceStr = '${(distance / 1000.0).toStringAsFixed(1)} km away';
        }

        if (locationStr.isEmpty) {
          locationStr = distanceStr;
        } else if (distanceStr.isNotEmpty) {
          locationStr += ' ($distanceStr)';
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Handle bar
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                // Entity Type Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDoctor
                        ? const Color(0xFFDC2626).withValues(alpha: 0.12)
                        : const Color(0xFF00897B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDoctor
                          ? const Color(0xFFDC2626).withValues(alpha: 0.3)
                          : const Color(0xFF00897B).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isDoctor
                            ? Icons.medical_information_rounded
                            : Icons.local_hospital_rounded,
                        size: 16,
                        color: isDoctor
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF00897B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        role.toUpperCase(),
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isDoctor
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF00897B),
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (distanceStr.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[400],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          distanceStr,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF52677A),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  name,
                  style: GoogleFonts.manrope(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF13263A),
                  ),
                  textAlign: TextAlign.center,
                ),

                if (specialization.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    specialization,
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      color: const Color(0xFF52677A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                if (locationStr.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            locationStr,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF13263A),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (phone.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        color: Colors.grey[600],
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        phone,
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF13263A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                ElevatedButton.icon(
                  onPressed: () async {
                    if (phone.isNotEmpty) {
                      await FlutterPhoneDirectCaller.callNumber(phone);
                    }
                  },
                  icon: const Icon(Icons.phone_in_talk_rounded, size: 20),
                  label: Text(
                    'Direct Call Now',
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 10,
        bottom: 16,
        left: 18,
        right: 18,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE53935), // Vibrant clinical crimson
            Color(0xFFDC2626), // Deep emergency red
            Color(0xFF991B1B), // Rich dark red
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFDC2626).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Glassmorphic Back Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 14),

          // Title
          Expanded(
            child: Text(
              'SOS - Nearby Helpers',
              style: GoogleFonts.manrope(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),

          // Header Refresh Action Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _refreshNearby,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              color: Color(0xFFDC2626),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Locating nearby helpers...',
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF13263A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Finding active doctors and hospital units',
            style: GoogleFonts.manrope(
              fontSize: 13,
              color: const Color(0xFF52677A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                color: Color(0xFFDC2626),
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Location Access Needed',
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF13263A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMsg,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 14,
                color: const Color(0xFF52677A),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _fetchLocationAndNearby,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                'Try Again',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoLocationState() {
    return Center(
      child: Text(
        'Waiting for GPS coordinates...',
        style: GoogleFonts.manrope(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF52677A),
        ),
      ),
    );
  }

  Widget _buildMapFloatingButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: isPrimary ? const Color(0xFFDC2626) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPrimary
                  ? Colors.transparent
                  : const Color(0xFFD9E3EA),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isPrimary
                    ? const Color(0xFFDC2626).withValues(alpha: 0.38)
                    : Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              color: isPrimary ? Colors.white : const Color(0xFF13263A),
              size: 26,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: Column(
        children: [
          // Header with emergency gradient, back button, title, and recenter
          _buildHeader(context),

          // Map view
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _errorMsg.isNotEmpty
                    ? _buildErrorState()
                    : _currentPosition == null
                        ? _buildNoLocationState()
                        : Stack(
                            children: [
                              FlutterMap(
                                mapController: _mapController,
                                options: MapOptions(
                                  initialCenter: _currentPosition!,
                                  initialZoom: 14.0,
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName: 'com.medsync.app',
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      // Patient's current location pin
                                      Marker(
                                        point: _currentPosition!,
                                        width: 50,
                                        height: 50,
                                        child: Center(
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: const Color(0xFF1769AA)
                                                      .withValues(alpha: 0.22),
                                                ),
                                              ),
                                              Container(
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: const Color(0xFF1769AA),
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 3,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(0xFF1769AA)
                                                          .withValues(alpha: 0.4),
                                                      blurRadius: 8,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      // Nearby active entities
                                      ..._nearbyEntities.map((doc) {
                                        final data =
                                            doc.data() as Map<String, dynamic>?;
                                        if (data == null ||
                                            data['location'] == null) {
                                          return null;
                                        }
                                        final gp = data['location']['geopoint']
                                            as GeoPoint?;
                                        if (gp == null) return null;

                                        final isDoctor =
                                            data['role'] == 'doctor';

                                        return Marker(
                                          point:
                                              LatLng(gp.latitude, gp.longitude),
                                          width: 36,
                                          height: 36,
                                          child: GestureDetector(
                                            onTap: () => _showEntityDetails(data),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: isDoctor
                                                      ? [
                                                          const Color(0xFFEF4444),
                                                          const Color(0xFFDC2626),
                                                        ]
                                                      : [
                                                          const Color(0xFF10B981),
                                                          const Color(0xFF059669),
                                                        ],
                                                ),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 2.0,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: (isDoctor
                                                            ? const Color(0xFFDC2626)
                                                            : const Color(0xFF059669))
                                                        .withValues(alpha: 0.4),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: Center(
                                                child: Icon(
                                                  isDoctor
                                                      ? Icons.medical_information_rounded
                                                      : Icons.local_hospital_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).whereType<Marker>(),
                                    ],
                                  ),
                                ],
                              ),

                              // Floating map action controls
                              Positioned(
                                bottom: 64,
                                right: 18,
                                child: _buildMapFloatingButton(
                                  icon: Icons.my_location_rounded,
                                  isPrimary: true,
                                  onTap: _recenterMap,
                                ),
                              ),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
