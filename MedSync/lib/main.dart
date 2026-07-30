import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'providers/health_provider.dart';
import 'providers/auth_provider.dart' as local_auth;
import 'theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'widgets/session_timeout_wrapper.dart';
import 'core/app_navigator_key.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: "assets/env_config.json");
  } catch (_) {
    try {
      await dotenv.load(fileName: "env_config.env");
    } catch (_) {
      try {
        await dotenv.load(fileName: ".env");
      } catch (e) {
        debugPrint('Using default inline configuration fallback.');
      }
    }
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HealthProvider()),
        ChangeNotifierProvider(create: (_) => local_auth.AuthProvider()),
      ],
      child: const MedSyncApp(),
    ),
  );
}

class MedSyncApp extends StatelessWidget {
  const MedSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MedSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorKey: appNavigatorKey,
      builder: (context, child) {
        // Wraps the ENTIRE navigation stack globally
        return SessionTimeoutWrapper(child: child ?? const SizedBox.shrink());
      },
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/logo.png',
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'MedSync',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -1,
                      ),
                    ),
                    const Text(
                      'Smart Healthcare Digital Ecosystem',
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    const SizedBox(height: 20), // Added for spacing
                    const CircularProgressIndicator(), // Kept the indicator
                  ],
                ),
              ),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return const MainShell();
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
