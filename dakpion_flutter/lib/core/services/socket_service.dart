import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../constants/api_constants.dart';
import '../constants/app_constants.dart';
import '../constants/socket_events.dart';
import 'secure_storage_service.dart';

final socketServiceProvider = Provider<SocketService>((ref) {
  return SocketService(ref);
});

class SocketService {
  final Ref _ref;
  io.Socket? _socket;

  Timer? _heartbeatTimer;

  final _eventControllers = <String, StreamController<dynamic>>{};

  SocketService(this._ref);

  io.Socket? get socket => _socket;
  bool get isConnected => _socket?.connected ?? false;

  /// Connect to the WebSocket server with the current access token.
  Future<void> connect() async {
    if (_socket?.connected == true) return;

    final storage = _ref.read(secureStorageProvider);
    final token = await storage.getAccessToken();
    if (token == null) return;

    final deviceId = await storage.getDeviceId() ?? 'flutter-device';

    _socket = io.io(
      ApiConstants.baseUrl,
      io.OptionBuilder().setTransports(['websocket', 'polling']).setAuth({'token': token}).setQuery({'deviceId': deviceId}).enableAutoConnect().enableReconnection().setReconnectionDelay(AppConstants.reconnectionDelay).setReconnectionDelayMax(AppConstants.reconnectionDelayMax).build(),
    );

    _socket!.onConnect((_) {
      _startHeartbeat();
      _emit(SocketEvents.heartbeat); // notify immediately
    });

    _socket!.onDisconnect((_) {
      _stopHeartbeat();
    });

    _socket!.onConnectError((data) {
      _notifyListeners('connect_error', data);
    });

    // Register all server→client event forwarding
    for (final event in [
      SocketEvents.messageNew,
      SocketEvents.messageStatus,
      SocketEvents.messageEdited,
      SocketEvents.messageDeleted,
      SocketEvents.messageReaction,
      SocketEvents.typingUpdate,
      SocketEvents.presenceUpdate,
      SocketEvents.messagesPending,
      SocketEvents.error,
      SocketEvents.callIncoming,
      SocketEvents.callOffer,
      SocketEvents.callAnswer,
      SocketEvents.iceCandidate,
      SocketEvents.callReject,
      SocketEvents.callEnd,
    ]) {
      _socket!.on(event, (data) => _notifyListeners(event, data));
    }
  }

  /// Disconnect the socket.
  void disconnect() {
    _stopHeartbeat();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  /// Emit an event with optional data and acknowledgement callback.
  void emit(String event, [dynamic data, Function? ack]) {
    if (ack != null) {
      _socket?.emitWithAck(event, data, ack: ack);
    } else {
      _socket?.emit(event, data);
    }
  }

  void _emit(String event, [dynamic data]) {
    _socket?.emit(event, data);
  }

  /// Get a broadcast stream for a specific socket event.
  Stream<dynamic> on(String event) {
    _eventControllers.putIfAbsent(event, () => StreamController<dynamic>.broadcast());
    return _eventControllers[event]!.stream;
  }

  void _notifyListeners(String event, dynamic data) {
    _eventControllers[event]?.add(data);
  }

  void _startHeartbeat() {
    _stopHeartbeat();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: AppConstants.heartbeatInterval), (_) => _emit(SocketEvents.heartbeat));
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Reconnect with a fresh token (e.g. after token refresh).
  Future<void> reconnect() async {
    disconnect();
    await connect();
  }

  void dispose() {
    disconnect();
    for (final controller in _eventControllers.values) {
      controller.close();
    }
    _eventControllers.clear();
  }
}
