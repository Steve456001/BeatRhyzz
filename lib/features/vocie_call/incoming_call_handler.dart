import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'call_controller.dart';
import 'call_service.dart';
import 'active_call_screen.dart';

class IncomingCallHandler {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static void listen(WidgetRef ref) {
    CallService.listenForIncomingCalls(
      onIncomingCall: (data) async {
        await FlutterCallkitIncoming.showCallkitIncoming(
          CallKitParams(
            id: data['callId'],
            nameCaller: data['callerName'] ?? 'Unknown',
            handle: data['callerBeatrhyzId'] ?? '',
            type: 0,
            duration: 30000,
            textAccept: 'Accept',
            textDecline: 'Decline',
            android: const AndroidParams(
              isCustomNotification: true,
              backgroundColor: '#1c1c1e',
              actionColor: '#7c3aed',
            ),
            ios: const IOSParams(
              iconName: 'CallKitLogo',
              handleType: 'generic',
              supportsVideo: false,
            ),
          ),
        );

        FlutterCallkitIncoming.onEvent.listen((event) async {
          if (event == null) return;

          if (event.event == Event.actionCallAccept) {
            await ref.read(callProvider.notifier).acceptCall(
                  callId: data['callId'],
                  channelName: data['channelName'],
                  callerId: data['callerId'],
                  callerName: data['callerName'] ?? '',
                  callerBeatrhyzId: data['callerBeatrhyzId'] ?? '',
                );

            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => const ActiveCallScreen(),
              ),
            );
          } else if (event.event == Event.actionCallDecline) {
            await CallService.declineCall(callerId: data['callerId']);
          }
        });
      },

      onCallEnded: () {
        ref.read(callProvider.notifier).endCall();
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      },

      onCallAccepted: (channelName) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => const ActiveCallScreen(),
          ),
        );
      },

      onCallDeclined: () {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      },
    );
  }
}