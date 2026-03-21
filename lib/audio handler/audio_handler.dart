// import 'dart:io';
// import 'package:audio_service/audio_service.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:just_audio/just_audio.dart';
// import 'package:path_provider/path_provider.dart';

// // ── Global audio handler instance ──
// late AudioHandler audioHandler;

// // ── Initialize audio service — call once in main() ──
// Future<void> initAudioService() async {
//   audioHandler = await AudioService.init(
//     builder: () => BeatrhyzAudioHandler(),
//     config : const AudioServiceConfig(
//       androidNotificationChannelId  : 'com.example.beatrhyz.channel.audio',
//       androidNotificationChannelName: 'BeatRhyz Music',
//       // ── Rule: androidNotificationOngoing: true requires androidStopForegroundOnPause: true ──
//       androidNotificationOngoing    : true,
//       androidStopForegroundOnPause  : true,  // ← FIXED (was false — caused crash)
//       androidNotificationIcon       : 'mipmap/launcher_icon',
//     ),
//   );
// }

// // ── Custom audio handler — handles media button + notification controls ──
// class BeatrhyzAudioHandler extends BaseAudioHandler
//     with QueueHandler, SeekHandler {

//   final AudioPlayer _player = AudioPlayer();

//   BeatrhyzAudioHandler() {
//     // ── Forward player state → AudioService state ──
//     _player.playbackEventStream.map(_transformEvent).pipe(playbackState);

//     // ── When song completes, update media item to stopped ──
//     _player.processingStateStream.listen((state) {
//       if (state == ProcessingState.completed) {
//         stop();
//       }
//     });
//   }

//   // ── Load a song from asset path ──
//   Future<void> loadSong({
//     required String assetPath,
//     required String title,
//     required String artist,
//     required String artPath,
//   }) async {
//     // ── Update media item — shows in notification + lock screen ──
//     mediaItem.add(MediaItem(
//       id      : assetPath,
//       title   : title,
//       artist  : artist,
//       artUri  : Uri.parse('asset:///$artPath'),
//       duration: _player.duration,
//     ));

//     try {
//       if (assetPath.endsWith('.mpeg') || assetPath.endsWith('.ogg')) {
//         // ── .mpeg → copy to temp .mp3 ──
//         final data  = await rootBundle.load(assetPath);
//         final bytes = data.buffer.asUint8List();
//         final dir   = await getTemporaryDirectory();
//         final file  = File('${dir.path}/playing_audio.mp3');
//         await file.writeAsBytes(bytes);
//         await _player.setFilePath(file.path);
//       } else {
//         await _player.setAsset(assetPath);
//       }

//       // ── Update duration after load ──
//       mediaItem.add(MediaItem(
//         id      : assetPath,
//         title   : title,
//         artist  : artist,
//         artUri  : Uri.parse('asset:///$artPath'),
//         duration: _player.duration,
//       ));
//     } catch (e) {
//       debugPrint('❌ [AudioHandler] Load error: $e');
//     }
//   }

//   // ── Media controls ──
//   @override Future<void> play()             => _player.play();
//   @override Future<void> pause()            => _player.pause();
//   @override Future<void> stop()             => _player.stop();
//   @override Future<void> seek(Duration pos) => _player.seek(pos);

//   // ── Shuffle / Repeat ──
//   @override
//   Future<void> setShuffleMode(AudioServiceShuffleMode mode) async {
//     await _player.setShuffleModeEnabled(
//         mode == AudioServiceShuffleMode.all);
//   }

//   @override
//   Future<void> setRepeatMode(AudioServiceRepeatMode mode) async {
//     await _player.setLoopMode(
//       mode == AudioServiceRepeatMode.one  ? LoopMode.one  :
//       mode == AudioServiceRepeatMode.all  ? LoopMode.all  : LoopMode.off,
//     );
//   }

//   // ── Expose internal player for UI StreamBuilders ──
//   AudioPlayer get player => _player;

//   // ── Transform just_audio state → audio_service state ──
//   PlaybackState _transformEvent(PlaybackEvent event) {
//     return PlaybackState(
//       controls: [
//         MediaControl.skipToPrevious,
//         _player.playing ? MediaControl.pause : MediaControl.play,
//         MediaControl.skipToNext,
//       ],
//       systemActions: const {
//         MediaAction.seek,
//         MediaAction.seekForward,
//         MediaAction.seekBackward,
//       },
//       androidCompactActionIndices: const [0, 1, 2],
//       processingState: const {
//         ProcessingState.idle    : AudioProcessingState.idle,
//         ProcessingState.loading : AudioProcessingState.loading,
//         ProcessingState.buffering: AudioProcessingState.buffering,
//         ProcessingState.ready   : AudioProcessingState.ready,
//         ProcessingState.completed: AudioProcessingState.completed,
//       }[_player.processingState]!,
//       playing        : _player.playing,
//       updatePosition : _player.position,
//       bufferedPosition: _player.bufferedPosition,
//       speed          : _player.speed,
//       queueIndex     : event.currentIndex,
//     );
//   }
// }