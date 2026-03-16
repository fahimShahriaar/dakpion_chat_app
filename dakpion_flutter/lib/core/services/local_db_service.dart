import 'package:hive_flutter/hive_flutter.dart';

import '../constants/app_constants.dart';

class LocalDbService {
  LocalDbService._();

  static late Box _conversationsBox;
  static late Box _messagesBox;
  static late Box _usersBox;
  static late Box _settingsBox;

  static Future<void> init() async {
    _conversationsBox = await Hive.openBox(AppConstants.conversationsBox);
    _messagesBox = await Hive.openBox(AppConstants.messagesBox);
    _usersBox = await Hive.openBox(AppConstants.usersBox);
    _settingsBox = await Hive.openBox(AppConstants.settingsBox);
  }

  // ─── Conversations ──────────────────────────────────────
  static Box get conversations => _conversationsBox;

  static Future<void> saveConversation(String id, Map<String, dynamic> data) async {
    await _conversationsBox.put(id, data);
  }

  static Map<String, dynamic>? getConversation(String id) {
    final raw = _conversationsBox.get(id);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw);
  }

  static List<Map<String, dynamic>> getAllConversations() {
    return _conversationsBox.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  // ─── Messages ────────────────────────────────────────────
  static Box get messages => _messagesBox;

  static Future<void> saveMessage(String id, Map<String, dynamic> data) async {
    await _messagesBox.put(id, data);
  }

  static Future<void> saveMessages(String conversationId, List<Map<String, dynamic>> msgs) async {
    for (final msg in msgs) {
      await _messagesBox.put(msg['_id'], msg);
    }
  }

  static List<Map<String, dynamic>> getMessagesForConversation(String conversationId) {
    return _messagesBox.values.where((e) => e['conversation'] == conversationId).map((e) => Map<String, dynamic>.from(e)).toList()..sort((a, b) {
      final aTime = DateTime.tryParse(a['createdAt'] ?? '') ?? DateTime(2000);
      final bTime = DateTime.tryParse(b['createdAt'] ?? '') ?? DateTime(2000);
      return aTime.compareTo(bTime);
    });
  }

  // ─── Users ───────────────────────────────────────────────
  static Box get users => _usersBox;

  static Future<void> saveUser(String id, Map<String, dynamic> data) async {
    await _usersBox.put(id, data);
  }

  static Map<String, dynamic>? getUser(String id) {
    final raw = _usersBox.get(id);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw);
  }

  // ─── Settings ────────────────────────────────────────────
  static Box get settings => _settingsBox;

  // ─── Clear ───────────────────────────────────────────────
  static Future<void> clearAll() async {
    await _conversationsBox.clear();
    await _messagesBox.clear();
    await _usersBox.clear();
  }
}
