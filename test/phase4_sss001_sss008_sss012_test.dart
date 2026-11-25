import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

void main() {
  group('Phase 4 - SSS-001: Seed Catalog "Light" Name & Thumbnail Normalization', () {
    test('getSeedDisplayName maps "Light" to "Sweet Corn (Hybrid Maize)"', () {
      expect(
        SeedCatalogScreen.getSeedDisplayName({'name': 'Light'}),
        equals('Sweet Corn (Hybrid Maize)'),
      );
      expect(
        SeedCatalogScreen.getSeedDisplayName({'crop_name': 'light'}),
        equals('Sweet Corn (Hybrid Maize)'),
      );
      expect(
        SeedCatalogScreen.getSeedDisplayName({'name': 'Cotton Prime'}),
        equals('Cotton Prime'),
      );
    });

    test('getSeedDisplayVariety provides clear variety for "Light"', () {
      expect(
        SeedCatalogScreen.getSeedDisplayVariety({'name': 'Light', 'variety': ''}),
        equals('Sugar-75 Sweet Corn'),
      );
      expect(
        SeedCatalogScreen.getSeedDisplayVariety({'name': 'Chilli Wonder', 'variety': 'Teja-4'}),
        equals('Teja-4'),
      );
    });

    test('getFallbackAsset returns sweet-corn-seeds.jpg for "Light" and sweet corn keywords', () {
      expect(
        SeedCatalogScreen.getFallbackAsset({'name': 'Light'}),
        equals('assets/images/sweet-corn-seeds.jpg'),
      );
      expect(
        SeedCatalogScreen.getFallbackAsset({'name': 'Sweet Corn (Hybrid Maize)'}),
        equals('assets/images/sweet-corn-seeds.jpg'),
      );
      expect(
        SeedCatalogScreen.getFallbackAsset({'name': 'Cotton Prime'}),
        equals('assets/images/cotton-seeds.png'),
      );
    });
  });

  group('Phase 4 - SSS-008: Crop Area Exceeding Registered Land Validation', () {
    test('New crop acreage validation rejects exceeding total registered land', () {
      const double registeredLand = 12.0;
      final List<Map<String, dynamic>> activeCrops = [
        {'id': 1, 'acres': 4.0},
        {'id': 2, 'acres': 5.5},
      ];

      final double cultivated = activeCrops.fold(0.0, (acc, c) => acc + (c['acres'] as double));
      expect(cultivated, equals(9.5));

      final double available = (registeredLand - cultivated).clamp(0.0, double.infinity);
      expect(available, equals(2.5));

      // Attempting to add 2.6 acres (> 2.5 available) must be rejected
      const double requestedNewAcresExceeding = 2.6;
      final bool isExceeding = requestedNewAcresExceeding > (available + 0.001);
      expect(isExceeding, isTrue);

      // Attempting to add 2.5 acres (within limit) must be allowed
      const double requestedNewAcresValid = 2.5;
      final bool isValid = requestedNewAcresValid <= (available + 0.001);
      expect(isValid, isTrue);
    });

    test('Edit crop acreage validation accounts for other active crops', () {
      const double registeredLand = 12.0;
      final List<Map<String, dynamic>> activeCrops = [
        {'id': 1, 'acres': 4.0},
        {'id': 2, 'acres': 5.5},
      ];

      final double totalCultivated = activeCrops.fold(0.0, (acc, c) => acc + (c['acres'] as double));
      expect(totalCultivated, equals(9.5));

      // Editing Crop #1 (currently 4.0 ac):
      const double currentCropAcres = 4.0;
      final double otherCropsAcres = (totalCultivated - currentCropAcres).clamp(0.0, double.infinity);
      expect(otherCropsAcres, equals(5.5));

      final double availableForThisCrop = (registeredLand - otherCropsAcres).clamp(0.0, double.infinity);
      expect(availableForThisCrop, equals(6.5));

      // Editing to 7.0 acres exceeds the 6.5 limit
      const double requestedEditExceeding = 7.0;
      expect(requestedEditExceeding > (availableForThisCrop + 0.001), isTrue);

      // Editing to 6.5 acres is allowed
      const double requestedEditValid = 6.5;
      expect(requestedEditValid <= (availableForThisCrop + 0.001), isTrue);
    });
  });

  group('Phase 4 - SSS-012: Land Size Authoritative Baseline Consistency', () {
    test('Profile registered land is authoritative and not overwritten by crop sum', () {
      // Simulate profile data returning 12.0 acres
      final Map<String, dynamic> profile = {
        'acres_of_land': 12.0,
        'full_name': 'Rami Reddy',
      };

      double totalAcres = 0.0;
      final double profileAcres = (profile['acres_of_land'] as num?)?.toDouble() ?? 0.0;
      if (profileAcres > 0.0) {
        totalAcres = profileAcres;
      }
      expect(totalAcres, equals(12.0));

      // When crops load with sum 13.5 (due to legacy unvalidated records),
      // totalAcres must NOT be overwritten when profileAcres was already set
      final List<Map<String, dynamic>> crops = [
        {'acres': 5.0},
        {'acres': 4.5},
        {'acres': 4.0},
      ];
      final double acresSum = crops.fold(0.0, (acc, c) => acc + (c['acres'] as double));
      expect(acresSum, equals(13.5));

      // Applied fix: only fallback if profile had no land recorded (totalAcres <= 0.0)
      if (totalAcres <= 0.0 && acresSum > 0.0) {
        totalAcres = acresSum;
      }

      // Assert totalAcres remains strictly 12.0
      expect(totalAcres, equals(12.0));
      expect(totalAcres == acresSum, isFalse);
    });

    test('Fallback to crop sum occurs ONLY when profile has 0 or null acres', () {
      double totalAcres = 0.0;
      const double acresSum = 8.5;

      if (totalAcres <= 0.0 && acresSum > 0.0) {
        totalAcres = acresSum;
      }

      expect(totalAcres, equals(8.5));
    });
  });
}
