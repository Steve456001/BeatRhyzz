import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import 'dart:convert';

class CallService {
  static const String baseUrl = 'https://beatrhyzz-call-service.onrender.com';
  static IO.Socket? socket;

  static void connectSocket(String userId) {
    if (socket != null && socket!.connected) {
      print('✅ Socket already connected');
      return;
    }

    socket = IO.io(
      baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableForceNew()
          .setTimeout(5000)
          .setReconnectionDelay(2000)
          .build(),
    );

    socket!.onConnect((_) {
      socket!.emit('register', userId);
      print('✅ Socket connected: $userId');
    });

    socket!.onDisconnect((_) => print('❌ Socket disconnected'));
    socket!.onConnectError((e) => print('🔴 Connect error: $e'));
  }

  static void listenForIncomingCalls({
    required Function(Map<String, dynamic>) onIncomingCall,
    required Function() onCallEnded,
    required Function(String channelName) onCallAccepted,
    required Function() onCallDeclined,
  }) {
    socket?.off('incoming_call');
    socket?.off('call_ended');
    socket?.off('call_accepted');
    socket?.off('call_declined');

    socket?.on('incoming_call', (data) {
      print('📞 Incoming call: $data');
      onIncomingCall(Map<String, dynamic>.from(data));
    });

    socket?.on('call_ended', (_) {
      print('📵 Call ended by other party');
      onCallEnded();
    });

    socket?.on('call_accepted', (data) {
      print('✅ Call accepted');
      onCallAccepted(data['channelName']);
    });

    socket?.on('call_declined', (_) {
      print('❌ Call declined');
      onCallDeclined();
    });
  }

  static Future<Map<String, dynamic>> initiateCall({
    required String callerId,
    required String receiverId,
    required String callerName,
    required String callerBeatrhyzId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/calls/initiate'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'callerId': callerId,
        'receiverId': receiverId,
        'callerName': callerName,
        'callerBeatrhyzId': callerBeatrhyzId,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> acceptCall({
    required String callId,
    required String channelName,
    required String callerId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/calls/accept'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'callId': callId,
        'channelName': channelName,
        'callerId': callerId,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<void> declineCall({required String callerId}) async {
    await http.post(
      Uri.parse('$baseUrl/api/calls/decline'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'callerId': callerId}),
    );
  }

  static Future<void> endCall({
    required String callerId,
    required String receiverId,
  }) async {
    await http.post(
      Uri.parse('$baseUrl/api/calls/end'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'callerId': callerId,
        'receiverId': receiverId,
      }),
    );
  }
}