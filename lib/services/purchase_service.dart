import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'subscription_service.dart';

/// Handles Google Play Billing for the premium upgrade.
///
/// Setup steps before this works:
/// 1. Create a Play Console account and your app entry.
/// 2. In Play Console > Monetize > Subscriptions, create a subscription with
///    product ID matching [_premiumProductId] below.
/// 3. Upload at least one signed AAB to internal testing track.
/// 4. Add yourself as a license tester in Play Console.
class PurchaseService extends ChangeNotifier {
  PurchaseService(this._subscriptions);

  final SubscriptionService _subscriptions;
  final InAppPurchase _iap = InAppPurchase.instance;

  static const String _premiumProductId = 'aria_premium_monthly';

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  List<ProductDetails> _products = const [];
  bool _available = false;
  bool _loading = false;
  String? _error;

  List<ProductDetails> get products => _products;
  bool get isAvailable => _available;
  bool get isLoading => _loading;
  String? get error => _error;
  ProductDetails? get premiumProduct =>
      _products.firstWhere((p) => p.id == _premiumProductId,
          orElse: () => _products.isEmpty
              ? throw StateError('no products')
              : _products.first);

  Future<void> init() async {
    _available = await _iap.isAvailable();
    if (!_available) {
      notifyListeners();
      return;
    }
    _purchaseSub = _iap.purchaseStream.listen(
      _onPurchaseUpdates,
      onError: (e) => debugPrint('purchaseStream error: $e'),
    );
    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    _loading = true;
    notifyListeners();
    final response = await _iap.queryProductDetails({_premiumProductId});
    _products = response.productDetails;
    if (response.error != null) {
      _error = response.error!.message;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> buyPremium() async {
    if (_products.isEmpty) {
      _error = 'No products available. Check Play Console setup.';
      notifyListeners();
      return;
    }
    final product = _products.first;
    final param = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() => _iap.restorePurchases();

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _subscriptions.markPremium(true);
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.error:
        case PurchaseStatus.canceled:
          _error = purchase.error?.message;
          notifyListeners();
          break;
      }
    }
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }
}
