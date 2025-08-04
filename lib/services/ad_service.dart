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
