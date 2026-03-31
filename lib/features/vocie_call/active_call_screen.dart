import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'call_controller.dart';

class ActiveCallScreen extends ConsumerWidget {
  const ActiveCallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'BeatRhyz Voice',
                    style: TextStyle(
                      color: Color(0xFFA78BFA),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    call.callDuration,
                    style: const TextStyle(
                      color: Color(0xFFA78BFA),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Avatar
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF7C3AED), width: 2),
              ),
              child: const CircleAvatar(
                backgroundColor: Color(0xFF3C3489),
                child: Text(
                  'S',
                  style: TextStyle(
                    fontSize: 42,
                    color: Color(0xFFDDD6FE),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              call.callerName.isEmpty ? 'Connecting...' : call.callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              call.callerBeatrhyzId,
              style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 13),
            ),
            const SizedBox(height: 8),

            // Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                call.status == CallStatus.active
                    ? (call.remoteUserJoined ? 'Connected' : 'Waiting...')
                    : 'Calling...',
                style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 12),
              ),
            ),

            const Spacer(),

            // Controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ControlBtn(
                    icon: call.isSpeakerOn
                        ? Icons.volume_up_rounded
                        : Icons.volume_down_rounded,
                    label: 'Speaker',
                    active: call.isSpeakerOn,
                    onTap: () =>
                        ref.read(callProvider.notifier).toggleSpeaker(),
                  ),
                  _ControlBtn(
                    icon: call.isMuted
                        ? Icons.mic_off_rounded
                        : Icons.mic_rounded,
                    label: call.isMuted ? 'Unmute' : 'Mute',
                    active: call.isMuted,
                    onTap: () => ref.read(callProvider.notifier).toggleMute(),
                  ),
                  _ControlBtn(
                    icon: Icons.remove_rounded,
                    label: 'Minimize',
                    active: false,
                    onTap: () {
                      ref.read(callProvider.notifier).minimizeCall();
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // End call
            GestureDetector(
              onTap: () async {
                await ref.read(callProvider.notifier).endCall();
                if (context.mounted) Navigator.pop(context);
              },
              child: Container(
                width: 70,
                height: 70,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFDC2626),
                ),
                child: const Icon(
                  Icons.call_end_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ControlBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ControlBtn({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? const Color(0xFF4C1D95) : const Color(0xFF2C2C2E),
            ),
            child: Icon(
              icon,
              color: active ? const Color(0xFFDDD6FE) : Colors.grey,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFFA78BFA) : Colors.grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
