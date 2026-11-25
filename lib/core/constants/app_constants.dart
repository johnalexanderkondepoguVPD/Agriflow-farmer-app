class AppConstants {
  static const String appName = 'Sri Siva Sai Seeds';
  static const String appSubTitle = 'AGRIFlow Farmer App';
  static const String buildId = 'FARMER-FLUTTER-MIGRATION-001';
  static const String appVersion = '1.0.0';


  // API Config (FastAPI Backend)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://agriflow-backend-t8o4.onrender.com/api/v1/farmer',
  );

  // Local Storage Keys
  static const String keyLanguage = 'selected_language';
  static const String keyUserSession = 'user_session';
  static const String keyOnboardingComplete = 'onboarding_complete';
}
