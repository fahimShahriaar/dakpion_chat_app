import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/call_state.dart';
import '../providers/call_provider.dart';

class VideoCallScreen extends ConsumerStatefulWidget {
  const VideoCallScreen({super.key});

  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();
  bool _controlsVisible = true;

  @override
  void initState() {
    super.initState();
    _initRenderers();
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final call = ref.watch(callProvider);
    if (call == null) return const SizedBox.shrink();

    // Listen to stream changes
    ref.listen(localStreamProvider, (_, next) {
      next.whenData((stream) {
        if (stream != null) _localRenderer.srcObject = stream;
      });
    });
    ref.listen(remoteStreamProvider, (_, next) {
      next.whenData((stream) {
        if (stream != null) _remoteRenderer.srcObject = stream;
      });
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        child: Stack(
          children: [
            // Remote video (full screen)
            Positioned.fill(
              child: call.status == CallStatus.connected
                  ? RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(color: Colors.white),
                          const SizedBox(height: 16),
                          Text(_statusText(call), style: const TextStyle(color: Colors.white, fontSize: 16)),
                        ],
                      ),
                    ),
            ),

            // Local video (picture-in-picture)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 110,
                  height: 160,
                  child: call.isCameraOff
                      ? Container(
                          color: Colors.grey[800],
                          child: const Center(child: Icon(Icons.videocam_off, color: Colors.white54, size: 30)),
                        )
                      : RTCVideoView(_localRenderer, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                ),
              ),
            ),

            // Top bar
            if (_controlsVisible)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, bottom: 8, left: 16, right: 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent]),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              call.peerName,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(_statusText(call), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Bottom controls
            if (_controlsVisible)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 16, top: 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black54, Colors.transparent]),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _controlButton(icon: call.isCameraOff ? Icons.videocam_off : Icons.videocam, isActive: call.isCameraOff, onTap: () => ref.read(callProvider.notifier).toggleCamera()),
                      _controlButton(icon: call.isMuted ? Icons.mic_off : Icons.mic, isActive: call.isMuted, onTap: () => ref.read(callProvider.notifier).toggleMute()),
                      _controlButton(icon: Icons.cameraswitch, onTap: () => ref.read(callProvider.notifier).switchCamera()),
                      _controlButton(icon: Icons.call_end, color: AppColors.error, onTap: () => ref.read(callProvider.notifier).endCall()),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _statusText(CallInfo call) {
    switch (call.status) {
      case CallStatus.ringing:
        return 'Ringing...';
      case CallStatus.connecting:
        return 'Connecting...';
      case CallStatus.connected:
        return AppDateUtils.formatCallDuration(call.duration);
      case CallStatus.ended:
        return 'Call ended';
      default:
        return '';
    }
  }

  Widget _controlButton({required IconData icon, Color? color, bool isActive = false, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: 26,
        backgroundColor: color ?? (isActive ? Colors.white30 : Colors.white12),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}
