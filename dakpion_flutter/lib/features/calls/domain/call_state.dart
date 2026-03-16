enum CallStatus { idle, initiating, ringing, incoming, connecting, connected, reconnecting, ended, failed }

enum CallType { audio, video }

class CallInfo {
  final String callId;
  final String peerId;
  final String peerName;
  final String? peerAvatar;
  final CallType callType;
  final CallStatus status;
  final DateTime startedAt;
  final Duration duration;
  final bool isMuted;
  final bool isCameraOff;
  final bool isSpeakerOn;

  const CallInfo({required this.callId, required this.peerId, required this.peerName, this.peerAvatar, required this.callType, this.status = CallStatus.idle, required this.startedAt, this.duration = Duration.zero, this.isMuted = false, this.isCameraOff = false, this.isSpeakerOn = false});

  CallInfo copyWith({CallStatus? status, Duration? duration, bool? isMuted, bool? isCameraOff, bool? isSpeakerOn}) {
    return CallInfo(
      callId: callId,
      peerId: peerId,
      peerName: peerName,
      peerAvatar: peerAvatar,
      callType: callType,
      status: status ?? this.status,
      startedAt: startedAt,
      duration: duration ?? this.duration,
      isMuted: isMuted ?? this.isMuted,
      isCameraOff: isCameraOff ?? this.isCameraOff,
      isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
    );
  }
}
