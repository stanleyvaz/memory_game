import 'package:flutter/material.dart';
import '../models/game_card.dart';
import '../services/audio_service.dart';

class GameCardWidget extends StatefulWidget {
  final GameCard card;
  final VoidCallback onTap;
  final Animation<double> celebrationAnimation;

  const GameCardWidget({
    super.key,
    required this.card,
    required this.onTap,
    required this.celebrationAnimation,
  });

  @override
  State<GameCardWidget> createState() => _GameCardWidgetState();
}

class _GameCardWidgetState extends State<GameCardWidget> 
    with SingleTickerProviderStateMixin {
  
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didUpdateWidget(GameCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Animar quando a carta for virada
    if (widget.card.isFlipped != oldWidget.card.isFlipped) {
      if (widget.card.isFlipped && !_isAnimating) {
        _flipCard();
      } else if (!widget.card.isFlipped && !_isAnimating) {
        _flipCardBack();
      }
    }
  }

  void _flipCard() async {
    _isAnimating = true;
    await _flipController.forward();
    _isAnimating = false;
  }

  void _flipCardBack() async {
    _isAnimating = true;
    await _flipController.reverse();
    _isAnimating = false;
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (!_isAnimating) {
          print('🎯 Card ${widget.card.id} tapped!');
          AudioService.instance.playFlipSound(); // Som direto aqui
          widget.onTap();
        }
      },
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final isShowingFront = _flipAnimation.value < 0.5;
          
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(_flipAnimation.value * 3.14159),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _getCardColors(),
                ),
                border: _getCardBorder(),
                boxShadow: _getCardShadow(),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..rotateY(isShowingFront ? 0 : 3.14159),
                    child: _buildCardContent(isShowingFront),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Color> _getCardColors() {
    if (widget.card.isMatched) {
      // Cores especiais para cartas matched (dourado)
      return [
        const Color(0xFFFFD700), // Dourado
        const Color(0xFFFFB300), // Dourado escuro
      ];
    } else if (widget.card.isFlipped || _flipAnimation.value > 0.5) {
      // Cores para carta virada (azul)
      return [
        const Color(0xFF3F51B5), // Azul dos assets
        const Color(0xFF1A237E), // Azul escuro
      ];
    } else {
      // Cores para carta não virada (gradient roxo escuro)
      return [
        const Color(0xFF5C6BC0), // Roxo claro
        const Color(0xFF3F51B5), // Azul médio
        const Color(0xFF1A237E), // Azul escuro
      ];
    }
  }

  Border? _getCardBorder() {
    if (widget.card.isMatched) {
      return Border.all(
        color: Colors.white,
        width: 2,
      );
    }
    return null;
  }

  List<BoxShadow> _getCardShadow() {
    if (widget.card.isMatched) {
      return [
        BoxShadow(
          color: const Color(0xFFFFD700).withOpacity(0.4),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: Colors.white.withOpacity(0.2),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
    } else if (widget.card.isFlipped) {
      return [
        BoxShadow(
          color: const Color(0xFF3F51B5).withOpacity(0.3),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ];
    } else {
      return [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
    }
  }

  Widget _buildCardContent(bool isShowingFront) {
    if (widget.card.isMatched) {
      // Conteúdo para carta matched - SEM ANIMAÇÃO para evitar bug de texto
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.card.emoji,
            style: const TextStyle(fontSize: 32),
          ),
          Container(
            margin: const EdgeInsets.only(top: 4),
            child: const Icon(
              Icons.check_circle,
              color: Colors.white,
              size: 16,
            ),
          ),
        ],
      );
    } else if (widget.card.isFlipped || _flipAnimation.value > 0.5) {
      // Conteúdo para carta virada (mostra emoji)
      return Text(
        widget.card.emoji,
        style: const TextStyle(
          fontSize: 40,
          shadows: [
            Shadow(
              color: Colors.black26,
              blurRadius: 2,
              offset: Offset(1, 1),
            ),
          ],
        ),
      );
    } else {
      // Conteúdo para carta não virada (mostra ícone de interrogação)
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(12),
        child: const Icon(
          Icons.help_outline,
          color: Colors.white,
          size: 32,
          shadows: [
            Shadow(
              color: Colors.black26,
              blurRadius: 2,
              offset: Offset(1, 1),
            ),
          ],
        ),
      );
    }
  }
}