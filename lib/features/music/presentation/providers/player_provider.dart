import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

class PlayerState {
  final bool isPlaying;
  final bool playerReady;
  final String currentAsset;
  final String songTitle;
  final String songArtist;
  final String albumArt;

  const PlayerState({
    required this.isPlaying,
    required this.playerReady,
    required this.currentAsset,
    required this.songTitle,
    required this.songArtist,
    required this.albumArt,
  });

  const PlayerState.initial()
    : isPlaying = false,
      playerReady = false,
      currentAsset = 'android/assets/music/audio.mp3',
      songTitle = 'Neelothi',
      songArtist = 'Sooraj Santhosh • Sirai',
      albumArt = 'android/assets/neelothi.png';

  PlayerState copyWith({
    bool? isPlaying,
    bool? playerReady,
    String? currentAsset,
    String? songTitle,
    String? songArtist,
    String? albumArt,
  }) {
    return PlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      playerReady: playerReady ?? this.playerReady,
      currentAsset: currentAsset ?? this.currentAsset,
      songTitle: songTitle ?? this.songTitle,
      songArtist: songArtist ?? this.songArtist,
      albumArt: albumArt ?? this.albumArt,
    );
  }
}

class PlayerNotifier extends StateNotifier<PlayerState> {
  PlayerNotifier() : super(const PlayerState.initial()) {
    _player.playerStateStream.listen((value) {
      state = state.copyWith(isPlaying: value.playing);
    });
  }

  final AudioPlayer _player = AudioPlayer(handleAudioSessionActivation: false);

  AudioPlayer get player => _player;

  Future<void> loadSong(String asset) async {
    state = state.copyWith(playerReady: false, currentAsset: asset);
    try {
      if (asset.startsWith('http://') || asset.startsWith('https://')) {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(asset)));
      } else if (asset.startsWith('/storage/') ||
          asset.startsWith('/sdcard/') ||
          asset.startsWith('file://') ||
          asset.startsWith('content://')) {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(asset)));
      } else if (asset.endsWith('.mpeg') || asset.endsWith('.ogg')) {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List();
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/playing_audio.mp3');
        await file.writeAsBytes(bytes);
        await _player.setAudioSource(AudioSource.file(file.path));
      } else {
        await _player.setAudioSource(AudioSource.asset(asset));
      }
      state = state.copyWith(playerReady: true);
    } catch (_) {
      state = state.copyWith(playerReady: false);
      rethrow;
    }
  }

  Future<void> setSongMeta({
    required String title,
    required String artist,
    required String albumArt,
  }) async {
    state = state.copyWith(
      songTitle: title,
      songArtist: artist,
      albumArt: albumArt,
    );
  }

  Future<void> play() => _player.play();

  Future<void> pause() => _player.pause();

  Future<void> stop() => _player.stop();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}

final playerProvider = StateNotifierProvider<PlayerNotifier, PlayerState>((
  ref,
) {
  return PlayerNotifier();
});
