import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioService {
  static final AudioService instance = AudioService._internal();
  factory AudioService() => instance;
  AudioService._internal();

  bool _soundEnabled = true;
  bool _isInitialized = false;

  bool get soundEnabled => _soundEnabled;

  Future<void> initialize() async {
    if (_isInitialized) return;
    
    final prefs = await SharedPreferences.getInstance();
    _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    _isInitialized = true;
  }

  Future<void> toggleSound() async {
    _soundEnabled = !_soundEnabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', _soundEnabled);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', enabled);
  }

  // Sons do jogo usando SystemSound (não requer arquivos de áudio)
  Future<void> playClickSound() async {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
  }

  Future<void> playFlipSound() async {
    if (!_soundEnabled) return;
    // Som sutil para virar carta
    HapticFeedback.lightImpact();
  }

  Future<void> playMatchSound() async {
    if (!_soundEnabled) return;
    // Som de sucesso para match
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  Future<void> playMismatchSound() async {
    if (!_soundEnabled) return;
    // Som de erro para não-match
    HapticFeedback.heavyImpact();
  }

  Future<void> playVictorySound() async {
    if (!_soundEnabled) return;
    // Som de vitória
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.lightImpact();
  }

  Future<void> playLevelUpSound() async {
    if (!_soundEnabled) return;
    // Som de subir de nível
    for (int i = 0; i < 3; i++) {
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }

  Future<void> playButtonSound() async {
    if (!_soundEnabled) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }

  Future<void> playErrorSound() async {
    if (!_soundEnabled) return;
    HapticFeedback.heavyImpact();
  }

  Future<void> playSuccessSound() async {
    if (!_soundEnabled) return;
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  // Método para tocar feedback háptico baseado no tipo
  Future<void> playHapticFeedback(HapticFeedbackType type) async {
    if (!_soundEnabled) return;
    
    switch (type) {
      case HapticFeedbackType.light:
        HapticFeedback.lightImpact();
        break;
      case HapticFeedbackType.medium:
        HapticFeedback.mediumImpact();
        break;
      case HapticFeedbackType.heavy:
        HapticFeedback.heavyImpact();
        break;
      case HapticFeedbackType.selection:
        HapticFeedback.selectionClick();
        break;
    }
  }

  // Método para criar sequência de sons personalizados
  Future<void> playCustomSequence(List<AudioEvent> events) async {
    if (!_soundEnabled) return;
    
    for (final event in events) {
      switch (event.type) {
        case AudioEventType.haptic:
          await playHapticFeedback(event.hapticType!);
          break;
        case AudioEventType.system:
          SystemSound.play(event.systemSound!);
          break;
        case AudioEventType.delay:
          // Apenas aguardar
          break;
      }
      
      if (event.delay > 0) {
        await Future.delayed(Duration(milliseconds: event.delay));
      }
    }
  }

  // Sons pré-definidos para diferentes situações do jogo
  Future<void> playGameStartSound() async {
    await playCustomSequence([
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.light,
        delay: 0,
      ),
      AudioEvent(
        type: AudioEventType.system,
        systemSound: SystemSoundType.click,
        delay: 100,
      ),
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.medium,
        delay: 200,
      ),
    ]);
  }

  Future<void> playPerfectGameSound() async {
    await playCustomSequence([
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.heavy,
        delay: 0,
      ),
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.medium,
        delay: 200,
      ),
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.light,
        delay: 200,
      ),
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.medium,
        delay: 200,
      ),
      AudioEvent(
        type: AudioEventType.haptic,
        hapticType: HapticFeedbackType.heavy,
        delay: 200,
      ),
    ]);
  }
}

enum HapticFeedbackType {
  light,
  medium,
  heavy,
  selection,
}

enum AudioEventType {
  haptic,
  system,
  delay,
}

class AudioEvent {
  final AudioEventType type;
  final HapticFeedbackType? hapticType;
  final SystemSoundType? systemSound;
  final int delay;

  AudioEvent({
    required this.type,
    this.hapticType,
    this.systemSound,
    this.delay = 0,
  });
}
