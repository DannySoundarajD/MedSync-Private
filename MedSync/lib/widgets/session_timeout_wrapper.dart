import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../core/app_navigator_key.dart';

/// HIPAA §164.312(a)(2)(iii) — Automatic Logoff
/// Wraps the entire app (placed in MaterialApp.builder) and logs out
/// clinical staff after inactivity. The session timer ONLY runs while a
/// user is logged in. The 1-minute warning is a centered overlay dialog.
class SessionTimeoutWrapper extends StatefulWidget {
  final Widget child;
  const SessionTimeoutWrapper({super.key, required this.child});

  @override
  State<SessionTimeoutWrapper> createState() => _SessionTimeoutWrapperState();
}

class _SessionTimeoutWrapperState extends State<SessionTimeoutWrapper>
    with WidgetsBindingObserver {
  Timer? _sessionTimer;
  Timer? _warningTimer;
  bool _warningDialogOpen = false;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Fires every time auth state changes (login / logout).
    final user = Provider.of<local_auth.AuthProvider>(
      context,
      listen: true,
    ).currentUser;
    if (user != null) {
      _startTimers();
    } else {
      _cancelTimers();
      _safeDismissWarning();
    }
  }

  @override
  void dispose() {
    _cancelTimers();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final user = Provider.of<local_auth.AuthProvider>(
        context,
        listen: false,
      ).currentUser;
      if (user != null) _startTimers();
    }
  }

  // ── Timer management ───────────────────────────────────────────────────────

  void _cancelTimers() {
    _sessionTimer?.cancel();
    _warningTimer?.cancel();
    _sessionTimer = null;
    _warningTimer = null;
  }

  /// Called on every user interaction AND when login state changes to logged-in.
  void _startTimers() {
    _cancelTimers();

    final user = Provider.of<local_auth.AuthProvider>(
      context,
      listen: false,
    ).currentUser;
    if (user == null) return; // Safety guard

    final isClinical =
        (user.role.name == 'hospital' || user.role.name == 'doctor');

    // 2 min for clinical (testing), 60 min for others.
    final timeout = isClinical
        ? const Duration(minutes: 10)
        : const Duration(minutes: 60);

    // Warn at the 1-minute-remaining mark.
    final warningDelay = timeout - const Duration(minutes: 1);
    if (!warningDelay.isNegative) {
      _warningTimer = Timer(warningDelay, _showWarning);
    }
    _sessionTimer = Timer(timeout, _logout);
  }

  // ── Warning overlay ────────────────────────────────────────────────────────

  void _showWarning() {
    // Guard: only show if logged in.
    final navContext = appNavigatorKey.currentContext;
    if (navContext == null) return;

    final user = Provider.of<local_auth.AuthProvider>(
      navContext,
      listen: false,
    ).currentUser;
    if (user == null) return;
    if (_warningDialogOpen) return;

    _warningDialogOpen = true;

    // Use appNavigatorKey so the dialog is pushed through the real Navigator,
    // not the builder-level context which sits ABOVE the Navigator.
    showDialog<void>(
      context: navContext,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      routeSettings: const RouteSettings(name: '_sessionWarning'),
      builder: (_) => _SessionWarningOverlay(
        onStayLoggedIn: () {
          _warningDialogOpen = false;
          appNavigatorKey.currentState?.pop();
          _startTimers();
        },
        onLogout: () {
          _warningDialogOpen = false;
          appNavigatorKey.currentState?.pop();
          _logout();
        },
      ),
    ).then((_) => _warningDialogOpen = false);
  }

  void _safeDismissWarning() {
    if (!_warningDialogOpen) return;
    _warningDialogOpen = false;
    // Safely pop only the dialog if it happens to be open
    appNavigatorKey.currentState?.popUntil((route) {
      if (route.settings.name == '_sessionWarning') {
        return false; // Pop this route
      }
      return true; // Keep other routes and stop popping
    });
  }

  // ── Logout ─────────────────────────────────────────────────────────────────

  void _logout() async {
    final navContext = appNavigatorKey.currentContext;
    if (navContext == null) return;

    final authProvider = Provider.of<local_auth.AuthProvider>(
      navContext,
      listen: false,
    );
    if (authProvider.currentUser == null) return; // Already logged out

    // 1. Cancel timers immediately so no further triggers happen
    _cancelTimers();

    // 2. Perform the signout. This triggers main.dart's StreamBuilder to rebuild
    //    the home route into LoginScreen natively.
    await authProvider.signOut();

    // 3. Clear all pushed routes and dialogs to expose the home route (LoginScreen).
    //    We CANNOT use pushAndRemoveUntil here because it destroys the StreamBuilder
    //    which lives at the root route!
    appNavigatorKey.currentState?.popUntil((route) => route.isFirst);

    // 4. Reset warning flag locally
    _warningDialogOpen = false;

    // 5. Show snackbar on the root route
    final scaffoldCtx = appNavigatorKey.currentContext;
    if (scaffoldCtx != null && scaffoldCtx.mounted) {
      ScaffoldMessenger.of(scaffoldCtx).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00695C),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: const Row(
            children: [
              Icon(Icons.lock_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Session expired — signed out for security.',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        final user = Provider.of<local_auth.AuthProvider>(
          context,
          listen: false,
        ).currentUser;
        if (user != null) _startTimers();
      },
      onPointerMove: (_) {
        final user = Provider.of<local_auth.AuthProvider>(
          context,
          listen: false,
        ).currentUser;
        if (user != null) _startTimers();
      },
      child: widget.child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Centered overlay shown 1 minute before session expiry
// ─────────────────────────────────────────────────────────────────────────────
class _SessionWarningOverlay extends StatefulWidget {
  final VoidCallback onStayLoggedIn;
  final VoidCallback onLogout;

  const _SessionWarningOverlay({
    required this.onStayLoggedIn,
    required this.onLogout,
  });

  @override
  State<_SessionWarningOverlay> createState() => _SessionWarningOverlayState();
}

class _SessionWarningOverlayState extends State<_SessionWarningOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  int _secondsLeft = 60;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    _countdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_secondsLeft / 60.0).clamp(0.0, 1.0);
    final urgentColor = _secondsLeft <= 15
        ? Colors.redAccent
        : const Color(0xFFFFA726);

    return PopScope(
      canPop: false,
      child: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1F2E),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: urgentColor.withValues(alpha: 0.55),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: urgentColor.withValues(alpha: 0.22),
                    blurRadius: 36,
                    spreadRadius: 6,
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 22),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Countdown ring + icon
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 76,
                          height: 76,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 5,
                            backgroundColor: Colors.white12,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              urgentColor,
                            ),
                          ),
                        ),
                        Icon(Icons.timer_rounded, color: urgentColor, size: 34),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Title
                    const Text(
                      'Session Expiring Soon',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Live countdown sentence
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white60,
                          height: 1.55,
                        ),
                        children: [
                          const TextSpan(
                            text: 'You will be automatically signed out in ',
                          ),
                          TextSpan(
                            text:
                                '$_secondsLeft second${_secondsLeft == 1 ? '' : 's'}',
                            style: TextStyle(
                              color: urgentColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const TextSpan(text: '\ndue to inactivity.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'HIPAA §164.312(a)(2)(iii) — Automatic Logoff',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white24,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: widget.onLogout,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white54,
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            child: const Text('Sign Out'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: widget.onStayLoggedIn,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: urgentColor,
                              foregroundColor: Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Stay Logged In',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
