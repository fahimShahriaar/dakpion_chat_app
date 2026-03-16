class AppConstants {
  AppConstants._();

  static const String appName = 'Dakpion Chat';

  // Storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String deviceIdKey = 'device_id';
  static const String themeKey = 'theme_mode';

  // Hive boxes
  static const String conversationsBox = 'conversations';
  static const String messagesBox = 'messages';
  static const String usersBox = 'users';
  static const String settingsBox = 'settings';

  // Pagination
  static const int defaultPageSize = 20;
  static const int messagePageSize = 50;

  // Timeouts
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;
  static const int sendTimeout = 30000;

  // WebSocket
  static const int heartbeatInterval = 30; // seconds
  static const int reconnectionDelay = 1000; // ms
  static const int reconnectionDelayMax = 30000; // ms

  // Media
  static const int maxImageSize = 10 * 1024 * 1024; // 10MB
  static const int maxVideoSize = 100 * 1024 * 1024; // 100MB
  static const int maxFileSize = 50 * 1024 * 1024; // 50MB

  // Typing
  static const int typingDebounceMs = 3000;
  static const int typingTimeoutMs = 10000;

  // Call
  static const int callTimeoutSeconds = 60;
}
