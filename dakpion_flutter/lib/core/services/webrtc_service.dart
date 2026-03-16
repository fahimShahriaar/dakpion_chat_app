import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../constants/socket_events.dart';
import 'socket_service.dart';

final webRtcServiceProvider = Provider<WebRtcService>((ref) {
  return WebRtcService(ref.read(socketServiceProvider));
});

class WebRtcService {
  final SocketService _socket;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  final _remoteStreamController = StreamController<MediaStream?>.broadcast();
  Stream<MediaStream?> get onRemoteStream => _remoteStreamController.stream;

  final _localStreamController = StreamController<MediaStream?>.broadcast();
  Stream<MediaStream?> get onLocalStream => _localStreamController.stream;

  static const _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  static const _offerConstraints = {
    'mandatory': {'OfferToReceiveAudio': true, 'OfferToReceiveVideo': true},
    'optional': [],
  };

  WebRtcService(this._socket);

  // ─── Initiate Call ─────────────────────────────────────────
  Future<void> initiateCall({required String callId, required String receiverId, required bool isVideo}) async {
    await _createPeerConnection(isVideo);

    _socket.emit(SocketEvents.callInitiate, {'call_id': callId, 'receiver_id': receiverId, 'call_type': isVideo ? 'video' : 'audio'});
  }

  // ─── Create Offer ─────────────────────────────────────────
  Future<void> createOffer(String callId, String receiverId) async {
    final offer = await _peerConnection!.createOffer(_offerConstraints);
    await _peerConnection!.setLocalDescription(offer);

    _socket.emit(SocketEvents.callOffer, {'call_id': callId, 'receiver_id': receiverId, 'sdp': offer.sdp, 'type': offer.type});
  }

  // ─── Handle Offer ─────────────────────────────────────────
  Future<void> handleOffer({required String callId, required String callerId, required String sdp, required String type, required bool isVideo}) async {
    await _createPeerConnection(isVideo);
    await _peerConnection!.setRemoteDescription(RTCSessionDescription(sdp, type));

    final answer = await _peerConnection!.createAnswer(_offerConstraints);
    await _peerConnection!.setLocalDescription(answer);

    _socket.emit(SocketEvents.callAnswer, {'call_id': callId, 'caller_id': callerId, 'sdp': answer.sdp, 'type': answer.type});
  }

  // ─── Handle Answer ────────────────────────────────────────
  Future<void> handleAnswer(String sdp, String type) async {
    await _peerConnection?.setRemoteDescription(RTCSessionDescription(sdp, type));
  }

  // ─── Handle ICE Candidate ─────────────────────────────────
  Future<void> handleIceCandidate(Map<String, dynamic> candidate) async {
    await _peerConnection?.addCandidate(RTCIceCandidate(candidate['candidate'], candidate['sdpMid'], candidate['sdpMLineIndex']));
  }

  // ─── End Call ─────────────────────────────────────────────
  Future<void> endCall(String callId) async {
    _socket.emit(SocketEvents.callEnd, {'call_id': callId});
    await _cleanup();
  }

  // ─── Reject Call ──────────────────────────────────────────
  void rejectCall(String callId) {
    _socket.emit(SocketEvents.callReject, {'call_id': callId});
    _cleanup();
  }

  // ─── Media Controls ───────────────────────────────────────
  void toggleMicrophone(bool enabled) {
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = enabled;
    });
  }

  void toggleCamera(bool enabled) {
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = enabled;
    });
  }

  Future<void> switchCamera() async {
    final videoTrack = _localStream?.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      await Helper.switchCamera(videoTrack);
    }
  }

  void toggleSpeaker(bool enabled) {
    _localStream?.getAudioTracks().forEach((track) {
      // Platform-specific speaker toggle via Helper
    });
  }

  // ─── Internal ─────────────────────────────────────────────
  Future<void> _createPeerConnection(bool isVideo) async {
    _peerConnection = await createPeerConnection(_iceServers);

    // Get user media
    final mediaConstraints = {
      'audio': true,
      'video': isVideo ? {'facingMode': 'user', 'width': 1280, 'height': 720} : false,
    };

    _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
    _localStreamController.add(_localStream);

    // Add local tracks to peer connection
    _localStream!.getTracks().forEach((track) {
      _peerConnection!.addTrack(track, _localStream!);
    });

    // ICE candidates
    _peerConnection!.onIceCandidate = (candidate) {
      _socket.emit(SocketEvents.iceCandidate, {'candidate': candidate.candidate, 'sdpMid': candidate.sdpMid, 'sdpMLineIndex': candidate.sdpMLineIndex});
    };

    // Remote stream
    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        _remoteStreamController.add(_remoteStream);
      }
    };

    _peerConnection!.onIceConnectionState = (state) {
      debugPrint('ICE state: $state');
    };
  }

  Future<void> _cleanup() async {
    _localStream?.getTracks().forEach((track) => track.stop());
    _localStream?.dispose();
    _localStream = null;
    _localStreamController.add(null);

    _remoteStream?.dispose();
    _remoteStream = null;
    _remoteStreamController.add(null);

    await _peerConnection?.close();
    _peerConnection = null;
  }

  void dispose() {
    _cleanup();
    _remoteStreamController.close();
    _localStreamController.close();
  }
}
