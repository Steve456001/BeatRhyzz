import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatrhyz/utils/gradient_palette.dart';

class QueueState {
  final List<Map<String, String>> queue;
  final List<GradientEntry> queueGrads;
  final int queueIndex;

  const QueueState({
    required this.queue,
    required this.queueGrads,
    required this.queueIndex,
  });

  const QueueState.initial()
    : queue = const [],
      queueGrads = const [],
      queueIndex = 0;

  QueueState copyWith({
    List<Map<String, String>>? queue,
    List<GradientEntry>? queueGrads,
    int? queueIndex,
  }) {
    return QueueState(
      queue: queue ?? this.queue,
      queueGrads: queueGrads ?? this.queueGrads,
      queueIndex: queueIndex ?? this.queueIndex,
    );
  }

  bool get hasNext => queueIndex < queue.length - 1;
  bool get hasPrev => queueIndex > 0;

  SongItem? get currentSong {
    if (queue.isEmpty || queueIndex < 0 || queueIndex >= queue.length) {
      return null;
    }
    final map = queue[queueIndex];
    return SongItem(
      title: map['title'] ?? '',
      artist: map['artist'] ?? '',
      audioAsset: map['audioAsset'] ?? '',
      albumArt: map['albumArt'] ?? '',
    );
  }

  GradientEntry? get currentGradient {
    if (queueGrads.isEmpty ||
        queueIndex < 0 ||
        queueIndex >= queueGrads.length) {
      return null;
    }
    return queueGrads[queueIndex];
  }
}

class QueueNotifier extends StateNotifier<QueueState> {
  QueueNotifier() : super(const QueueState.initial());

  void setQueue(
    List<Map<String, String>> songs,
    List<GradientEntry> grads,
    int startIndex,
  ) {
    final safeIndex = songs.isEmpty ? 0 : startIndex.clamp(0, songs.length - 1);
    state = state.copyWith(
      queue: List<Map<String, String>>.from(songs),
      queueGrads: List<GradientEntry>.from(grads),
      queueIndex: safeIndex,
    );
  }

  void pushAfterCurrent(Map<String, String> song, GradientEntry grad) {
    final currentQueue = List<Map<String, String>>.from(state.queue);
    final currentGrads = List<GradientEntry>.from(state.queueGrads);
    final existingIdx = currentQueue.indexWhere(
      (s) => s['audioAsset'] == song['audioAsset'],
    );

    if (existingIdx >= 0) {
      state = state.copyWith(queueIndex: existingIdx);
      return;
    }

    final insertAt = (state.queueIndex + 1).clamp(0, currentQueue.length);
    currentQueue.insert(insertAt, song);
    currentGrads.insert(insertAt, grad);
    state = state.copyWith(
      queue: currentQueue,
      queueGrads: currentGrads,
      queueIndex: insertAt,
    );
  }

  void playNext() {
    if (!state.hasNext) return;
    state = state.copyWith(queueIndex: state.queueIndex + 1);
  }

  void playPrev() {
    if (!state.hasPrev) return;
    state = state.copyWith(queueIndex: state.queueIndex - 1);
  }
}

final queueProvider = StateNotifierProvider<QueueNotifier, QueueState>((ref) {
  return QueueNotifier();
});
