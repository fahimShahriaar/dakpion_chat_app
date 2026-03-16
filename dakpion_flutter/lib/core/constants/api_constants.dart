class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'http://localhost:3000';
  static const String apiPrefix = '/api/v1';

  // Auth
  static const String register = '$apiPrefix/auth/register';
  static const String login = '$apiPrefix/auth/login';
  static const String refreshToken = '$apiPrefix/auth/refresh-token';
  static const String logout = '$apiPrefix/auth/logout';
  static const String logoutAll = '$apiPrefix/auth/logout-all';
  static const String verifyEmail = '$apiPrefix/auth/verify-email';
  static const String forgotPassword = '$apiPrefix/auth/forgot-password';
  static const String resetPassword = '$apiPrefix/auth/reset-password';

  // Users
  static const String usersMe = '$apiPrefix/users/me';
  static const String usersMePassword = '$apiPrefix/users/me/password';
  static const String usersMeDevices = '$apiPrefix/users/me/devices';
  static const String usersSearch = '$apiPrefix/users/search';
  static const String users = '$apiPrefix/users';
  static String userById(String id) => '$apiPrefix/users/$id';
  static String blockUser(String id) => '$apiPrefix/users/$id/block';

  // Conversations
  static const String conversations = '$apiPrefix/conversations';
  static const String conversationsPrivate = '$apiPrefix/conversations/private';
  static String conversationById(String id) => '$apiPrefix/conversations/$id';
  static String muteConversation(String id) => '$apiPrefix/conversations/$id/mute';

  // Messages
  static String messages(String convId) => '$apiPrefix/conversations/$convId/messages';
  static String messageById(String convId, String msgId) => '$apiPrefix/conversations/$convId/messages/$msgId';
  static String markRead(String convId) => '$apiPrefix/conversations/$convId/messages/read';
  static String messageReactions(String convId, String msgId) => '$apiPrefix/conversations/$convId/messages/$msgId/reactions';
  static String pinMessage(String convId, String msgId) => '$apiPrefix/conversations/$convId/messages/$msgId/pin';
  static String conversationMedia(String convId) => '$apiPrefix/conversations/$convId/messages/media';

  // Groups
  static const String groups = '$apiPrefix/groups';
  static const String myGroups = '$apiPrefix/groups/my';
  static String groupById(String id) => '$apiPrefix/groups/$id';
  static String groupMembers(String id) => '$apiPrefix/groups/$id/members';
  static String removeGroupMember(String gId, String uId) => '$apiPrefix/groups/$gId/members/$uId';
  static String leaveGroup(String id) => '$apiPrefix/groups/$id/leave';
  static String promoteMember(String gId, String uId) => '$apiPrefix/groups/$gId/members/$uId/promote';
  static String demoteMember(String gId, String uId) => '$apiPrefix/groups/$gId/members/$uId/demote';

  // Media
  static const String mediaUploadUrl = '$apiPrefix/media/upload-url';
  static const String mediaChunkUpload = '$apiPrefix/media/chunk-upload';
  static String mediaConfirm(String id) => '$apiPrefix/media/$id/confirm';
  static String mediaDownload(String id) => '$apiPrefix/media/$id/download';
  static String mediaDelete(String id) => '$apiPrefix/media/$id';
  static String mediaByConversation(String convId) => '$apiPrefix/media/conversation/$convId';

  // Notifications
  static const String notifications = '$apiPrefix/notifications';
  static const String notificationsUnread = '$apiPrefix/notifications/unread-count';
  static const String notificationsReadAll = '$apiPrefix/notifications/read-all';
  static String notificationRead(String id) => '$apiPrefix/notifications/$id/read';

  // Search
  static const String search = '$apiPrefix/search';
  static String searchConversation(String convId) => '$apiPrefix/search/conversations/$convId';

  // Admin
  static const String adminReports = '$apiPrefix/admin/reports';
  static const String adminUsers = '$apiPrefix/admin/users';
  static const String adminDashboard = '$apiPrefix/admin/dashboard';
  static String adminBanUser(String id) => '$apiPrefix/admin/users/$id/ban';
  static String adminUnbanUser(String id) => '$apiPrefix/admin/users/$id/unban';

  // Health
  static const String health = '/health';
  static const String ready = '/health/ready';
}
