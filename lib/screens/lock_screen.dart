import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/widgets/bordered_container.dart';

class LockScreen extends StatefulWidget {
  final Widget child;
  const LockScreen({super.key, required this.child});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticated = false;
  late AnimationController _bounceController;

  @override
  void initState() {
    super.initState();
    _authenticate();
    // Animation for the "Lock" icon
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    try {
      final bool result = await _localAuth.authenticate(
        localizedReason: 'Prove you are the owner of this money! 💸',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
      setState(() => _isAuthenticated = result);
    } catch (e) {
      setState(() => _isAuthenticated = true); // Fallback
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isAuthenticated) return widget.child;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Whimsical background doodles
          Positioned(top: 50, left: 30, child: Text('🚫', style: TextStyle(fontSize: 40, color: AppColors.black.withAlpha(30)))),
          Positioned(bottom: 100, right: 40, child: Text('👀', style: TextStyle(fontSize: 50, color: AppColors.black.withAlpha(30)))),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // BOUNCING ICON
                AnimatedBuilder(
                  animation: _bounceController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _bounceController.value * -20),
                      child: child,
                    );
                  },
                  child: BorderedContainer(
                    backgroundColor: AppColors.lime,
                    borderRadius: 30,
                    padding: const EdgeInsets.all(25),
                    child: const Text('🙈', style: TextStyle(fontSize: 60)),
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  'WHOA THERE!',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1),
                ),
                const SizedBox(height: 10),
                const Text(
                  "No peeking at the accounts\nwithout a fingerprint! 🕵️‍♂️",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppColors.grayText, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 50),
                
                // STYLISH UNLOCK BUTTON
                GestureDetector(
                  onTap: _authenticate,
                  child: BorderedContainer(
                    backgroundColor: AppColors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fingerprint, color: Colors.white, size: 28),
                        SizedBox(width: 15),
                        Text('UNLOCK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                      ],
                    ),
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