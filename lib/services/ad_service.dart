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

  // IDs REAIS dos anúncios - SEUS IDs DO ADMOB CONFIGURADOS
  String get _bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-4122012958686248/8729421073'; // Banner Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-4122012958686248/3309567269'; // Banner iOS
    }
    return '';
  }

  String get _interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-4122012958686248/9935395807'; // Intersticial Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-4122012958686248/9683403925'; // Intersticial iOS
    }
    return '';
  }

  String get _appOpenAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-4122012958686248/2009305337'; // App Open Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-4122012958686248/4833567773'; // App Open iOS
    }
    return '';
  }

  // IDs de teste para desenvolvimento - mantenha comentado em produção
  String get _testBannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111'; // Test ID Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716'; // Test ID iOS
    }
    return '';
  }

  String get _testInterstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712'; // Test ID Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910'; // Test ID iOS
    }
    return '';
  }

  String get _testAppOpenAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/3419835294'; // Test ID Android
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/5662855259'; // Test ID iOS
    }
    return '';
  }

  // Flag para alternar entre test IDs e IDs reais
  static const bool _useTestAds = false; // PRODUÇÃO: usando IDs reais configurados

  String get _currentBannerAdUnitId => _useTestAds ? _testBannerAdUnitId : _bannerAdUnitId;
  String get _currentInterstitialAdUnitId => _useTestAds ? _testInterstitialAdUnitId : _interstitialAdUnitId;
  String get _currentAppOpenAdUnitId => _useTestAds ? _testAppOpenAdUnitId : _appOpenAdUnitId;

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
      adUnitId: _currentBannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('✅ Banner ad loaded successfully');
          _isBannerAdLoaded = true;
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('❌ Banner ad failed to load: $error');
          ad.dispose();
          _bannerAd = null;
          _isBannerAdLoaded = false;
          
          // Tentar recarregar após 30 segundos
          Future.delayed(const Duration(seconds: 30), () {
            if (!_isBannerAdLoaded) {
              _loadBannerAd();
            }
          });
        },
        onAdOpened: (ad) {
          debugPrint('📱 Banner ad opened');
        },
        onAdClosed: (ad) {
          debugPrint('📱 Banner ad closed');
        },
        onAdClicked: (ad) {
          debugPrint('👆 Banner ad clicked');
        },
      ),
    );

    await _bannerAd?.load();
  }

  Future<void> _loadInterstitialAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    await InterstitialAd.load(
      adUnitId: _currentInterstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdReady = true;
          debugPrint('✅ Interstitial ad loaded successfully');
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('📺 Interstitial ad showed');
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('📺 Interstitial ad dismissed');
              ad.dispose();
              _isInterstitialAdReady = false;
              _interstitialAd = null;
              _loadInterstitialAd(); // Recarregar novo anúncio
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Interstitial ad failed to show: $error');
              ad.dispose();
              _isInterstitialAdReady = false;
              _interstitialAd = null;
              _loadInterstitialAd(); // Recarregar novo anúncio
            },
            onAdClicked: (ad) {
              debugPrint('👆 Interstitial ad clicked');
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Interstitial ad failed to load: $error');
          _isInterstitialAdReady = false;
          _interstitialAd = null;
          
          // Tentar recarregar após 60 segundos
          Future.delayed(const Duration(seconds: 60), () {
            if (!_isInterstitialAdReady) {
              _loadInterstitialAd();
            }
          });
        },
      ),
    );
  }

  Future<void> _loadAppOpenAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    await AppOpenAd.load(
      adUnitId: _currentAppOpenAdUnitId,
      orientation: AppOpenAd.orientationPortrait,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _isAppOpenAdReady = true;
          debugPrint('✅ App open ad loaded successfully');
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('📱 App open ad showed');
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('📱 App open ad dismissed');
              ad.dispose();
              _isAppOpenAdReady = false;
              _appOpenAd = null;
              _loadAppOpenAd(); // Recarregar novo anúncio
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ App open ad failed to show: $error');
              ad.dispose();
              _isAppOpenAdReady = false;
              _appOpenAd = null;
              _loadAppOpenAd(); // Recarregar novo anúncio
            },
            onAdClicked: (ad) {
              debugPrint('👆 App open ad clicked');
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ App open ad failed to load: $error');
          _isAppOpenAdReady = false;
          _appOpenAd = null;
          
          // Tentar recarregar após 60 segundos
          Future.delayed(const Duration(seconds: 60), () {
            if (!_isAppOpenAdReady) {
              _loadAppOpenAd();
            }
          });
        },
      ),
    );
  }

  Widget getBannerAdWidget() {
    if (_bannerAd != null && _isBannerAdLoaded) {
      return Container(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AdWidget(ad: _bannerAd!),
        ),
      );
    }
    
    // Widget de placeholder quando anúncio não está carregado
    return Container(
      width: 320,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF1E2328),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: const Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white54),
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Carregando...',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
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
      debugPrint('🚫 User has premium - skipping interstitial ad');
      return;
    }

    if (_isInterstitialAdReady && _interstitialAd != null) {
      debugPrint('📺 Showing interstitial ad');
      await _interstitialAd!.show();
    } else {
      debugPrint('⚠️ Interstitial ad not ready, trying to load...');
      _loadInterstitialAd();
    }
  }

  Future<void> showAppOpenAd() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) {
      debugPrint('🚫 User has premium - skipping app open ad');
      return;
    }

    if (_isAppOpenAdReady && _appOpenAd != null) {
      debugPrint('📱 Showing app open ad');
      await _appOpenAd!.show();
    } else {
      debugPrint('⚠️ App open ad not ready, trying to load...');
      _loadAppOpenAd();
    }
  }

  Future<void> onPremiumPurchased() async {
    debugPrint('💎 Premium purchased - disposing all ads');
    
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

  // Método para recarregar todos os anúncios (útil após mudanças de rede)
  Future<void> reloadAllAds() async {
    final isPremium = await PurchaseService.instance.isPremiumUnlocked();
    if (isPremium) return;

    debugPrint('🔄 Reloading all ads...');
    
    await _loadBannerAd();
    await _loadInterstitialAd();
    await _loadAppOpenAd();
  }

  // Getters para status dos anúncios (útil para debug)
  bool get isBannerAdLoaded => _isBannerAdLoaded;
  bool get isInterstitialAdReady => _isInterstitialAdReady;
  bool get isAppOpenAdReady => _isAppOpenAdReady;
  bool get isUsingTestAds => _useTestAds;

  // Método para debug - mostrar status de todos os anúncios
  void debugAdStatus() {
    debugPrint('📊 AD STATUS DEBUG:');
    debugPrint('   Using test ads: $_useTestAds');
    debugPrint('   Banner loaded: $_isBannerAdLoaded');
    debugPrint('   Interstitial ready: $_isInterstitialAdReady');
    debugPrint('   App open ready: $_isAppOpenAdReady');
    debugPrint('   Banner ID: $_currentBannerAdUnitId');
    debugPrint('   Interstitial ID: $_currentInterstitialAdUnitId');
    debugPrint('   App open ID: $_currentAppOpenAdUnitId');
  }

  void dispose() {
    debugPrint('🗑️ Disposing AdService...');
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _appOpenAd?.dispose();
  }
}