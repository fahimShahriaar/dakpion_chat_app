/// WebSocket event names matching the backend SocketHandlers.js
class SocketEvents {
  SocketEvents._();

  // ─── Client → Server ────────────────────────────────────
  static const String messageSend = 'message:send';
  static const String messageDelivered = 'message:delivered';
  static const String messageRead = 'message:read';
  static const String messageEdit = 'message:edit';
  static const String messageDelete = 'message:delete';
  static const String messageReact = 'message:react';

  static const String typingStart = 'typing:start';
  static const String typingStop = 'typing:stop';

  static const String presenceGet = 'presence:get';
  static const String presenceAway = 'presence:away';

  static const String conversationJoin = 'conversation:join';
  static const String conversationLeave = 'conversation:leave';

  static const String heartbeat = 'heartbeat';

  // ─── Server → Client ────────────────────────────────────
  static const String messageNew = 'message:new';
  static const String messageStatus = 'message:status';
  static const String messageEdited = 'message:edited';
  static const String messageDeleted = 'message:deleted';
  static const String messageReaction = 'message:reaction';

  static const String typingUpdate = 'typing:update';
  static const String presenceUpdate = 'presence:update';
  static const String messagesPending = 'messages:pending';

  static const String error = 'error';

  // ─── Call Signaling ──────────────────────────────────────
  static const String callInitiate = 'call:initiate';
  static const String callOffer = 'call:offer';
  static const String callAnswer = 'call:answer';
  static const String iceCandidate = 'call:ice-candidate';
  static const String callReject = 'call:reject';
  static const String callEnd = 'call:end';
  static const String callIncoming = 'call:incoming';
}
