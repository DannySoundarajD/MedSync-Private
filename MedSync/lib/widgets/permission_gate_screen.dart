import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/permission_service.dart';
import '../theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Internal data model
// ---------------------------------------------------------------------------
class _PermissionInfo {
  final AppPermissionType type;
  final IconData icon;
  final String title;
  final String description;
  bool isGranted = false;

  _PermissionInfo({
    required this.type,
    required this.icon,
    required this.title,
    required this.description,
  });
}

// ---------------------------------------------------------------------------
// Public widget — pure overlay, NO Scaffold.
// Place this inside a Stack above the real app content.
// ---------------------------------------------------------------------------

/// A slide-up permission overlay that sits on top of the real dashboard.
/// Inspired by the Chennai One transport app: the real app is visible (dimmed)
/// behind a bottom-sheet card asking for permissions.
class PermissionGateOverlay extends StatefulWidget {
  /// Which permissions to ask for.
  final List<AppPermissionType> requiredPermissions;

  /// Role-specific accent colour (Patient = lavender, Doctor = blue, Hospital = teal).
  final Color accentColor;

  /// Role label shown in the greeting ("Hey Patient," / "Hey Doctor,").
  final String roleLabel;

  /// App name shown in the welcome heading.
  final String appName;

  /// Called when ALL required permissions are granted.
  final VoidCallback onPermissionsGranted;

  const PermissionGateOverlay({
    super.key,
    required this.requiredPermissions,
    required this.accentColor,
    required this.roleLabel,
    required this.appName,
    required this.onPermissionsGranted,
  });

  @override
  State<PermissionGateOverlay> createState() => _PermissionGateOverlayState();
}

class _PermissionGateOverlayState extends State<PermissionGateOverlay>
    with TickerProviderStateMixin {
  late final List<_PermissionInfo> _permissions;
  bool _isRequesting = false;
  bool _anyPermanentlyDenied = false;

  late final AnimationController _slideController;
  late final Animation<Offset> _slideAnimation;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _buildPermissionList();
    _checkExistingStatuses();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic));

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) _slideController.forward();
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _buildPermissionList() {
    _permissions = widget.requiredPermissions.map((type) {
      switch (type) {
        case AppPermissionType.location:
          String desc = 'To show nearby hospitals, doctors and enable SOS.';
          if (widget.roleLabel == 'Doctor' || widget.roleLabel == 'Hospital') {
            desc = 'Location for active/inactive status and SOS emergency system.';
          }
          return _PermissionInfo(
            type: type,
            icon: Icons.location_on_rounded,
            title: 'Location Access',
            description: desc,
          );
        case AppPermissionType.phone:
          String desc = 'To directly call doctors and emergency contacts.';
          if (widget.roleLabel == 'Doctor') {
            desc = 'Make direct phone calls to patients.';
          }
          return _PermissionInfo(
            type: type,
            icon: Icons.phone_rounded,
            title: 'Phone / Calls Access',
            description: desc,
          );
      }
    }).toList();
  }

  Future<void> _checkExistingStatuses() async {
    bool anyPermanentlyDenied = false;
    for (final info in _permissions) {
      final p = _permissionFor(info.type);
      final status = await p.status;
      if (mounted) {
        setState(() {
          info.isGranted = status.isGranted;
          if (status.isPermanentlyDenied) anyPermanentlyDenied = true;
        });
      }
    }
    if (mounted) setState(() => _anyPermanentlyDenied = anyPermanentlyDenied);

    // If all already granted, dismiss immediately
    if (_permissions.every((p) => p.isGranted)) {
      widget.onPermissionsGranted();
    }
  }

  Future<void> _requestPermissions() async {
    // If all are already granted, they pressed 'Continue to App' -> dismiss now.
    if (_permissions.every((p) => p.isGranted)) {
      await Future.wait([
        _slideController.reverse(),
        _fadeController.reverse(),
      ]);
      if (mounted) widget.onPermissionsGranted();
      return;
    }

    if (_anyPermanentlyDenied) {
      await PermissionService.openSettings();
      await _checkExistingStatuses();
      return;
    }

    setState(() => _isRequesting = true);

    bool anyPermanentlyDenied = false;

    for (final info in _permissions) {
      if (info.isGranted) continue;
      final status = await _permissionFor(info.type).request();
      if (mounted) setState(() => info.isGranted = status.isGranted);
      if (status.isPermanentlyDenied) anyPermanentlyDenied = true;
    }

    if (mounted) {
      setState(() {
        _isRequesting = false;
        _anyPermanentlyDenied = anyPermanentlyDenied;
      });
    }
  }

  Permission _permissionFor(AppPermissionType type) {
    switch (type) {
      case AppPermissionType.location:
        return Permission.locationWhenInUse;
      case AppPermissionType.phone:
        return Permission.phone;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final lighter = Color.lerp(accent, Colors.white, 0.85)!;

    return Stack(
      children: [
        // ── 1. Dim scrim over the real dashboard ──────────────────────────
        FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            // Absorb taps so the dashboard underneath is not interactive
            onTap: () {},
            child: Container(
              color: Colors.black.withValues(alpha: 0.45),
            ),
          ),
        ),

        // ── 2. Slide-up bottom sheet card ────────────────────────────────
        Align(
          alignment: Alignment.bottomCenter,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.20),
                    blurRadius: 48,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                  // Suppress any inherited yellow underline in overlay context
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(decoration: TextDecoration.none),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      // ── Drag handle ────────────────────────────────────
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: AppTheme.borderColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // ── Welcome header row ─────────────────────────────
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: lighter,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.medical_services_rounded,
                                color: accent, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hey ${widget.roleLabel},',
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              Text(
                                'Welcome to ${widget.appName}!',
                                style: GoogleFonts.manrope(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Text(
                        'To use all features, please grant the following permissions:',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.5,
                          decoration: TextDecoration.none,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ── Permission rows ────────────────────────────────
                      ..._permissions.map((info) => _PermissionRow(
                            info: info,
                            accentColor: accent,
                            lighterColor: lighter,
                          )),

                      // ── Permanently denied warning ─────────────────────
                      if (_anyPermanentlyDenied) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                AppTheme.errorColor.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: AppTheme.errorColor
                                    .withValues(alpha: 0.28)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: AppTheme.errorColor, size: 18),
                              const SizedBox(width: 8),
                               Expanded(
                                child: Text(
                                  'Some permissions are permanently denied. '
                                  'Please enable them in App Settings.',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    color: AppTheme.errorColor,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),

                      // ── CTA button ─────────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed:
                              _isRequesting ? null : _requestPermissions,
                          child: _isRequesting
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color:
                                        Colors.white.withValues(alpha: 0.9),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _anyPermanentlyDenied
                                          ? Icons.settings_rounded
                                          : Icons.shield_rounded,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _anyPermanentlyDenied
                                          ? 'Open App Settings'
                                          : _permissions
                                                  .every((p) => p.isGranted)
                                              ? 'Continue to App'
                                              : _grantButtonLabel(),
                                      style: GoogleFonts.manrope(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                    ),  // Column
                  ),    // DefaultTextStyle.merge
                ),      // Padding
              ),        // SafeArea
            ),          // Container (sheet card)
          ),            // SlideTransition
        ),              // Align
      ],
    );
  }

  String _grantButtonLabel() {
    final pending = _permissions.where((p) => !p.isGranted).toList();
    if (pending.length == 1) return 'Grant ${pending.first.title}';
    return 'Grant Permissions';
  }
}

// ---------------------------------------------------------------------------
// Permission row tile
// ---------------------------------------------------------------------------
class _PermissionRow extends StatelessWidget {
  final _PermissionInfo info;
  final Color accentColor;
  final Color lighterColor;

  const _PermissionRow({
    required this.info,
    required this.accentColor,
    required this.lighterColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: info.isGranted
              ? accentColor.withValues(alpha: 0.06)
              : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: info.isGranted
                ? accentColor.withValues(alpha: 0.35)
                : AppTheme.borderColor,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // Icon badge
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: info.isGranted
                    ? accentColor.withValues(alpha: 0.12)
                    : lighterColor,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                info.icon,
                color: info.isGranted
                    ? accentColor
                    : accentColor.withValues(alpha: 0.6),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title,
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.description,
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Status icon — spacious circle with padding
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: info.isGranted
                  ? Container(
                      key: const ValueKey('granted'),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: accentColor,
                        size: 20,
                      ),
                    )
                  : Container(
                      key: const ValueKey('pending'),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 2,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
