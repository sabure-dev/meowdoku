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

  void syncSettings({
    required bool soundEnabled,
    required bool musicEnabled,
    required bool hapticsEnabled,
  }) {
    this.soundEnabled = soundEnabled;
    this.hapticsEnabled = hapticsEnabled;
    final musicChanged = this.musicEnabled != musicEnabled;
    this.musicEnabled = musicEnabled;

    if (musicChanged) {
      if (musicEnabled) {
        ensureMusicPlaying();
      } else {
        _stopMusic();
      }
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
      await player.setVolume(0.22);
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

  Future<void> _playSfx(String asset, {double volume = 0.65}) async {
    if (_disposed || !soundEnabled) return;
    try {
      final isNew = _sfxPlayer == null;
      final player = _sfxPlayer ??= AudioPlayer();
      if (isNew) {
        await player.setAudioContext(_sfxAudioContext);
      }
      await player.stop();
      await player.setVolume(volume);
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
    _playSfx('sfx_tap.wav', volume: 0.48);
    _vibrate(durationMs: 14);
  }

  void placePetSuccess() {
    ensureMusicPlaying();
    _playSfx('sfx_pet.wav', volume: 0.72);
    _vibrate(durationMs: 32);
  }

  void mistakeError() {
    ensureMusicPlaying();
    _playSfx('sfx_error.wav', volume: 0.7);
    _vibrate(durationMs: 90, pattern: const <int>[0, 55, 40, 75]);
  }

  void hintRequested() {
    ensureMusicPlaying();
    _playSfx('sfx_hint.wav', volume: 0.62);
    _vibrate(durationMs: 22);
  }

  void levelWon() {
    ensureMusicPlaying();
    _playSfx('sfx_win.wav', volume: 0.78);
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
