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
