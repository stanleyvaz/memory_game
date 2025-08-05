import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_card.dart';
import '../services/audio_service.dart';
import '../services/ad_service.dart';
import '../services/purchase_service.dart';
import '../widgets/game_card_widget.dart';

class GameScreen extends StatefulWidget {
  final int level;
  final bool isFreeMode;

  const GameScreen({
    super.key,
    required this.level,
    this.isFreeMode = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  List<GameCard> cards = [];
  List<int> selectedCards = [];
  bool isCheckingMatch = false;
  int moves = 0;
  int score = 0;
  int timeElapsed = 0;
  int matches = 0;
  int totalPairs = 0;
  bool isPremium = false;
  Timer? gameTimer;
  Timer? adTimer;
  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  final List<String> gameEmojis = [
    '🤔', '😊', '🚀', '❤️', '🎯', '⭐', '💎', '🔥', 
    '🌟', '💫', '🎪', '🎨', '🎭', '🏆', '🦄', '🌈',
    '🎁', '🎈', '🎉', '🎊', '🎀', '💝', '🌺', '🌸',
    '🌻', '🌷', '🌹', '🦋', '🐝', '🌞', '🍀', '🎶'
  ];

  @override
  void initState() {
    super.initState();
    _initializeGame();
    _startTimers();
    _initAnimations();
    _checkPremiumStatus();
    
    print('🎮 Game starting - playing start sound');
    // Som de início do jogo
    AudioService.instance.playGameStartSound();
  }

  void _checkPremiumStatus() async {
    final premium = await PurchaseService.instance.isPremiumUnlocked();
    setState(() {
      isPremium = premium;
    });
  }

  void _initAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _celebrationAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  void _initializeGame() {
    final gridSize = _getGridSize();
    totalPairs = (gridSize * gridSize) ~/ 2;
    
    cards.clear();
    selectedCards.clear();
    
    List<int> cardValues = [];
    for (int i = 0; i < totalPairs; i++) {
      cardValues.add(i);
      cardValues.add(i);
    }
    cardValues.shuffle();

    for (int i = 0; i < cardValues.length; i++) {
      cards.add(GameCard(
        id: i,
        value: cardValues[i],
        emoji: gameEmojis[cardValues[i] % gameEmojis.length],
      ));
    }

    moves = 0;
    matches = 0;
    timeElapsed = 0;
    score = widget.isFreeMode ? 0 : _calculateInitialScore();
  }

  int _getGridSize() {
    if (widget.isFreeMode) return 4;
    
    if (widget.level <= 10) return 4;
    if (widget.level <= 25) return 6;
    if (widget.level <= 40) return 8;
    return 10;
  }

  int _calculateInitialScore() {
    final baseScore = widget.level * 100;
    final difficultyMultiplier = _getGridSize() * 10;
    return baseScore + difficultyMultiplier;
  }

  void _startTimers() {
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        timeElapsed++;
        if (!widget.isFreeMode && timeElapsed > 0) {
          score = max(0, score - 1);
        }
      });
    });

    if (!isPremium) {
      adTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
        AdService.instance.showInterstitialAd();
      });
    }
  }

  void _onCardTapped(int cardId) {
    if (isCheckingMatch || selectedCards.length >= 2) return;
    
    final card = cards.firstWhere((c) => c.id == cardId);
    if (card.isFlipped || card.isMatched) return;

    print('🎯 Card $cardId tapped - playing flip sound');
    // Som de virar carta
    AudioService.instance.playFlipSound();
    
    setState(() {
      card.isFlipped = true;
      selectedCards.add(cardId);
    });

    if (selectedCards.length == 2) {
      _checkForMatch();
    }
  }

  void _checkForMatch() {
    isCheckingMatch = true;
    moves++;

    final card1 = cards.firstWhere((c) => c.id == selectedCards[0]);
    final card2 = cards.firstWhere((c) => c.id == selectedCards[1]);

    Timer(const Duration(milliseconds: 1000), () {
      setState(() {
        if (card1.value == card2.value) {
          card1.isMatched = true;
          card2.isMatched = true;
          matches++;
          
          print('✅ Match found - playing match sound');
          // Som de match + animação
          AudioService.instance.playMatchSound();
          _pulseController.forward().then((_) => _pulseController.reverse());
          
          if (!widget.isFreeMode) {
            score += (widget.level * 10) + (100 - timeElapsed);
          }

          if (matches == totalPairs) {
            _gameCompleted();
          }
        } else {
          card1.isFlipped = false;
          card2.isFlipped = false;
          print('❌ No match - playing mismatch sound');
          AudioService.instance.playMismatchSound();
        }

        selectedCards.clear();
        isCheckingMatch = false;
      });
    });
  }

  void _gameCompleted() {
    gameTimer?.cancel();
    adTimer?.cancel();
    
    _celebrationController.forward();
    
    // Som especial para jogo perfeito (sem erros)
    if (moves == totalPairs) {
      AudioService.instance.playPerfectGameSound();
    } else {
      AudioService.instance.playVictorySound();
    }
    
    _saveProgress();
    
    Future.delayed(const Duration(milliseconds: 500), () {
      _showCompletionDialog();
    });
  }

  void _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    
    if (!widget.isFreeMode) {
      final currentBest = prefs.getInt('best_score') ?? 0;
      if (score > currentBest) {
        await prefs.setInt('best_score', score);
      }
      
      if (widget.level >= (prefs.getInt('current_level') ?? 1)) {
        await prefs.setInt('current_level', widget.level + 1);
        // Som de subir de nível
        if (widget.level + 1 > (prefs.getInt('current_level') ?? 1)) {
          AudioService.instance.playLevelUpSound();
        }
      }
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2328),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 8),
            Text(
              moves == totalPairs ? 'Perfeito!' : 'Parabéns!',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isFreeMode 
                  ? 'Você completou o modo livre!'
                  : 'Nível ${widget.level} concluído!',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildStatRow('Movimentos:', '$moves'),
                  _buildStatRow('Tempo:', '${timeElapsed}s'),
                  if (!widget.isFreeMode)
                    _buildStatRow('Score:', '$score'),
                  if (moves == totalPairs)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        '✨ Jogo Perfeito! ✨',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              AudioService.instance.playButtonSound();
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Menu',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              AudioService.instance.playButtonSound();
              Navigator.pop(context);
              _resetGame();
            },
            child: const Text(
              'Jogar Novamente',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
          if (!widget.isFreeMode && widget.level < 50)
            TextButton(
              onPressed: () {
                AudioService.instance.playButtonSound();
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GameScreen(
                      level: widget.level + 1,
                      isFreeMode: false,
                    ),
                  ),
                );
              },
              child: const Text(
                'Próximo Nível',
                style: TextStyle(color: Color(0xFFFF7043)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _resetGame() {
    setState(() {
      _initializeGame();
    });
    gameTimer?.cancel();
    adTimer?.cancel();
    _startTimers();
    _celebrationController.reset();
    _pulseController.reset();
    
    // Som de reiniciar
    AudioService.instance.playGameStartSound();
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    adTimer?.cancel();
    _celebrationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gridSize = _getGridSize();
    
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F1419), // Fundo escuro
              Color(0xFF1A237E), // Azul escuro
              Color(0xFF3F51B5), // Azul médio
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildGameStats(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: gridSize,
                            childAspectRatio: 1,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: cards.length,
                          itemBuilder: (context, index) {
                            return GameCardWidget(
                              key: ValueKey(cards[index].id),
                              card: cards[index],
                              onTap: () => _onCardTapped(cards[index].id),
                              celebrationAnimation: _celebrationAnimation,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (!isPremium) _buildAdBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              AudioService.instance.playButtonSound();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          Expanded(
            child: Center(
              child: Text(
                widget.isFreeMode 
                    ? '❤️ Modo Livre'
                    : '🎯 Nível ${widget.level}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              AudioService.instance.playButtonSound();
              _resetGame();
            },
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Reiniciar',
          ),
        ],
      ),
    );
  }

  Widget _buildGameStats() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12), // Reduzido de 16 para 12
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatColumn('Movimentos', '$moves', Icons.touch_app),
          _buildStatColumn('Tempo', '${timeElapsed}s', Icons.timer),
          if (!widget.isFreeMode)
            _buildStatColumn('Score', '$score', Icons.star),
          _buildStatColumn('Pares', '$matches/$totalPairs', Icons.favorite),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Flexible( // Adicionado Flexible para evitar overflow
      child: Column(
        mainAxisSize: MainAxisSize.min, // Adicionado para reduzir altura
        children: [
          Icon(icon, color: Colors.white70, size: 14), // Reduzido de 16 para 14
          const SizedBox(height: 2), // Reduzido de 4 para 2
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16, // Reduzido de 18 para 16
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10, // Reduzido de 12 para 10
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAdBanner() {
    return Container(
      height: 60,
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white24,
          width: 1,
        ),
      ),
      child: AdService.instance.getBannerAdWidgetWithPremiumCheck(),
    );
  }
}