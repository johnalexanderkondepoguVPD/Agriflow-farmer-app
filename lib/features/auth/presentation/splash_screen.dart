import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/repositories/farmer_repository.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isChecking = true;
  final _repository = FarmerRepository();

  @override
  void initState() {
    super.initState();
    _evaluateStartupState();
  }

  Future<void> _evaluateStartupState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasCompletedOnboarding =
          prefs.getBool(AppConstants.keyOnboardingComplete) ?? false;

      if (!hasCompletedOnboarding) {
        // First-time launch: Show Farmer startup splash UI with Get Started button
        if (mounted) {
          setState(() {
            _isChecking = false;
          });
        }
        return;
      }

      // Check if authenticated FastAPI session is still valid with safe 5.0s timeout
      final hasValidSession = await _repository.restoreSession().timeout(
        const Duration(milliseconds: 5000),
        onTimeout: () => false,
      );

      if (hasValidSession) {
        if (mounted) {
          final pendingRoute = NotificationService().consumePendingRoute();
          context.go(pendingRoute ?? '/home');
        }
        return;
      }

      // User is logged out / unauthenticated:
      if (mounted) {
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        context.go('/login');
      }
    }
  }

  void _proceed(BuildContext context) {
    context.go('/language');
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      // Seamless native transition background
      return Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF15302A),
                Color(0xFF0F231E),
              ],
            ),
          ),
          child: Center(
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.50),
                    blurRadius: 36,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/image.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    'assets/images/logo.jpeg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _proceed(context),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF15302A),
                Color(0xFF0F231E),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // 170px Circular Logo Container (Matches FarmerSplash.jsx lines 26-42)
                  Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.50),
                          blurRadius: 36,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/image.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Image.asset(
                          'assets/images/logo.jpeg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Brand Display Title (Fraunces serif 32px, bold, letterSpacing -0.5)
                  Text(
                    context.tr('brandName'),
                    style: GoogleFonts.fraunces(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Subtitle (Manrope 14px, 700, uppercase, letterSpacing 3, #7BC79A)
                  Text(
                    context.tr('brandSub').toUpperCase(),
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                      color: const Color(0xFF7BC79A),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),

                  // Splash Tagline (Manrope 16px, 500, rgba(255,255,255,0.82), maxWidth 290)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 290),
                    child: Text(
                      context.tr('splashTag'),
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.82),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 38),

                  // Get Started Button (#F2A63A amber, height 54, radius 28, maxWidth 290)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 290),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF2A63A).withValues(alpha: 0.35),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () => _proceed(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF2A63A),
                            foregroundColor: const Color(0xFF2D1F0A),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                          ),
                          child: Text(
                            context.tr('getStarted'),
                            style: GoogleFonts.manrope(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF2D1F0A),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Tap hint (12px, 600, uppercase, rgba(255,255,255,0.45), letterSpacing 1.5)
                  Text(
                    context.tr('tapHint').toUpperCase(),
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.45),
                      letterSpacing: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
