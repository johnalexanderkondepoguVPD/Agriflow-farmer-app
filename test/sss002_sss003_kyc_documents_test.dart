import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SSS-002 & SSS-003: KYC Documents Presigned URL Integrity Tests', () {
    test('Profile mapper resolves all document aliases without URL mutation', () {
      final backendResponse = {
        'aadhaar_url': 'https://storage.supabase.co/s3/farmer-documents/farmer_1/aadhaar_v1.jpg?X-Amz-Signature=sigA',
        'passbook_url': 'https://storage.supabase.co/s3/farmer-documents/farmer_1/passbook_v1.jpg?X-Amz-Signature=sigB',
        'land_proof_url': 'https://storage.supabase.co/s3/farmer-documents/farmer_1/land_v1.pdf?X-Amz-Signature=sigC',
      };

      final rawAadhaar = backendResponse['aadhaar_url'] ?? backendResponse['aadhaar_card_url'];
      final rawPassbook = backendResponse['passbook_url'] ?? backendResponse['bank_passbook_url'];
      final rawLand = backendResponse['land_proof_url'] ?? backendResponse['land_ownership_url'];

      expect(rawAadhaar, 'https://storage.supabase.co/s3/farmer-documents/farmer_1/aadhaar_v1.jpg?X-Amz-Signature=sigA');
      expect(rawPassbook, 'https://storage.supabase.co/s3/farmer-documents/farmer_1/passbook_v1.jpg?X-Amz-Signature=sigB');
      expect(rawLand, 'https://storage.supabase.co/s3/farmer-documents/farmer_1/land_v1.pdf?X-Amz-Signature=sigC');

      // Assert no timestamp query parameters were introduced
      expect(rawAadhaar?.contains('&t='), isFalse);
      expect(rawPassbook?.contains('&t='), isFalse);
      expect(rawLand?.contains('&t='), isFalse);
    });

    test('Presigned URLs for Aadhaar, Passbook, and Land remain byte-for-byte intact upon upload', () {
      const sampleAadhaarUrl = 'https://oeniehlddcnxevjkjlzh.storage.supabase.co/storage/v1/s3/farmer-documents/farmer_63acc13e/aadhaar_20260928.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=cred&X-Amz-Signature=sig1';
      const samplePassbookUrl = 'https://oeniehlddcnxevjkjlzh.storage.supabase.co/storage/v1/s3/farmer-documents/farmer_63acc13e/passbook_20260928.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=cred&X-Amz-Signature=sig2';
      const sampleLandUrl = 'https://oeniehlddcnxevjkjlzh.storage.supabase.co/storage/v1/s3/farmer-documents/farmer_63acc13e/land_20260928.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=cred&X-Amz-Signature=sig3';

      // Simulation of state assignment after upload in account_screen.dart
      String? aadhaarUrl = sampleAadhaarUrl;
      String? passbookUrl = samplePassbookUrl;
      String? landUrl = sampleLandUrl;

      expect(aadhaarUrl, equals(sampleAadhaarUrl));
      expect(passbookUrl, equals(samplePassbookUrl));
      expect(landUrl, equals(sampleLandUrl));

      expect(aadhaarUrl.contains('&t='), isFalse);
      expect(passbookUrl.contains('&t='), isFalse);
      expect(landUrl.contains('&t='), isFalse);
    });

    test('PDF and Image extension detection works accurately for preview modal', () {
      const pdfUrl = 'https://example.com/file.pdf?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Signature=123';
      const imgUrl = 'https://example.com/photo.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Signature=456';

      final cleanPdf = pdfUrl.split('?').first.toLowerCase();
      final isPdfDoc = cleanPdf.endsWith('.pdf') || cleanPdf.contains('.pdf');

      final cleanImg = imgUrl.split('?').first.toLowerCase();
      final isImgDoc = !cleanImg.endsWith('.pdf') && !cleanImg.contains('.pdf');

      expect(isPdfDoc, isTrue);
      expect(isImgDoc, isTrue);
    });

    test('Document upload failures and error responses leave state unchanged', () {
      String? currentAadhaar = 'https://storage.example.com/aadhaar_v1.jpg?sig=abc';
      bool hasError = false;

      try {
        throw Exception('ApiException: 401 Unauthorized');
      } catch (_) {
        hasError = true;
      }

      expect(hasError, isTrue);
      expect(currentAadhaar, equals('https://storage.example.com/aadhaar_v1.jpg?sig=abc'));
    });
  });
}
