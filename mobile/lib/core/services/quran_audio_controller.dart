import 'dart:async';
import 'dart:convert';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../database/settings_store.dart';
import '../models/audio_models.dart';

class AneesiAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player;
  VoidCallback? onSessionStopped;
  StreamSubscription<PlaybackEvent>? _playbackEventSub;
  StreamSubscription<int?>? _indexSub;
  bool _isStopping = false;

  AneesiAudioHandler(this.player, {this.onSessionStopped}) {
    _playbackEventSub = player.playbackEventStream.listen((event) {
      if (_isStopping) return;
      playbackState.add(_transformEvent(event));
    });
    _indexSub = player.currentIndexStream.listen((idx) {
      if (_isStopping) return;
      final q = queue.value;
      if (idx != null && idx >= 0 && idx < q.length) {
        mediaItem.add(q[idx]);
      }
    });
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    if (player.processingState == ProcessingState.idle) {
      return PlaybackState(
        controls: const [],
        systemActions: const {},
        processingState: AudioProcessingState.idle,
        playing: false,
      );
    }
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.stop,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[player.processingState]!,
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: event.currentIndex,
    );
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() => player.seekToNext();

  @override
  Future<void> skipToPrevious() => player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) =>
      player.seek(Duration.zero, index: index);

  @override
  Future<void> stop() async {
    if (_isStopping) return;
    _isStopping = true;
    try {
      await player.stop();
      mediaItem.add(null);
      queue.add(const []);
      playbackState.add(
        PlaybackState(
          controls: const [],
          systemActions: const {},
          processingState: AudioProcessingState.idle,
          playing: false,
        ),
      );
      await super.stop();
      onSessionStopped?.call();
    } finally {
      _isStopping = false;
    }
  }

  @override
  Future<void> onTaskRemoved() async {
    await stop();
    await super.onTaskRemoved();
  }

  @override
  Future<void> onNotificationDeleted() async {
    await stop();
  }

  void disposeHandler() {
    _playbackEventSub?.cancel();
    _indexSub?.cancel();
  }
}

class QuranAudioController extends ChangeNotifier {
  QuranAudioController._();
  static final QuranAudioController instance = QuranAudioController._();

  final SettingsStore _store = SettingsStore.instance;
  late final AudioPlayer _player;
  AneesiAudioHandler? _handler;

  List<ReciterInfo> _reciters = [];
  ReciterInfo? _activeReciter;
  List<ReciterSurah> _queue = [];
  int _currentIndex = 0;

  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  LoopMode _loopMode = LoopMode.off;
  double _speed = 1.0;
  String? _activePlaylistName;

  // Sleep timer state
  Timer? _sleepTicker;
  Timer? _sessionSaveTimer;
  Duration? _sleepRemaining;
  bool _stopAfterCurrentSurah = false;
  bool _initialized = false;

  List<ReciterInfo> get reciters => _reciters;
  ReciterInfo? get activeReciter => _activeReciter;
  List<ReciterSurah> get queue => _queue;
  int get currentIndex => _currentIndex;
  ReciterSurah? get currentSurah =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  bool get hasActiveSession => currentSurah != null;
  bool get isPlaying => _isPlaying;
  Duration get position => _position;
  Duration get duration => _duration;
  LoopMode get loopMode => _loopMode;
  double get speed => _speed;
  String? get activePlaylistName => _activePlaylistName;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get stopAfterCurrentSurah => _stopAfterCurrentSurah;
  bool get hasSleepTimer =>
      _sleepRemaining != null || _stopAfterCurrentSurah;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _player = AudioPlayer(handleInterruptions: true);

    try {
      _handler = await AudioService.init(
        builder: () => AneesiAudioHandler(
          _player,
          onSessionStopped: () {
            _persistSession();
            _clearSessionState();
          },
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.zeroone.aneesi.audio',
          androidNotificationChannelName: 'تلاوة القرآن الكريم - أنيسي',
          androidResumeOnClick: false,
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (_) {
      // Fallback if running in widget tests or non-Android environment
    }

    await loadReciters();

    _player.playingStream.listen((playing) {
      _isPlaying = playing;
      if (!playing) {
        _persistSession();
      }
      notifyListeners();
    });

    _player.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });

    _player.currentIndexStream.listen((idx) async {
      if (idx == null) return;
      if (_stopAfterCurrentSurah && idx != _currentIndex) {
        _stopAfterCurrentSurah = false;
        await _player.pause();
        await _player.seek(Duration.zero, index: idx);
      }
      _currentIndex = idx;
      _persistSession();
      notifyListeners();
    });

    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed && _stopAfterCurrentSurah) {
        _stopAfterCurrentSurah = false;
        notifyListeners();
      }
    });

    _sessionSaveTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (_isPlaying) _persistSession();
      },
    );
  }

  Future<void> loadReciters() async {
    try {
      final raw = await rootBundle.loadString('assets/data/reciters.json');
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _reciters = list.map(ReciterInfo.fromJson).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> playQueue({
    required ReciterInfo reciter,
    required List<ReciterSurah> surahs,
    int startIndex = 0,
    Duration? initialPosition,
    String? playlistName,
  }) async {
    if (surahs.isEmpty) return;
    _activeReciter = reciter;
    _queue = List<ReciterSurah>.from(surahs);
    _currentIndex = startIndex.clamp(0, _queue.length - 1);
    _activePlaylistName = playlistName;

    final mediaItems = _queue.map((s) {
      return MediaItem(
        id: '${reciter.id}_${s.surahId}',
        album: reciter.nameAr,
        title: 'سورة ${s.nameAr} • ${s.nameEn}',
        artist: '${reciter.nameAr} • ${reciter.nameEn}',
        duration: Duration(seconds: s.durationSec),
      );
    }).toList();

    _handler?.queue.add(mediaItems);
    _handler?.mediaItem.add(mediaItems[_currentIndex]);

    final source = ConcatenatingAudioSource(
      children: [
        for (var i = 0; i < _queue.length; i++)
          AudioSource.asset(_queue[i].assetPath, tag: mediaItems[i]),
      ],
    );

    await _player.setAudioSource(
      source,
      initialIndex: _currentIndex,
      initialPosition: initialPosition ?? Duration.zero,
    );
    await _player.setLoopMode(_loopMode);
    await _player.setSpeed(_speed);
    await _player.setVolume(1.0);
    await _player.play();
    _persistSession();
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.setVolume(1.0);
      await _player.play();
    }
  }

  Future<void> seekTo(Duration pos) => _player.seek(pos);

  Future<void> skipNext() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    }
  }

  Future<void> skipPrevious() async {
    if (_position.inSeconds > 4) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
    }
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _player.seek(Duration.zero, index: index);
    if (!_player.playing) {
      await _player.play();
    }
  }

  Future<void> cycleRepeatMode() async {
    switch (_loopMode) {
      case LoopMode.off:
        _loopMode = LoopMode.all;
      case LoopMode.all:
        _loopMode = LoopMode.one;
      case LoopMode.one:
        _loopMode = LoopMode.off;
    }
    await _player.setLoopMode(_loopMode);
    notifyListeners();
  }

  Future<void> setSpeed(double nextSpeed) async {
    _speed = nextSpeed;
    await _player.setSpeed(nextSpeed);
    notifyListeners();
  }

  void startSleepTimer(Duration duration) {
    cancelSleepTimer();
    _sleepRemaining = duration;
    _stopAfterCurrentSurah = false;
    notifyListeners();

    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final rem = _sleepRemaining;
      if (rem == null) {
        timer.cancel();
        return;
      }
      if (rem.inSeconds <= 1) {
        timer.cancel();
        _sleepRemaining = null;
        notifyListeners();
        await _fadeOutAndPause();
      } else {
        _sleepRemaining = rem - const Duration(seconds: 1);
        notifyListeners();
      }
    });
  }

  void enableStopAfterCurrentSurah() {
    cancelSleepTimer();
    _stopAfterCurrentSurah = true;
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepRemaining = null;
    _stopAfterCurrentSurah = false;
    notifyListeners();
  }

  Future<void> _fadeOutAndPause() async {
    if (_player.playing) {
      for (final vol in [0.75, 0.5, 0.25, 0.08]) {
        await _player.setVolume(vol);
        await Future<void>.delayed(const Duration(milliseconds: 550));
      }
      await _player.pause();
    }
    await _player.setVolume(1.0);
    _persistSession();
    notifyListeners();
  }

  Future<void> stopAndClose() async {
    _persistSession();
    cancelSleepTimer();
    if (_handler != null) {
      await _handler!.stop();
    } else {
      await _player.stop();
    }
    _clearSessionState();
  }

  void _clearSessionState() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepRemaining = null;
    _stopAfterCurrentSurah = false;
    _activeReciter = null;
    _queue = [];
    _currentIndex = 0;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _activePlaylistName = null;
    notifyListeners();
  }

  void _persistSession() {
    final rec = _activeReciter;
    final cur = currentSurah;
    if (rec == null || cur == null) return;
    _store.setLastAudioSession(
      LastAudioSession(
        reciterId: rec.id,
        surahId: cur.surahId,
        positionMs: _position.inMilliseconds,
      ),
    );
  }

  @override
  void dispose() {
    _sleepTicker?.cancel();
    _sessionSaveTimer?.cancel();
    _handler?.disposeHandler();
    _player.dispose();
    super.dispose();
  }
}
