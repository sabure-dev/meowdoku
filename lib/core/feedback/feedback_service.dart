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
  bool _hasUserGesture = !kIsWeb;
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
  String bgmMode = 'music_box'; // 'music_box' | 'rain' | 'off'
  DateTime _lastTapSfxAt = DateTime.fromMillisecondsSinceEpoch(0);

  static const Set<String> _voicedPets = <String>{
    'cat',
    'ginger_cat',
  };

  void syncSettings({
    required bool soundEnabled,
    required bool musicEnabled,
    required bool hapticsEnabled,
    double? sfxVolume,
    double? musicVolume,
    String? bgmMode,
  }) {
    this.soundEnabled = soundEnabled;
    this.hapticsEnabled = hapticsEnabled;
    if (sfxVolume != null) this.sfxVolume = sfxVolume.clamp(0.0, 1.0);
    final nextMusicVol =
        musicVolume != null ? musicVolume.clamp(0.0, 1.0) : this.musicVolume;
    final musicVolChanged = (nextMusicVol - this.musicVolume).abs() > 0.005;
    this.musicVolume = nextMusicVol;
    final nextMode = bgmMode ?? this.bgmMode;
    final modeChanged = nextMode != this.bgmMode;
    this.bgmMode = nextMode;
    final musicChanged = this.musicEnabled != musicEnabled;
    this.musicEnabled = musicEnabled;

    if (!musicEnabled || this.bgmMode == 'off') {
      _stopMusic();
    } else if (musicChanged || modeChanged) {
      _stopMusic().then((_) => ensureMusicPlaying());
    } else if (musicVolChanged && _bgmStarted) {
      _bgmPlayer?.setVolume(this.musicVolume * 0.65).catchError((_) {});
    }
  }

  /// Starts looping background music once. On Web, browsers block autoplay
  /// before the first user interaction, so wait until a tap/click occurs
  /// instead of latching `_bgmStarted = true` silently.
  Future<void> ensureMusicPlaying({bool fromUserGesture = false}) async {
    if (fromUserGesture) _hasUserGesture = true;
    if (_disposed ||
        !musicEnabled ||
        bgmMode == 'off' ||
        _bgmStarted ||
        _bgmStarting ||
        (kIsWeb && !_hasUserGesture)) {
      return;
    }
    _bgmStarting = true;
    try {
      final player = _bgmPlayer ??= AudioPlayer();
      if (!kIsWeb) {
        await player.setAudioContext(_bgmAudioContext);
      }
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(musicVolume * 0.65);
      final asset =
          bgmMode == 'rain' ? 'audio/bgm_rain.wav' : 'audio/bgm_cozy.wav';
      await player.play(AssetSource(asset));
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
  }) async {
    if (_disposed || !soundEnabled || sfxVolume <= 0.001) return;
    try {
      final isNew = _sfxPlayer == null;
      final player = _sfxPlayer ??= AudioPlayer();
      if (isNew && !kIsWeb) {
        await player.setAudioContext(_sfxAudioContext);
      }
      await player.stop();
      await player.setVolume((sfxVolume * gain).clamp(0.0, 1.0));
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

  void uiPop() {
    ensureMusicPlaying(fromUserGesture: true);
    _playSfx('sfx_ui.wav', gain: 0.45);
    _vibrate(durationMs: 12);
  }

  /// Gentle cozy furniture sound effect (`aquarium`, `fireplace`, `fountain`).
  void playRoomFx(String kind) {
    final file = switch (kind) {
      'aquarium' => 'sfx_aquarium.wav',
      'fireplace' => 'sfx_fireplace.wav',
      'fountain' => 'sfx_fountain.wav',
      _ => null,
    };
    if (file == null) return;
    ensureMusicPlaying(fromUserGesture: true);
    _playSfx(file, gain: 0.68);
    _vibrate(durationMs: 16);
  }

  void tapCross() {
    ensureMusicPlaying(fromUserGesture: true);
    // 55ms cooldown so fast 10x10 swipes feel crisp & velvety instead of rattling!
    final now = DateTime.now();
    if (now.difference(_lastTapSfxAt).inMilliseconds < 55) return;
    _lastTapSfxAt = now;
    _playSfx('sfx_tap.wav', gain: 0.26);
    _vibrate(durationMs: 12);
  }

  static String _voiceForSkin(String skinId) {
    if (_voicedPets.contains(skinId)) return skinId;
    return switch (skinId) {
      'calico' => 'ginger_cat',
      'british' => 'owl',
      _ => 'cat',
    };
  }

  /// Gentle one-shot preview of a pet's unique voice inside the collection.
  void previewPetVoice(String skinId) {
    final pet = _voiceForSkin(skinId);
    _playSfx('sfx_pet_${pet}_3.wav', gain: 0.9);
    _vibrate(durationMs: 18);
  }

  void placePetSuccess({int streak = 1, String skinId = 'cat'}) {
    ensureMusicPlaying(fromUserGesture: true);
    final step = ((streak - 1) % 6) + 1;
    final pet = _voiceForSkin(skinId);
    _playSfx('sfx_pet_${pet}_$step.wav', gain: 1.0);
    _vibrate(durationMs: 32);
  }

  void mistakeError() {
    ensureMusicPlaying(fromUserGesture: true);
    _playSfx('sfx_error.wav', gain: 0.95);
    _vibrate(durationMs: 90, pattern: const <int>[0, 55, 40, 75]);
  }

  void hintRequested() {
    ensureMusicPlaying(fromUserGesture: true);
    _playSfx('sfx_hint.wav', gain: 0.85);
    _vibrate(durationMs: 22);
  }

  void levelWon() {
    ensureMusicPlaying(fromUserGesture: true);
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
