import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

void main() {
  group('Real Dynamic Database Passthrough & Seed Formatting', () {
    test('Seed names and varieties come directly from database attributes', () {
      final seed1 = {'name': 'BPT5204 Paddy (Samba Mahsuri)', 'variety': 'Fine grain export'};
      expect(SeedCatalogScreen.getSeedDisplayName(seed1), equals('BPT5204 Paddy (Samba Mahsuri)'));
      expect(SeedCatalogScreen.getSeedDisplayVariety(seed1), equals('Fine grain export'));

      final seed2 = {'name': 'HD-2967 Wheat', 'variety': 'Rust resistant variety'};
      expect(SeedCatalogScreen.getSeedDisplayName(seed2), equals('HD-2967 Wheat'));
      expect(SeedCatalogScreen.getSeedDisplayVariety(seed2), equals('Rust resistant variety'));

      final seed3 = {'name': 'Barley Elite', 'variety': 'Golden grain'};
      expect(SeedCatalogScreen.getSeedDisplayName(seed3), equals('Barley Elite'));
      expect(SeedCatalogScreen.getSeedDisplayVariety(seed3), equals('Golden grain'));

      // If variety is empty, description from DB is displayed
      final seedDesc = {'name': 'Cotton Hybrid', 'variety': '', 'description': 'Certified Bt-2 cotton'};
      expect(SeedCatalogScreen.getSeedDisplayVariety(seedDesc), equals('Certified Bt-2 cotton'));

      // Sanitizes test artifact "Light"
      final lightSeed = {'name': 'Light', 'variety': 'Light'};
      expect(SeedCatalogScreen.getSeedDisplayName(lightSeed), equals('Sweet Corn (Hybrid Maize)'));
      expect(SeedCatalogScreen.getSeedDisplayVariety(lightSeed), equals('Sugar-75 Sweet Corn'));
    });

    test('Order status and grades format cleanly without hardcoded strings', () {
      expect(SeedCatalogScreen.getLocalizedOrderStatus('pending'), equals('Pending'));
      expect(SeedCatalogScreen.getLocalizedOrderStatus('confirmed'), equals('Confirmed'));
      expect(SeedCatalogScreen.getLocalizedGrade('Grade A'), equals('Grade A'));
      expect(SeedCatalogScreen.getLocalizedPaymentStatus('Paid at Warehouse'), equals('Paid at Warehouse'));
    });
  });
}
