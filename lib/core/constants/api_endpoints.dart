/// API эндпоинты сервера MVP (согласно OpenAPI 3.1.1)
class ApiEndpoints {
  // Base URLs (настроятся из config)
  static String httpBase = '';
  static String wsBase = '';
  
  // Core
  static const String root = '/';
  
  // Auth & Security
  static const String register = '/register';
  static const String login = '/login';
  static const String publicKey = '/public_key';
  static const String encryptionPublicKey = '/encryption_public_key';
  
  // E2E Keys
  static const String e2ePublicKey = '/e2e/public_key';
  static const String e2eSecretKey = '/e2e/secret_key';
  
  // User Profile
  static const String profile = '/profile';
  static const String userStatus = '/statuses';
  
  // Contacts & Subscriptions
  static const String contacts = '/contacts';
  static const String subscriptionRequests = '/subscription_requests';
  static const String subscribe = '/subscribe';
  static const String confirmSubscribe = '/confirm_subscribe';
  
  // Chats
  static const String createChat = '/chats/create';
  static const String setChatPublic = '/chats/set_public';
  static const String setSlowMode = '/chats/set_slow_mode';
  static const String chatByInvite = '/chats/by_invite';
  
  // Chat Members
  static const String addChatMember = '/chats/members/add';
  static const String removeChatMember = '/chats/members/remove';
  static const String setChatMemberRole = '/chats/members/role';
  
  // Messages
  static const String sendMessage = '/messages/send';
  static const String dmHistory = '/messages/history/dm';
  static const String chatHistory = '/messages/history/chat';
  static const String legacyHistory = '/history';
  
  // Message Management
  static const String editMessage = '/messages/edit';
  static const String deleteMessage = '/messages/delete';
  static const String pinMessage = '/messages/pin';
  static const String reactMessage = '/messages/react';
  
  // Invites
  static const String createInvite = '/invites/create';
  static const String joinByInvite = '/invites/join';
  
  // Avatars
  static const String uploadAvatar = '/avatar/upload';
  static const String deleteAvatar = '/avatar';
  static const String getAvatar = '/avatar';
  
  // WebRTC
  static const String iceServers = '/ice_servers';
  
  // Push Notifications
  static const String registerPush = '/register_push';
  static const String vapidPublicKey = '/vapid_public_key';
  
  // CSRF
  static const String csrfToken = '/csrf_token';
  
  // Sessions
  static const String sessions = '/sessions/';
  static const String revokeAllSessions = '/sessions/revoke_all';
  
  // Devices
  static const String registerDevice = '/devices/register';
  static const String refreshDevice = '/devices/refresh';
  static const String revokeDevice = '/devices/revoke';
  static const String authorizeDevice = '/devices/authorize';
  
  // Scheduler
  static const String scheduleMessage = '/schedule/message';
  
  // Debug (только в dev режиме)
  static const String debugUsers = '/debug/users';
  static const String debugConnections = '/debug/connections';
  
  // Helpers
  static String dmHistoryWithTarget(String targetId) => '/messages/history/dm/$targetId';
  static String chatHistoryWithId(int chatId) => '/messages/history/chat/$chatId';
  static String legacyHistoryWithTarget(String targetId) => '/history/$targetId';
  static String chatByInviteCode(String code) => '/chats/by_invite/$code';
  static String avatarForUser(String userId) => '/avatar/$userId';
}
