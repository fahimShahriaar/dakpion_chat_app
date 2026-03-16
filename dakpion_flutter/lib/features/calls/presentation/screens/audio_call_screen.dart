import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/avatar_widget.dart';
import '../../domain/call_state.dart';
import '../providers/call_provider.dart';

class AudioCallScreen extends ConsumerWidget {
  const AudioCallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callProvider);
    if (call == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            AvatarWidget(imageUrl: call.peerAvatar, name: call.peerName, size: 120),
            const SizedBox(height: 24),
            Text(
              call.peerName,
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(_statusText(call), style: TextStyle(color: Colors.grey[400], fontSize: 16)),
            const Spacer(),
            // Controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _controlButton(icon: call.isMuted ? Icons.mic_off : Icons.mic, label: call.isMuted ? 'Unmute' : 'Mute', isActive: call.isMuted, onTap: () => ref.read(callProvider.notifier).toggleMute()),
                  _controlButton(icon: call.isSpeakerOn ? Icons.volume_up : Icons.volume_down, label: 'Speaker', isActive: call.isSpeakerOn, onTap: () => ref.read(callProvider.notifier).toggleSpeaker()),
                  _controlButton(icon: Icons.call_end, label: 'End', color: AppColors.error, onTap: () => ref.read(callProvider.notifier).endCall()),
                ],
              ),
            ),
            const SizedBox(height: 48),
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

  Widget _controlButton({required IconData icon, required String label, Color? color, bool isActive = false, required VoidCallback onTap}) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
            radius: 28,
            backgroundColor: color ?? (isActive ? Colors.white24 : Colors.white12),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
