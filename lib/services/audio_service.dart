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
    
    print('🔊 AudioService initialized - Sound enabled: $_soundEnabled');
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

  // Sons básicos usando apenas SystemSound e HapticFeedback
  Future<void> playClickSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing click sound');
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }

  Future<void> playFlipSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing flip sound');
    HapticFeedback.lightImpact();
  }

  Future<void> playMatchSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing match sound');
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  Future<void> playMismatchSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing mismatch sound');
    HapticFeedback.heavyImpact();
  }

  Future<void> playVictorySound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing victory sound');
    
    // Sequência de vitória
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.lightImpact();
    SystemSound.play(SystemSoundType.click);
  }

  Future<void> playLevelUpSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing level up sound');
    
    // Som de subir de nível
    for (int i = 0; i < 3; i++) {
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 150));
    }
    SystemSound.play(SystemSoundType.click);
  }

  Future<void> playButtonSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing button sound');
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
  }

  Future<void> playErrorSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing error sound');
    HapticFeedback.heavyImpact();
  }

  Future<void> playSuccessSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing success sound');
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  // Som de início do jogo
  Future<void> playGameStartSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing game start sound');
    
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  // Som especial para jogo perfeito
  Future<void> playPerfectGameSound() async {
    if (!_soundEnabled) return;
    print('🔊 Playing perfect game sound');
    
    // Sequência especial para jogo perfeito
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void dispose() {
    // Nada para fazer - usando apenas sons do sistema
  }
}