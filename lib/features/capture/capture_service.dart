// lib/features/capture/capture_service.dart

import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:camera/camera.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';

class CaptureService {
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onServiceStart,
        autoStart: false,
        isForegroundMode: false, // Runs as standard background service as requested
        notificationChannelId: 'phantom',
        initialNotificationTitle: '',
        initialNotificationContent: '',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
  }

  static Future<void> start({required String personName}) async {
    final service = FlutterBackgroundService();
    // Start service first
    await service.startService();
    // Send configuration name via IPC event
    // Give service a small moment to boot up before invoking
    Future.delayed(const Duration(milliseconds: 500), () {
      service.invoke('setPersonName', {'name': personName});
    });
  }
}

// Entrypoint for the background isolate
@pragma('vm:entry-point')
void onServiceStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: AppConstants.supabaseUrl,
      anonKey: AppConstants.supabaseAnonKey, // ignore: deprecated_member_use
    );
  } catch (_) {
    // Fail silently if already initialized or network fails
  }

  String? personName;

  service.on('setPersonName').listen((data) {
    if (data != null && data['name'] != null) {
      personName = data['name'] as String;
    }
  });

  // Run periodic capture task
  Timer.periodic(
    const Duration(minutes: AppConstants.captureIntervalMinutes),
    (timer) async {
      try {
        // Fallback: read from SharedPreferences if IPC is late or missing
        if (personName == null) {
          final prefs = await SharedPreferences.getInstance();
          personName = prefs.getString('person_name');
        }

        if (personName != null) {
          await _captureAndUpload(personName!);
        }
      } catch (_) {
        // Fail silently
      }
    },
  );
}

Future<void> _captureAndUpload(String personName) async {
  try {
    // 1. Fetch cameras
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    final frontCam = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final backCam = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    // 2. Get next photo number
    final prefs = await SharedPreferences.getInstance();
    final key = 'photo_count_$personName';
    int count = (prefs.getInt(key) ?? 0) + 1;
    await prefs.setInt(key, count);

    // 3. Capture Front Camera
    await _takeAndUploadSingle(frontCam, personName, count, 'front');

    // 4. Capture Back Camera (if different from frontCam)
    if (frontCam.name != backCam.name) {
      // Pause to allow the native hardware to completely release the front camera session
      await Future.delayed(const Duration(milliseconds: 800));
      await _takeAndUploadSingle(backCam, personName, count, 'back');
    }
  } catch (_) {
    // Silently fail
  }
}

Future<void> _takeAndUploadSingle(
  CameraDescription camera,
  String personName,
  int count,
  String direction,
) async {
  CameraController? controller;
  File? file;
  try {
    controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await controller.initialize();

    // Allow sensor auto-exposure and focus a short moment to stabilize (prevents dark images)
    await Future.delayed(const Duration(milliseconds: 300));

    final xFile = await controller.takePicture();
    file = File(xFile.path);
    final Uint8List bytes = await file.readAsBytes();

    // Dispose controller immediately to free camera device locks
    await controller.dispose();
    controller = null;

    final fileName = '$personName${count}_$direction.jpg';
    final storagePath = 'captures/$personName/$fileName';

    // 5. Upload to Supabase Storage
    await Supabase.instance.client.storage
        .from(AppConstants.storageBucket)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
        );

    // 6. Record metadata in Database
    await Supabase.instance.client.from('captures').insert({
      'person_name': personName,
      'file_name': fileName,
      'storage_path': storagePath,
      'uploaded': true,
    });

    // 7. Update person's last_seen and photo count in DB
    await Supabase.instance.client.from('persons').update({
      'last_seen': DateTime.now().toIso8601String(),
      'photo_count': count,
    }).eq('name', personName);

  } catch (e) {
    // Silently fail
  } finally {
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {}
    }
    if (file != null && await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
  }
}
