#!/bin/bash

# Script de emergência para recriar todos os arquivos corrompidos
# Execute dentro da pasta do projeto: bash emergency_rebuild.sh

echo "🚨 RECONSTRUÇÃO DE EMERGÊNCIA - Recomença limpo"

# Verificar se estamos na pasta correta
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Execute este script dentro da pasta do projeto Flutter"
    exit 1
fi

echo "🗑️ Removendo arquivos corrompidos..."
rm -f lib/main.dart
rm -rf lib/screens/
rm -rf lib/models/
rm -rf lib/widgets/
rm -rf lib/services/ad_service.dart
rm -rf lib/services/purchase_service.dart

echo "📁 Criando estrutura limpa..."
mkdir -p lib/models
mkdir -p lib/screens
mkdir -p lib/widgets
mkdir -p lib/services

echo "📱 Criando lib/main.dart..."
cat > lib/main.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'screens/home_screen.dart';
import 'services/ad_service.dart';
import 'services/audio_service.dart';
import 'services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await MobileAds.instance.initialize();
  
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  await AdService.instance.initialize();
  await AudioService.instance.initialize();
  await PurchaseService.instance.initialize();
  
  runApp(const MemoryGameApp());
}

class MemoryGameApp extends StatelessWidget {
  const MemoryGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory Game',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6A1B9A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 8,
            shadowColor: Colors.black26,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 8,
          shadowColor: Colors.black26,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
EOF

echo "🎮 Criando lib/models/game_card.dart..."
cat > lib/models/game_card.dart << 'EOF'
import 'package:flutter/material.dart';

class GameCard {
  final int id;
  final int value;
  final String emoji;
  bool isFlipped;
  bool isMatched;

  GameCard({
    required this.id,
    required this.value,
    required this.emoji,
    this.isFlipped = false,
    this.isMatched = false,
  });

  GameCard copyWith({
    int? id,
    int? value,
    String? emoji,
    bool? isFlipped,
    bool? isMatched,
  }) {
    return GameCard(
      id: id ?? this.id,
      value: value ?? this.value,
      emoji: emoji ?? this.emoji,
      isFlipped: isFlipped ?? this.isFlipped,
      isMatched: isMatched ?? this.isMatched,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameCard && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'GameCard(id: $id, value: $value, emoji: $emoji, isFlipped: $isFlipped, isMatched: $isMatched)';
  }
}
EOF

echo "📺 Criando lib/services/ad_service.dart..."
cat > lib/services/ad_service.dart << 'EOF'
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'purchase_service.dart';

class AdService {
  static final AdService instance = AdService._internal();
  factory AdService() => instance;
  AdService._internal();

  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  AppOpenAd? _appOpenAd;
  bool _isInterstitialAdReady = false;
  bool _isAppOpenAdReady = false;
  bool _isBannerAdLoaded = false;

  String get _bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111'; // Test ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716'; // Test ID
    }
    return '';
  }

  String get _interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712'; // Test ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910'; // Test ID
    }
    return '';
  }

  String get _appOpenAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/3419835294'; // Test ID
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/5662855259'; // Test ID
    }
    return '';
  }

  Future<void> initialize() async {
    await MobileAds.instance.initialize();
    
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (!isPremium) {
      await _loadBannerAd();
      await _loadInterstitialAd();
      await _loadAppOpenAd();
    }
  }

  Future<void> _loadBannerAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    _bannerAd?.dispose();
    _bannerAd = null;
    _isBannerAdLoaded = false;

    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('Banner ad loaded');
          _isBannerAdLoaded = true;
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load: $error');
          ad.dispose();
          _bannerAd = null;
          _isBannerAdLoaded = false;
        },
      ),
    );

    await _bannerAd?.load();
  }

  Future<void> _loadInterstitialAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    await InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdReady = true;
          debugPrint('Interstitial ad loaded');
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _isInterstitialAdReady = false;
              _interstitialAd = null;
              _loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _isInterstitialAdReady = false;
              _interstitialAd = null;
              _loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _isInterstitialAdReady = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  Future<void> _loadAppOpenAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    await AppOpenAd.load(
      adUnitId: _appOpenAdUnitId,
      orientation: AppOpenAd.orientationPortrait,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _isAppOpenAdReady = true;
          debugPrint('App open ad loaded');
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _isAppOpenAdReady = false;
              _appOpenAd = null;
              _loadAppOpenAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _isAppOpenAdReady = false;
              _appOpenAd = null;
              _loadAppOpenAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('App open ad failed to load: $error');
          _isAppOpenAdReady = false;
          _appOpenAd = null;
        },
      ),
    );
  }

  Widget getBannerAdWidget() {
    if (_bannerAd != null && _isBannerAdLoaded) {
      return Container(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    
    return Container(
      width: 320,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF434C5E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: const Center(
        child: Text(
          'Test Banner',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ),
    );
  }

  Widget getBannerAdWidgetWithPremiumCheck() {
    return FutureBuilder<bool>(
      future: PurchaseService.instance.isPremiumUnlocked(),
      builder: (context, snapshot) {
        if (snapshot.data == true) {
          return const SizedBox.shrink();
        }
        return getBannerAdWidget();
      },
    );
  }

  Future<void> showInterstitialAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) {
      debugPrint('User has premium - skipping interstitial ad');
      return;
    }

    if (_isInterstitialAdReady && _interstitialAd != null) {
      await _interstitialAd!.show();
    } else {
      debugPrint('Interstitial ad not ready');
    }
  }

  Future<void> showAppOpenAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) {
      debugPrint('User has premium - skipping app open ad');
      return;
    }

    if (_isAppOpenAdReady && _appOpenAd != null) {
      await _appOpenAd!.show();
    } else {
      debugPrint('App open ad not ready');
    }
  }

  Future<void> onPremiumPurchased() async {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _appOpenAd?.dispose();
    
    _bannerAd = null;
    _interstitialAd = null;
    _appOpenAd = null;
    _isBannerAdLoaded = false;
    _isInterstitialAdReady = false;
    _isAppOpenAdReady = false;
    
    debugPrint('🚫 All ads disposed - Premium activated!');
  }

  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _appOpenAd?.dispose();
  }
}
EOF

echo "💰 Criando lib/services/purchase_service.dart..."
cat > lib/services/purchase_service.dart << 'EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ad_service.dart';

class PurchaseService {
  static final PurchaseService instance = PurchaseService._internal();
  factory PurchaseService() => instance;
  PurchaseService._internal();

  static const String premiumProductId = 'memory_game_premium';
  static const List<String> productIds = [premiumProductId];

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;
  List<ProductDetails> _products = [];
  bool _isAvailable = false;
  bool _purchasePending = false;
  bool _loading = true;
  String? _queryProductError;

  bool get isAvailable => _isAvailable;
  bool get purchasePending => _purchasePending;
  bool get loading => _loading;
  String? get queryProductError => _queryProductError;
  List<ProductDetails> get products => _products;

  Future<void> initialize() async {
    final Stream<List<PurchaseDetails>> purchaseUpdated = _inAppPurchase.purchaseStream;
    
    _subscription = purchaseUpdated.listen(
      (List<PurchaseDetails> purchaseDetailsList) {
        _listenToPurchaseUpdated(purchaseDetailsList);
      },
      onDone: () {
        _subscription.cancel();
      },
      onError: (Object error) {
        debugPrint('Purchase stream error: $error');
      },
    );

    await _initStoreInfo();
  }

  Future<void> _initStoreInfo() async {
    final bool isAvailable = await _inAppPurchase.isAvailable();
    if (!isAvailable) {
      _isAvailable = false;
      _products = [];
      _purchasePending = false;
      _loading = false;
      return;
    }

    final ProductDetailsResponse productDetailResponse =
        await _inAppPurchase.queryProductDetails(productIds.toSet());

    if (productDetailResponse.error != null) {
      _queryProductError = productDetailResponse.error!.message;
      _isAvailable = false;
      _products = [];
      _purchasePending = false;
      _loading = false;
      return;
    }

    if (productDetailResponse.productDetails.isEmpty) {
      _queryProductError = 'Produtos não encontrados';
      _isAvailable = false;
      _products = [];
      _purchasePending = false;
      _loading = false;
      return;
    }

    _products = productDetailResponse.productDetails;
    _isAvailable = true;
    _loading = false;

    await _inAppPurchase.restorePurchases();
  }

  Future<bool> purchasePremium() async {
    if (!_isAvailable || _products.isEmpty) {
      debugPrint('Loja não disponível ou produtos não carregados');
      return false;
    }

    try {
      final ProductDetails productDetails = _products.firstWhere(
        (product) => product.id == premiumProductId,
      );

      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: productDetails,
      );

      _purchasePending = true;
      final bool success = await _inAppPurchase.buyNonConsumable(
        purchaseParam: purchaseParam,
      );
      
      if (!success) {
        _purchasePending = false;
        debugPrint('Falha ao iniciar compra');
        return false;
      }
      
      return true;
    } catch (e) {
      _purchasePending = false;
      debugPrint('Erro na compra: $e');
      return false;
    }
  }

  Future<void> _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) async {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        _purchasePending = true;
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          debugPrint('Erro na compra: ${purchaseDetails.error}');
          _purchasePending = false;
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
                   purchaseDetails.status == PurchaseStatus.restored) {
          
          final bool valid = await _verifyPurchase(purchaseDetails);
          if (valid) {
            await _deliverProduct(purchaseDetails);
          } else {
            debugPrint('Compra inválida');
            return;
          }
        }

        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
        
        _purchasePending = false;
      }
    }
  }

  Future<bool> _verifyPurchase(PurchaseDetails purchaseDetails) async {
    return purchaseDetails.productID == premiumProductId;
  }

  Future<void> _deliverProduct(PurchaseDetails purchaseDetails) async {
    if (purchaseDetails.productID == premiumProductId) {
      await _setPremiumUnlocked(true);
      debugPrint('Premium desbloqueado!');
      
      await AdService.instance.onPremiumPurchased();
    }
  }

  Future<bool> isPremiumUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('premium_unlocked') ?? false;
  }

  Future<void> _setPremiumUnlocked(bool unlocked) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('premium_unlocked', unlocked);
  }

  Future<void> restorePurchases() async {
    await _inAppPurchase.restorePurchases();
  }

  ProductDetails? getPremiumProduct() {
    try {
      return _products.firstWhere((product) => product.id == premiumProductId);
    } catch (e) {
      return null;
    }
  }

  String getPremiumPrice() {
    final product = getPremiumProduct();
    return product?.price ?? 'R\$ 10,00';
  }

  void dispose() {
    _subscription.cancel();
  }

  Future<void> debugUnlockPremium() async {
    await _setPremiumUnlocked(true);
    debugPrint('DEBUG: Premium desbloqueado manualmente');
  }

  Future<void> debugResetPremium() async {
    await _setPremiumUnlocked(false);
    debugPrint('DEBUG: Premium resetado');
  }
}
EOF

echo "🧹 Limpando projeto..."
flutter clean

echo "📦 Reinstalando dependências..."
flutter pub get

echo ""
echo "✅ RECONSTRUÇÃO COMPLETA!"
echo ""
echo "📋 Arquivos criados:"
echo "- ✅ lib/main.dart (limpo)"
echo "- ✅ lib/models/game_card.dart (limpo)"  
echo "- ✅ lib/services/ad_service.dart (com Test IDs)"
echo "- ✅ lib/services/purchase_service.dart (limpo)"
echo ""
echo "⚠️ FALTAM apenas 3 arquivos:"
echo "1. lib/screens/home_screen.dart"
echo "2. lib/screens/game_screen.dart" 
echo "3. lib/widgets/game_card_widget.dart"
echo ""
echo "💡 Copie estes 3 arquivos dos artifacts e estará pronto!"
echo "🧪 Teste: flutter run"
