/// Optional Cloud Sync Backend API Endpoints နှင့် Local Storage Key များ။
class ApiEndpoints {
  ApiEndpoints._();

  // ထုတ်လုပ်ရေး (Production) တွင် TLS 1.3 HTTPS Domain ကို အသုံးပြုရန် (NFR-4.1)
  static const String defaultBaseUrl = 'https://api.beautyroutine.local';
  static const String localDevBaseUrl = 'http://10.0.2.2:8000';

  static const String health = '/api/v1/health';
  static const String routines = '/api/v1/routines';
  static const String templates = '/api/v1/routines/templates';
  static const String checkConflicts = '/api/v1/routines/check-conflicts';
  static const String products = '/api/v1/products';
  static const String logs = '/api/v1/logs';
  static const String sync = '/api/v1/sync';
}

/// SharedPreferences JSON Schema Version နှင့် Key အမည်များ (NFR-3.1, NFR-3.3)။
class StorageKeys {
  StorageKeys._();

  static const int currentSchemaVersion = 1;
  static const String schemaVersion = 'schema_version';
  static const String routines = 'routines_v1';
  static const String products = 'products_v1';
  static const String logYearsIndex = 'log_years_index_v1';
  static const String activeTimerState = 'active_timer_state_v1';
  static const String appSettings = 'app_settings_v1';
  static const String pinHash = 'security_pin_hash_v1';
  static const String aesKeyB64 = 'security_aes_key_v1';

  /// Log များကို နှစ်အလိုက် ခွဲသိမ်းရန် Key ထုတ်ပေးသည် (ဥပမာ - logs_2026)။
  static String logsForYear(int year) => 'logs_$year';
}
