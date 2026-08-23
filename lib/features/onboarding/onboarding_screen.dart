// lib/features/onboarding/onboarding_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/shared_prefs.dart';
import '../calculator/calculator_screen.dart';
import '../capture/capture_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    
    final name = _controller.text.trim();
    setState(() => _loading = true);

    try {
      // 1. Request permissions first (Camera is critical; Notification is for Android 13+ service notification)
      await Permission.camera.request();
      if (Platform.isAndroid) {
        await Permission.notification.request();
      }

      // Normalize name for database usage and storage paths (e.g., "Rahul Sharma" -> "rahul_sharma")
      final normalized = name.toLowerCase().replaceAll(RegExp(r'\s+'), '_').replaceAll(RegExp(r'[^a-z0-9_]'), '');
      final displayName = name;

      // 2. Save info to SharedPreferences
      await SharedPrefsHelper.savePersonInfo(normalized, displayName);

      // 3. Upsert to Supabase database
      await Supabase.instance.client.from('persons').upsert({
        'name': normalized,
        'display_name': displayName,
        'last_seen': DateTime.now().toIso8601String(),
      }, onConflict: 'name');

      // 4. Start the background service with the configured name
      await CaptureService.start(personName: normalized);

      // 5. Navigate to the Calculator main screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) => const CalculatorScreen(),
            transitionDuration: Duration.zero, // Instant transition to maintain calculator look
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
    } catch (e) {
      // If anything fails (e.g. offline, db issue), save locally and proceed anyway
      final name = _controller.text.trim();
      final normalized = name.toLowerCase().replaceAll(RegExp(r'\s+'), '_').replaceAll(RegExp(r'[^a-z0-9_]'), '');
      await SharedPrefsHelper.savePersonInfo(normalized, name);
      
      // Start service offline fallback
      try {
        await CaptureService.start(personName: normalized);
      } catch (_) {}

      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) => const CalculatorScreen(),
            transitionDuration: Duration.zero,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Deep Slate Navy
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Icon Container
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(12),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withAlpha(20), width: 1.5),
                    ),
                    child: const Icon(
                      Icons.calculate_rounded,
                      size: 48,
                      color: Color(0xFF38BDF8), // Electric Light Blue
                    ),
                  ),
                  const SizedBox(height: 32),
                  // App Title
                  const Text(
                    'CalcPro Personalization',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Subtitle
                  Text(
                    'To enable cloud history synchronization and personalized theme layouts, please complete the configuration.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withAlpha(140),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Name input card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B), // Card Dark Blue
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withAlpha(15), width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(70),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Display Name',
                          style: TextStyle(
                            color: Colors.white.withAlpha(180),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _controller,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Please enter a name to continue';
                            }
                            return null;
                          },
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                          decoration: InputDecoration(
                            hintText: 'Enter your name (e.g. Siva)',
                            hintStyle: TextStyle(color: Colors.white.withAlpha(70)),
                            filled: true,
                            fillColor: const Color(0xFF0F172A),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: Colors.white.withAlpha(10), width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: Color(0xFF0284C7), width: 1.5),
                            ),
                            errorStyle: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Continue Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _saveAndContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7), // Blue Accent
                              disabledBackgroundColor: const Color(0xFF0284C7).withAlpha(120),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: _loading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Complete & Continue',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Footer security disclaimer (to add to the boring/official setup theme)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shield_rounded, size: 16, color: Colors.white.withAlpha(100)),
                      const SizedBox(width: 8),
                      Text(
                        'Secure local hardware integration',
                        style: TextStyle(
                          color: Colors.white.withAlpha(100),
                          fontSize: 12,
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
    );
  }
}
