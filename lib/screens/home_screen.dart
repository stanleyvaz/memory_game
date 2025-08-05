import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int currentLevel = 1;
  int bestScore = 0;
  bool isPremium = false;
  bool soundEnabled = true;
  
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  
  late AnimationController _floatingController;
  late Animation<double> _floatingAnimation;

  @override
  void initState() {
    super.initState();
    _loadGameData();
    _showAppOpenAd();
    _initAnimations();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _floatingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);

    _floatingAnimation = Tween<double>(
      begin: -10,
      end: 10,
    ).animate(CurvedAnimation(
      parent: _floatingController,
      curve: Curves.easeInOut,
    ));
  }

  void _showAppOpenAd() async {
    final premium = await PurchaseService.instance.isPremiumUnlocked();
    if (!premium) {
      await AdService.instance.showAppOpenAd();
    }
  }

  void _loadGameData() async {
    final prefs = await SharedPreferences.getInstance();
    final premium = await PurchaseService.instance.isPremiumUnlocked();
    final sound = await AudioService.instance.soundEnabled;
    
    setState(() {
      currentLevel = prefs.getInt('current_level') ?? 1;
      bestScore = prefs.getInt('best_score') ?? 0;
      isPremium = premium;
      soundEnabled = sound;
    });
  }

  void _toggleSound() async {
    await AudioService.instance.toggleSound();
    setState(() {
      soundEnabled = !soundEnabled;
    });
    AudioService.instance.playClickSound();
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2328),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Configurações',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(
                soundEnabled ? Icons.volume_up : Icons.volume_off,
                color: Colors.white,
              ),
              title: const Text(
                'Sons',
                style: TextStyle(color: Colors.white),
              ),
              trailing: Switch(
                value: soundEnabled,
                onChanged: (value) {
                  _toggleSound();
                  Navigator.pop(context);
                },
                activeColor: const Color(0xFF4CAF50),
              ),
            ),
            if (!isPremium)
              ListTile(
                leading: const Icon(Icons.star, color: Colors.amber),
                title: const Text(
                  'Remover Anúncios',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  PurchaseService.instance.getPremiumPrice(),
                  style: const TextStyle(color: Colors.white70),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final success = await PurchaseService.instance.purchasePremium();
                  if (success) {
                    _loadGameData();
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F1419), // Fundo escuro como nos assets
              Color(0xFF1A237E), // Azul escuro
              Color(0xFF3F51B5), // Azul médio
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 8),
                      _buildGamePreview(),
                      const SizedBox(height: 40),
                      _buildPlayButton(),
                      const SizedBox(height: 20),
                      _buildSecondaryButtons(),
                    ],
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    '🧠 Jogo da Memória',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                'Nível $currentLevel',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '$bestScore',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: _showSettings,
                icon: const Icon(Icons.settings, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatingAnimation.value),
          child: Column(
            children: [
              Container(
                height: 2,
                width: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.transparent, Colors.white54, Colors.transparent],
                  ),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGamePreview() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A237E).withOpacity(0.3),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 1,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 16,
                  itemBuilder: (context, index) {
                    return _buildPreviewCard(index);
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreviewCard(int index) {
    // Mostrar alguns emojis e deixar outros como cartas viradas
    final showEmoji = [0, 3, 5, 6, 9, 10, 12, 15].contains(index);
    final emojis = ['🤔', '😊', '🚀', '❤️', '🤔', '🎯', '🚀', '😊'];
    final emoji = showEmoji ? emojis[index % emojis.length] : '';
    
    return AnimatedContainer(
      duration: Duration(milliseconds: 500 + (index * 50)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: showEmoji 
              ? [
                  const Color(0xFF4CAF50), // Verde para cartas reveladas
                  const Color(0xFF388E3C),
                ]
              : [
                  const Color(0xFF3F51B5), // Azul para cartas viradas
                  const Color(0xFF1A237E),
                ],
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: showEmoji
            ? Text(
                emoji,
                style: const TextStyle(fontSize: 24),
              )
            : Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.help_outline,
                  color: Colors.white,
                  size: 16,
                ),
              ),
      ),
    );
  }

  Widget _buildPlayButton() {
    return GestureDetector(
      onTap: () {
        AudioService.instance.playClickSound();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GameScreen(
              level: currentLevel,
              isFreeMode: false,
            ),
          ),
        ).then((_) => _loadGameData()); // Recarrega dados quando volta
      },
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0 + (_pulseAnimation.value - 1.0) * 0.3,
            child: Container(
              width: double.infinity,
              height: 60,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF4CAF50),
                    Color(0xFF388E3C),
                  ],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  '🎮 JOGAR AGORA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSecondaryButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildSecondaryButton(
          '🔄 Modo Livre',
          () {
            AudioService.instance.playClickSound();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const GameScreen(
                  level: 1,
                  isFreeMode: true,
                ),
              ),
            );
          },
        ),
        _buildSecondaryButton(
          '📊 Nível $currentLevel',
          () {
            AudioService.instance.playClickSound();
            // Pode abrir uma tela de seleção de níveis no futuro
          },
        ),
      ],
    );
  }

  Widget _buildSecondaryButton(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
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