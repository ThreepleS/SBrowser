class AppConfig {
  AppConfig._();

  // Supabase
  static const supabaseUrl = 'YOUR_SUPABASE_URL';
  static const supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  // Gemini AI
  static const geminiApiKey = 'YOUR_GEMINI_API_KEY';

  // Google Translate
  static const googleTranslateApiKey = 'YOUR_GOOGLE_TRANSLATE_API_KEY';

  // Google Vision (OCR)
  static const googleVisionApiKey = 'YOUR_GOOGLE_VISION_API_KEY';

  // App
  static const appName = 'SBrowser';
  static const appVersion = '0.1.0';
  static const defaultHomepage = 'https://www.google.com';
  static const defaultSearchEngine = 'https://www.google.com/search?q=';
}
