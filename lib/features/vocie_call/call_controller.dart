import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'call_service.dart';

const String agoraAppId = '4121d161d54345f3be81c4cef2e4ec58';

enum CallStatus { idle, calling, ringing, active, ended }

class CallState {
  final CallStatus status;
  final bool isMuted;
  final bool isSpeakerOn;
  final String callDuration;
  final bool isMinimized;
  final bool remoteUserJoined;
  final String currentCallId;
  final String currentChannelName;
  final String currentCallerId;
  final String currentReceiverId;
  final String callerName;
  final String callerBeatrhyzId;

  const CallState({
    this.status = CallStatus.idle,
    this.isMuted = false,
    this.isSpeakerOn = false,
    this.callDuration = '00:00',
    this.isMinimized = false,
    this.remoteUserJoined = false,
    this.currentCallId = '',
    this.currentChannelName = '',
    this.currentCallerId = '',
    this.currentReceiverId = '',
    this.callerName = '',
    this.callerBeatrhyzId = '',
  });

  CallState copyWith({
    CallStatus? status,
    bool? isMuted,
    bool? isSpeakerOn,
    String? callDuration,
    bool? isMinimized,
    bool? remoteUserJoined,
    String? currentCallId,
    String? currentChannelName,
    String? currentCallerId,
    String? currentReceiverId,
    String? callerName,
    String? callerBeatrhyzId,
  }) {
    return CallState(
      status: status ?? this.status,
      isMuted: isMuted ?? this.isMuted,
      isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
      callDuration: callDuration ?? this.callDuration,
      isMinimized: isMinimized ?? this.isMinimized,
      remoteUserJoined: remoteUserJoined ?? this.remoteUserJoined,
      currentCallId: currentCallId ?? this.currentCallId,
      currentChannelName: currentChannelName ?? this.currentChannelName,
      currentCallerId: currentCallerId ?? this.currentCallerId,
      currentReceiverId: currentReceiverId ?? this.currentReceiverId,
      callerName: callerName ?? this.callerName,
      callerBeatrhyzId: callerBeatrhyzId ?? this.callerBeatrhyzId,
    );
  }
}

class CallNotifier extends StateNotifier<CallState> {
  CallNotifier() : super(const CallState());

  RtcEngine? _engine;
  Timer? _durationTimer;
  int _seconds = 0;

  Future<void> initAgora() async {
    if (_engine != null) return; // ✅ Guard — multiple init pannatha

    _engine = createAgoraRtcEngine();
    await _engine!.initialize(RtcEngineContext(appId: agoraAppId));

    await _engine!.setAudioProfile(
      profile: AudioProfileType.audioProfileMusicHighQuality,
      scenario: AudioScenarioType.audioScenarioChatroom,
    );

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          state = state.copyWith(status: CallStatus.active);
          _startTimer();
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          state = state.copyWith(remoteUserJoined: true);
        },
        onUserOffline: (connection, remoteUid, reason) {
          endCall();
        },
      ),
    );
  }

  Future<void> _requestPermission() async {
    await Permission.microphone.request();
  }

  Future<void> _joinChannel(
      String channelName, String token, int uid) async {
    await _requestPermission();
    await _engine!.joinChannel(
      token: token,
      channelId: channelName,
      uid: uid,
      options: const ChannelMediaOptions(
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );
  }

  Future<void> startCall({
    required String callerId,
    required String receiverId,
    required String callerName,
    required String callerBeatrhyzId,
  }) async {
    await initAgora();
    state = state.copyWith(
      status: CallStatus.calling,
      currentCallerId: callerId,
      currentReceiverId: receiverId,
      callerName: callerName,
      callerBeatrhyzId: callerBeatrhyzId,
    );

    final data = await CallService.initiateCall(
      callerId: callerId,
      receiverId: receiverId,
      callerName: callerName,
      callerBeatrhyzId: callerBeatrhyzId,
    );

    state = state.copyWith(
      currentCallId: data['callId'],
      currentChannelName: data['channelName'],
    );

    await _joinChannel(data['channelName'], data['token'], 1); // caller uid=1
  }

  Future<void> acceptCall({
    required String callId,
    required String channelName,
    required String callerId,
    required String callerName,
    required String callerBeatrhyzId,
  }) async {
    await initAgora();
    state = state.copyWith(
      currentCallId: callId,
      currentChannelName: channelName,
      currentCallerId: callerId,
      callerName: callerName,
      callerBeatrhyzId: callerBeatrhyzId,
    );

    final data = await CallService.acceptCall(
      callId: callId,
      channelName: channelName,
      callerId: callerId,
    );

    await _joinChannel(data['channelName'], data['token'], 2); // receiver uid=2
  }

  void toggleMute() {
    final muted = !state.isMuted;
    state = state.copyWith(isMuted: muted);
    _engine?.muteLocalAudioStream(muted);
  }

  void toggleSpeaker() {
    final speaker = !state.isSpeakerOn;
    state = state.copyWith(isSpeakerOn: speaker);
    _engine?.setEnableSpeakerphone(speaker);
  }

  void minimizeCall() => state = state.copyWith(isMinimized: true);
  void expandCall() => state = state.copyWith(isMinimized: false);

  Future<void> endCall() async {
    await CallService.endCall(
      callerId: state.currentCallerId,
      receiverId: state.currentReceiverId,
    );
    await _engine?.leaveChannel();
    await _engine?.release();
    _engine = null; // ✅ Reset — next call ku fresh init
    _durationTimer?.cancel();
    _seconds = 0;
    state = const CallState();
  }

  void _startTimer() {
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds++;
      final m = (_seconds ~/ 60).toString().padLeft(2, '0');
      final s = (_seconds % 60).toString().padLeft(2, '0');
      state = state.copyWith(callDuration: '$m:$s');
    });
  }

  @override
  void dispose() {
    _engine?.release();
    _durationTimer?.cancel();
    super.dispose();
  }
}

final callProvider = StateNotifierProvider<CallNotifier, CallState>(
  (ref) => CallNotifier(),
);