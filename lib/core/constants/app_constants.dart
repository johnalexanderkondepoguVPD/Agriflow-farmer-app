class AppConstants {
  static const String appName = 'Sri Siva Sai Seeds';
  static const String appSubTitle = 'AGRIFlow Farmer App';
  static const String buildId = 'FARMER-FLUTTER-MIGRATION-001';
  static const String appVersion = '1.0.0';


  // API Config (FastAPI Backend)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://agriflow-backend-760e.onrender.com/api/v1/farmer',
  );
  static const String rootApiBaseUrl = String.fromEnvironment(
    'ROOT_API_BASE_URL',
    defaultValue: 'https://agriflow-backend-760e.onrender.com/api/v1',
  );

  // Local Storage Keys
  static const String keyLanguage = 'selected_language';
  static const String keyTheme = 'agriflow_theme';
  static const String keyUserSession = 'user_session';
  static const String keyOnboardingComplete = 'onboarding_complete';
}
