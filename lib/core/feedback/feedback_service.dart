import 'dart:ui' show AppLifecycleState;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Centralized cozy sound effects, looping background music, and crisp
/// cross-platform haptics (uses native [Vibration] on Android/iOS so Samsung
/// devices always feel tactile feedback reliably).
class FeedbackService {
  FeedbackService();

  AudioPlayer? _sfxPlayer;
  AudioPlayer? _bgmPlayer;
  bool _bgmStarted = false;
  bool _bgmStarting = false;
  bool _bgmPausedByLifecycle = false;
  bool _disposed = false;

  static final AudioContext _sfxAudioContext = AudioContext(
    android: const AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  static final AudioContext _bgmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  bool soundEnabled = true;
  bool musicEnabled = true;
  bool hapticsEnabled = true;
  double sfxVolume = 0.72;
  double musicVolume = 0.24;

  static const List<double> _pentatonicRates = <double>[
    1.0,
    1.122, // +2 semitones
    1.260, // +4 semitones
    1.498, // +7 semitones
    1.682, // +9 semitones
    2.0, // octave
  ];

  static double _petBasePitch(String skinId) => switch (skinId) {
    'ginger_cat' => 1.04,
    'corgi' => 0.92,
    'bunny' => 1.1,
    'capybara' => 0.88,
    'fox' => 1.06,
    'panda' => 0.95,
    'owl' => 1.0,
    _ => 1.0,
  };

  void syncSettings({
    required bool soundEnabled,
    required bool musicEnabled,
    required bool hapticsEnabled,
    double? sfxVolume,
    double? musicVolume,
  }) {
    this.soundEnabled = soundEnabled;
    this.hapticsEnabled = hapticsEnabled;
    if (sfxVolume != null) this.sfxVolume = sfxVolume.clamp(0.0, 1.0);
    final nextMusicVol =
        musicVolume != null ? musicVolume.clamp(0.0, 1.0) : this.musicVolume;
    final musicVolChanged = (nextMusicVol - this.musicVolume).abs() > 0.005;
    this.musicVolume = nextMusicVol;
    final musicChanged = this.musicEnabled != musicEnabled;
    this.musicEnabled = musicEnabled;

    if (musicChanged) {
      if (musicEnabled) {
        ensureMusicPlaying();
      } else {
        _stopMusic();
      }
    } else if (musicVolChanged && _bgmStarted) {
      _bgmPlayer?.setVolume(this.musicVolume * 0.65).catchError((_) {});
    }
  }

  /// Starts looping background music once (safe to call on first user tap).
  Future<void> ensureMusicPlaying() async {
    if (_disposed || !musicEnabled || _bgmStarted || _bgmStarting) return;
    _bgmStarting = true;
    try {
      final player = _bgmPlayer ??= AudioPlayer();
      await player.setAudioContext(_bgmAudioContext);
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(musicVolume * 0.65);
      await player.play(AssetSource('audio/bgm_cozy.wav'));
      _bgmStarted = true;
      _bgmPausedByLifecycle = false;
    } catch (_) {
      // Ignore audio failures (e.g., restricted browser autoplay or test env).
    } finally {
      _bgmStarting = false;
    }
  }

  Future<void> handleLifecycle(AppLifecycleState state) async {
    if (_disposed) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      if (_bgmStarted) {
        _bgmPausedByLifecycle = true;
        try {
          await _bgmPlayer?.pause();
        } catch (_) {}
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_bgmPausedByLifecycle && musicEnabled) {
        _bgmPausedByLifecycle = false;
        try {
          await _bgmPlayer?.resume();
        } catch (_) {
          _bgmStarted = false;
          ensureMusicPlaying();
        }
      }
    }
  }

  Future<void> _stopMusic() async {
    _bgmStarted = false;
    _bgmPausedByLifecycle = false;
    try {
      await _bgmPlayer?.stop();
    } catch (_) {}
  }

  Future<void> _playSfx(
    String asset, {
    double gain = 1.0,
    double playbackRate = 1.0,
  }) async {
    if (_disposed || !soundEnabled || sfxVolume <= 0.001) return;
    try {
      final isNew = _sfxPlayer == null;
      final player = _sfxPlayer ??= AudioPlayer();
      if (isNew) {
        await player.setAudioContext(_sfxAudioContext);
      }
      await player.stop();
      await player.setVolume((sfxVolume * gain).clamp(0.0, 1.0));
      await player.setPlaybackRate(playbackRate.clamp(0.7, 2.0));
      await player.play(AssetSource('audio/$asset'));
    } catch (_) {
      // Ignore audio failures in headless/test environments.
    }
  }

  Future<void> _vibrate({
    required int durationMs,
    List<int>? pattern,
  }) async {
    if (_disposed || !hapticsEnabled) return;
    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          if (pattern != null) {
            await Vibration.vibrate(pattern: pattern);
          } else {
            await Vibration.vibrate(duration: durationMs);
          }
          return;
        }
      }
      await HapticFeedback.lightImpact();
    } catch (_) {
      // Fallback gracefully when platform plugin is unavailable (e.g. tests).
    }
  }

  void tapCross() {
    ensureMusicPlaying();
    _playSfx('sfx_tap.wav', gain: 0.72);
    _vibrate(durationMs: 14);
  }

  void placePetSuccess({int streak = 1, String skinId = 'cat'}) {
    ensureMusicPlaying();
    final idx = (streak - 1).clamp(0, _pentatonicRates.length - 1);
    final rate = _pentatonicRates[idx] * _petBasePitch(skinId);
    _playSfx('sfx_pet.wav', gain: 1.0, playbackRate: rate);
    _vibrate(durationMs: 32);
  }

  void mistakeError() {
    ensureMusicPlaying();
    _playSfx('sfx_error.wav', gain: 0.95);
    _vibrate(durationMs: 90, pattern: const <int>[0, 55, 40, 75]);
  }

  void hintRequested() {
    ensureMusicPlaying();
    _playSfx('sfx_hint.wav', gain: 0.85);
    _vibrate(durationMs: 22);
  }

  void levelWon() {
    ensureMusicPlaying();
    _playSfx('sfx_win.wav', gain: 1.0);
    _vibrate(durationMs: 140, pattern: const <int>[0, 35, 35, 35, 35, 60]);
  }

  Future<void> dispose() async {
    _disposed = true;
    try {
      await _sfxPlayer?.dispose();
      await _bgmPlayer?.dispose();
    } catch (_) {}
  }
}
