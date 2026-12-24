import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/screens/login_screen.dart';
import 'package:oops/screens/main_shell.dart';
import 'package:oops/screens/lock_screen.dart';
import 'package:oops/services/notification_service.dart';

// 1. Removed themeNotifier as we are sticking to light mode for now

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  bool firebaseInitialized = false;
  String errorMsg = "";

  try {
    // 2. Initialize Firebase and Notifications
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    firebaseInitialized = true;
    
    final notify = NotificationService();
    await notify.init();
    await notify.scheduleDailyReminder(); 
    
    print("DEBUG: Firebase & Notifications Initialized ✅");
  } catch (e) {
    print("DEBUG: Initialization failed: $e");
    errorMsg = e.toString();
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(OopsApp(isFirebaseReady: firebaseInitialized, error: errorMsg));
}

class OopsApp extends StatelessWidget {
  final bool isFirebaseReady;
  final String error;

  const OopsApp({super.key, required this.isFirebaseReady, this.error = ""});

  @override
  Widget build(BuildContext context) {
    // Show error screen if initialization fails
    if (!isFirebaseReady) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("⚠️ Setup Error", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 20),
                  const Text("Verify your internet or Firebase config."),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // 3. REMOVED ValueListenableBuilder and darkTheme block
    return MaterialApp(
      title: 'Kakeibo',
      themeMode: ThemeMode.light, // Locked to Light Mode
      debugShowCheckedModeBanner: false,
      
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        textTheme: GoogleFonts.spaceGroteskTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.lime),
      ),
      
      home: LockScreen(
        child: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            final user = snapshot.data;
            return user == null ? const LoginScreen() : MainShell(key: ValueKey(user.uid));
          },
        ),
      ),
    );
  }
}