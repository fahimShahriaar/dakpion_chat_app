import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../shared/widgets/avatar_widget.dart';
import '../../domain/call_state.dart';
import '../providers/call_provider.dart';

class IncomingCallScreen extends ConsumerWidget {
  const IncomingCallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callProvider);
    if (call == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            AvatarWidget(imageUrl: call.peerAvatar, name: call.peerName, size: 120),
            const SizedBox(height: 24),
            Text(
              call.peerName,
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(call.callType == CallType.video ? 'Incoming Video Call...' : 'Incoming Audio Call...', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Reject
                  _callButton(icon: Icons.call_end, color: AppColors.error, label: 'Decline', onTap: () => ref.read(callProvider.notifier).rejectCall()),
                  // Accept
                  _callButton(icon: Icons.call, color: AppColors.online, label: 'Accept', onTap: () => ref.read(callProvider.notifier).acceptCall()),
                ],
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _callButton({required IconData icon, required Color color, required String label, required VoidCallback onTap}) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
            radius: 32,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      ],
    );
  }
}
