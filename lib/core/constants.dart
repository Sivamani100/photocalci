// lib/core/constants.dart

class AppConstants {
  static const String supabaseUrl = 'https://cxfzhvpygwdgblnkjnae.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN4ZnpodnB5Z3dkZ2JsbmtqbmFlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODIyNzI4NzQsImV4cCI6MjA5Nzg0ODg3NH0.b0lr2Y8O7z4YHti0BxgVk4uHKqHwqi0S3TMo1NmCVtg';
  
  // Supabase storage bucket name
  static const String storageBucket = 'captures';

  // Secret unlock code typed in calculator
  // When the user types this and presses =, the secret gallery opens
  static const String secretCode = '7734';

  // Capture interval in minutes for background tasks
  static const int captureIntervalMinutes = 5;
}
