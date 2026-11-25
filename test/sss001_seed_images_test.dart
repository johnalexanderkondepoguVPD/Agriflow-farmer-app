import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

void main() {
  group('SSS-001: Seed Card Image Asset Matching Tests', () {
    const prohibitedAssets = [
      'assets/images/onb_mandi_prices_1784644862143.png',
      'assets/images/onb_track_crop_1784644792435.png',
      'assets/images/onb_weather_water_1784644824818.png',
      'assets/images/onb_farmer_help_1784644890148.png',
      'assets/images/image.png',
      'assets/images/logo.png',
      'assets/images/logo.jpeg',
    ];

    test('Barley resolves to dedicated barley seed asset', () {
      final seed = {
        'name': 'Barley',
        'crop_type': 'paddy', // Even if legacy category is paddy, name resolves accurately
        'variety': null,
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/barley-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });

    test('BPT 5204 Paddy (Samba Mahsuri) resolves to dedicated paddy seed asset', () {
      final seed = {
        'name': 'BPT 5204 Paddy (Samba Mahsuri)',
        'crop_type': 'Rice',
        'variety': 'Fine Grain',
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/paddy-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });

    test('HD-2967 Wheat resolves to dedicated wheat seed asset', () {
      final seed = {
        'name': 'HD-2967 Wheat',
        'crop_type': 'Wheat',
        'variety': 'Rust Resistant',
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/wheat-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });

    test('IR-36 Rice resolves to dedicated paddy/rice seed asset', () {
      final seed = {
        'name': 'IR-36 Rice',
        'crop_type': 'Rice',
        'variety': 'High Yield',
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/paddy-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });

    test('Confirmed Sweet Corn record resolves to dedicated sweet corn asset', () {
      final seed = {
        'name': 'Sweet Corn (Hybrid Maize)',
        'crop_type': 'Maize',
        'variety': 'Sugar-75 Sweet Corn',
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/sweet-corn-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });

    test('Legacy "light" test label safely resolves to sweet corn asset rather than logo', () {
      final seed = {
        'name': 'light',
        'crop_type': 'hybrid',
        'variety': null,
      };
      final asset = SeedCatalogScreen.getFallbackAsset(seed);
      expect(asset, 'assets/images/sweet-corn-seeds.jpg');
      expect(prohibitedAssets.contains(asset), isFalse);
    });
  });
}
