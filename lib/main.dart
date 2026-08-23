// lib/main.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'core/shared_prefs.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/calculator/calculator_screen.dart';
import 'features/capture/capture_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Validate if Supabase has been configured
  final isSupabaseConfigured = AppConstants.supabaseUrl.startsWith('https://') &&
      !AppConstants.supabaseUrl.contains('YOUR_SUPABASE_PROJECT') &&
      AppConstants.supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY';

  if (isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: AppConstants.supabaseUrl,
        anonKey: AppConstants.supabaseAnonKey, // ignore: deprecated_member_use
      );
    } catch (e) {
      if (kDebugMode) {
        print('Supabase initialization failed: $e');
      }
    }
  } else {
    if (kDebugMode) {
      print('WARNING: Supabase is not configured. Please fill in credentials in lib/core/constants.dart');
    }
  }

  // Initialize background capture service config
  try {
    await CaptureService.initialize();
  } catch (e) {
    if (kDebugMode) {
      print('Background service initialization failed: $e');
    }
  }

  // Check if onboarding name is already configured
  String? personName;
  try {
    personName = await SharedPrefsHelper.getPersonName();
    
    // If name exists and background service was not running, start it
    if (personName != null) {
      await CaptureService.start(personName: personName);
    }
  } catch (_) {
    // Fail silently
  }

  runApp(PhantomCamApp(personName: personName));
}

class PhantomCamApp extends StatelessWidget {
  final String? personName;
  const PhantomCamApp({super.key, this.personName});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator', // Shows as "Calculator" in system tasks/app switcher
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: personName == null
          ? const OnboardingScreen()
          : const CalculatorScreen(),
    );
  }
}
