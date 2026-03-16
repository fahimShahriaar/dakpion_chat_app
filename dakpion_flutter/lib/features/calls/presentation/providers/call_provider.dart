import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/socket_events.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/services/webrtc_service.dart';
import '../../domain/call_state.dart';

final callProvider = StateNotifierProvider<CallNotifier, CallInfo?>((ref) {
  return CallNotifier(ref);
});

/// Provides the local media stream for rendering in RTCVideoView.
final localStreamProvider = StreamProvider<MediaStream?>((ref) {
  return ref.read(webRtcServiceProvider).onLocalStream;
});

/// Provides the remote media stream for rendering in RTCVideoView.
final remoteStreamProvider = StreamProvider<MediaStream?>((ref) {
  return ref.read(webRtcServiceProvider).onRemoteStream;
});

class CallNotifier extends StateNotifier<CallInfo?> {
  final Ref _ref;
  final List<StreamSubscription> _subs = [];
  Timer? _durationTimer;
  Timer? _timeoutTimer;

  CallNotifier(this._ref) : super(null) {
    _listenToSocket();
  }

  void _listenToSocket() {
    final socket = _ref.read(socketServiceProvider);

    // Incoming call
    _subs.add(
      socket.on(SocketEvents.callIncoming).listen((data) {
        if (state != null) {
          // Already in a call, reject
          _ref.read(webRtcServiceProvider).rejectCall(data['call_id']);
          return;
        }
        state = CallInfo(callId: data['call_id'], peerId: data['caller_id'] ?? data['user_id'] ?? '', peerName: data['caller_name'] ?? 'Unknown', peerAvatar: data['caller_avatar'], callType: data['call_type'] == 'video' ? CallType.video : CallType.audio, status: CallStatus.incoming, startedAt: DateTime.now());
      }),
    );

    // Offer received (answerer side)
    _subs.add(
      socket.on(SocketEvents.callOffer).listen((data) async {
        if (state == null) return;
        state = state!.copyWith(status: CallStatus.connecting);
        await _ref.read(webRtcServiceProvider).handleOffer(callId: data['call_id'], callerId: data['caller_id'] ?? state!.peerId, sdp: data['sdp'], type: data['type'], isVideo: state!.callType == CallType.video);
      }),
    );

    // Answer received (caller side)
    _subs.add(
      socket.on(SocketEvents.callAnswer).listen((data) async {
        await _ref.read(webRtcServiceProvider).handleAnswer(data['sdp'], data['type']);
        state = state?.copyWith(status: CallStatus.connected);
        _startDurationTimer();
      }),
    );

    // ICE candidate
    _subs.add(
      socket.on(SocketEvents.iceCandidate).listen((data) async {
        await _ref.read(webRtcServiceProvider).handleIceCandidate(data);
      }),
    );

    // Call rejected
    _subs.add(
      socket.on(SocketEvents.callReject).listen((_) {
        state = state?.copyWith(status: CallStatus.ended);
        _cleanup();
      }),
    );

    // Call ended
    _subs.add(
      socket.on(SocketEvents.callEnd).listen((_) {
        state = state?.copyWith(status: CallStatus.ended);
        _cleanup();
      }),
    );
  }

  /// Initiate an outgoing call.
  Future<void> startCall({required String peerId, required String peerName, String? peerAvatar, required CallType callType}) async {
    final callId = const Uuid().v4();
    state = CallInfo(callId: callId, peerId: peerId, peerName: peerName, peerAvatar: peerAvatar, callType: callType, status: CallStatus.initiating, startedAt: DateTime.now());

    final webrtc = _ref.read(webRtcServiceProvider);
    await webrtc.initiateCall(callId: callId, receiverId: peerId, isVideo: callType == CallType.video);

    state = state!.copyWith(status: CallStatus.ringing);

    // Create offer
    await webrtc.createOffer(callId, peerId);

    // Timeout
    _timeoutTimer = Timer(Duration(seconds: AppConstants.callTimeoutSeconds), () {
      if (state?.status == CallStatus.ringing) {
        endCall();
      }
    });
  }

  /// Accept an incoming call.
  Future<void> acceptCall() async {
    if (state == null || state!.status != CallStatus.incoming) return;
    state = state!.copyWith(status: CallStatus.connecting);
    // The offer handler will handle the WebRTC setup
    _startDurationTimer();
  }

  /// Reject an incoming call.
  void rejectCall() {
    if (state == null) return;
    _ref.read(webRtcServiceProvider).rejectCall(state!.callId);
    _cleanup();
  }

  /// End the current call.
  Future<void> endCall() async {
    if (state == null) return;
    await _ref.read(webRtcServiceProvider).endCall(state!.callId);
    _cleanup();
  }

  /// Toggle microphone.
  void toggleMute() {
    if (state == null) return;
    final newMuted = !state!.isMuted;
    _ref.read(webRtcServiceProvider).toggleMicrophone(!newMuted);
    state = state!.copyWith(isMuted: newMuted);
  }

  /// Toggle camera (video calls).
  void toggleCamera() {
    if (state == null) return;
    final newOff = !state!.isCameraOff;
    _ref.read(webRtcServiceProvider).toggleCamera(!newOff);
    state = state!.copyWith(isCameraOff: newOff);
  }

  /// Toggle speaker.
  void toggleSpeaker() {
    if (state == null) return;
    final newSpeaker = !state!.isSpeakerOn;
    _ref.read(webRtcServiceProvider).toggleSpeaker(newSpeaker);
    state = state!.copyWith(isSpeakerOn: newSpeaker);
  }

  /// Switch front/back camera.
  Future<void> switchCamera() async {
    await _ref.read(webRtcServiceProvider).switchCamera();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    final start = DateTime.now();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state != null) {
        state = state!.copyWith(duration: DateTime.now().difference(start));
      }
    });
  }

  void _cleanup() {
    _durationTimer?.cancel();
    _timeoutTimer?.cancel();
    // Delay clearing state so UI can show "ended" briefly
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) state = null;
    });
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _durationTimer?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }
}
