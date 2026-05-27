/// Stub AdsService — ads are temporarily disabled due to AGP 9 / google_mobile_ads
/// incompatibility. All methods are no-ops. The class shape is preserved so
/// the rest of the app continues to compile. Re-enable by restoring the
/// google_mobile_ads dependency in pubspec.yaml and the original implementation.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  String get bannerUnitId => '';
  String get interstitialUnitId => '';

  Future<void> init() async {}
  Future<void> showInterstitial() async {}
}
