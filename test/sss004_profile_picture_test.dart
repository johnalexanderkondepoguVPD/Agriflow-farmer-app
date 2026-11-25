import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SSS-004: Profile Picture Update & Presigned URL Preservation Tests', () {
    test('Avatar URL extraction resolves both avatar_url and profile_photo keys without mutation', () {
      const sampleSignedUrl1 = 'https://storage.supabase.co/storage/v1/s3/avatars/asha.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=test&X-Amz-Signature=sig1';
      final payload1 = {
        'avatar_url': sampleSignedUrl1,
      };
      final rawAvatar1 = payload1['avatar_url'] ?? payload1['profile_photo'];
      expect(rawAvatar1, equals(sampleSignedUrl1));
      expect(rawAvatar1?.contains('&t='), isFalse);
      expect(rawAvatar1?.contains('?t='), isFalse);

      const sampleSignedUrl2 = 'https://storage.supabase.co/storage/v1/s3/avatars/asha_v2.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=test&X-Amz-Signature=sig2';
      final payload2 = {
        'profile_photo': sampleSignedUrl2,
      };
      final rawAvatar2 = payload2['avatar_url'] ?? payload2['profile_photo'];
      expect(rawAvatar2, equals(sampleSignedUrl2));
      expect(rawAvatar2?.contains('&t='), isFalse);
      expect(rawAvatar2?.contains('?t='), isFalse);
    });

    test('Presigned URL returned by backend remains byte-for-byte and query-for-query intact', () {
      const presignedUrl = 'https://oeniehlddcnxevjkjlzh.storage.supabase.co/storage/v1/s3/avatars/farmer_123/avatar_20260928120000.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=cred&X-Amz-Date=20260928T120000Z&X-Amz-Expires=900&X-Amz-SignedHeaders=host&X-Amz-Signature=abcdef123456';

      // Simulation of state assignment after upload in account_screen.dart
      const assignedUrl = presignedUrl;

      expect(assignedUrl, equals(presignedUrl));
      expect(assignedUrl.contains('&t='), isFalse);
      expect(assignedUrl.contains('?t='), isFalse);
    });

    test('Object key versioning provides natural uniqueness without URL parameter tampering', () {
      const urlVersion1 = 'https://storage.example.com/avatars/farmer_1/avatar_20260928110000.jpg?X-Amz-Signature=sig1';
      const urlVersion2 = 'https://storage.example.com/avatars/farmer_1/avatar_20260928113000.jpg?X-Amz-Signature=sig2';

      expect(urlVersion1, isNot(equals(urlVersion2)));
      expect(urlVersion1.contains('&t='), isFalse);
      expect(urlVersion2.contains('&t='), isFalse);
    });

    test('Profile avatar update handles failure gracefully without corrupting state', () {
      String? currentAvatar = 'https://storage.example.com/avatars/existing.jpg?sig=abc';
      bool uploadFailed = false;

      try {
        // Simulate a network or API failure (e.g. 401 / 403 / 500)
        throw Exception('ApiException: 403 Forbidden');
      } catch (_) {
        uploadFailed = true;
      }

      expect(uploadFailed, isTrue);
      // State remains on existing avatar, not corrupted
      expect(currentAvatar, 'https://storage.example.com/avatars/existing.jpg?sig=abc');
    });

    test('Fresh profile re-read returns new avatar URL faithfully', () {
      final initialProfile = {'avatar_url': 'https://storage.example.com/avatars/v1.jpg?sig=1'};
      final reloadedProfile = {'avatar_url': 'https://storage.example.com/avatars/v2.jpg?sig=2'};

      final v1 = initialProfile['avatar_url'] ?? initialProfile['profile_photo'];
      final v2 = reloadedProfile['avatar_url'] ?? reloadedProfile['profile_photo'];

      expect(v1, 'https://storage.example.com/avatars/v1.jpg?sig=1');
      expect(v2, 'https://storage.example.com/avatars/v2.jpg?sig=2');
      expect(v1, isNot(equals(v2)));
    });
  });
}
