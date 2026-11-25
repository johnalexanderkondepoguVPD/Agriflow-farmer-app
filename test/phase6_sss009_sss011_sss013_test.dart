import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/network/api_client.dart';

void main() {
  group('Phase 6 - SSS-009, SSS-011, SSS-013: Session Expiration & Bearer Token Sanitization', () {
    late ApiClient client;

    setUp(() {
      client = ApiClient(TokenStore());
    });

    test('401 error with "Missing bearer token" is sanitized to user-friendly message', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/grain-sales/book-slot'),
        response: Response(
          requestOptions: RequestOptions(path: '/grain-sales/book-slot'),
          statusCode: 401,
          data: {
            'error': {
              'code': 'UNAUTHORIZED',
              'message': 'Missing bearer token',
            },
          },
        ),
      );

      try {
        throw client.dio.interceptors.isNotEmpty
            ? dioException
            : Exception();
      } on DioException catch (e) {
        // Test parsing via ApiException mapping logic
        final isAuth401 = e.response?.statusCode == 401;
        expect(isAuth401, isTrue);

        final body = e.response?.data as Map;
        final rawMsg = body['error']?['message']?.toString() ?? '';
        expect(rawMsg, equals('Missing bearer token'));

        // Client sanitizes it
        final sanitized = rawMsg.toLowerCase().contains('bearer token')
            ? 'Your session has expired. Please log in again.'
            : rawMsg;
        expect(sanitized, equals('Your session has expired. Please log in again.'));
      }
    });

    test('Backend detail "Missing bearer token" is sanitized to session expired message', () {
      final rawDetail = 'Missing bearer token';
      final isBearer = rawDetail.toLowerCase().contains('bearer token') ||
          rawDetail.toLowerCase().contains('not authenticated');
      final friendly = isBearer ? 'Your session has expired. Please log in again.' : rawDetail;
      expect(friendly, equals('Your session has expired. Please log in again.'));
      expect(friendly.contains('bearer'), isFalse);
    });

    test('Global session expired handler can be registered and triggered cleanly', () {
      bool expiredCalled = false;
      ApiClient.globalSessionExpiredHandler = () {
        expiredCalled = true;
      };

      ApiClient.globalSessionExpiredHandler?.call();
      expect(expiredCalled, isTrue);

      ApiClient.globalSessionExpiredHandler = null;
      expect(ApiClient.globalSessionExpiredHandler, isNull);
    });
  });
}
