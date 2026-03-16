import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/socket_events.dart';
import '../../../../core/services/socket_service.dart';

/// Tracks which users are online/offline/away.
final presenceProvider = StateNotifierProvider<PresenceNotifier, Map<String, PresenceInfo>>((ref) {
  return PresenceNotifier(ref);
});

class PresenceInfo {
  final String status; // online | offline | away
  final DateTime? lastSeen;

  const PresenceInfo({required this.status, this.lastSeen});
}

class PresenceNotifier extends StateNotifier<Map<String, PresenceInfo>> {
  final Ref _ref;
  StreamSubscription? _sub;

  PresenceNotifier(this._ref) : super({}) {
    _sub = _ref.read(socketServiceProvider).on(SocketEvents.presenceUpdate).listen((data) {
      if (data is Map) {
        final userId = data['user_id']?.toString();
        if (userId != null) {
          state = {...state, userId: PresenceInfo(status: data['status'] ?? 'offline', lastSeen: data['last_seen'] != null ? DateTime.tryParse(data['last_seen']) : null)};
        }
      }
    });
  }

  void queryPresence(List<String> userIds) {
    _ref.read(socketServiceProvider).emit(SocketEvents.presenceGet, {'user_ids': userIds}, (response) {
      if (response is Map && response['presence'] is Map) {
        final map = Map<String, dynamic>.from(response['presence']);
        final updated = Map<String, PresenceInfo>.from(state);
        for (final entry in map.entries) {
          final val = entry.value;
          updated[entry.key] = PresenceInfo(status: val is Map ? (val['status'] ?? 'offline') : 'offline', lastSeen: val is Map && val['last_seen'] != null ? DateTime.tryParse(val['last_seen']) : null);
        }
        state = updated;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
