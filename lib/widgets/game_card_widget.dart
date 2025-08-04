import 'package:flutter/material.dart';
import '../models/game_card.dart';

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

class _GameCardWidgetState extends State<GameCardWidget> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        print('🔥 CARD ${widget.card.id} CLICKED - isFlipped: ${widget.card.isFlipped}');
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: widget.card.isFlipped 
                ? [const Color(0xFF4CAF50), const Color(0xFF388E3C)] // Verde se virada
                : [const Color(0xFFFF7043), const Color(0xFFE64A19)], // Laranja se não virada
          ),
          border: widget.card.isMatched 
              ? Border.all(color: Colors.white, width: 3)
              : null,
        ),
        child: Center(
          child: widget.card.isFlipped 
              ? Text(
                  widget.card.emoji,
                  style: const TextStyle(fontSize: 40),
                )
              : const Icon(
                  Icons.help_outline,
                  color: Colors.white,
                  size: 40,
                ),
        ),
      ),
    );
  }
}
