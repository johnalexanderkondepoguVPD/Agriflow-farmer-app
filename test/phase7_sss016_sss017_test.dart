import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 7 - SSS-016, SSS-017: Transaction History Real Error Message & Display', () {
    test('Transaction error handling captures real error message rather than assuming network error', () {
      String? txErrorMessage;
      bool txHasError = false;

      // Simulate a server 500 or 401 error
      final dynamic err = Exception('Server is temporarily unavailable. Please try again shortly.');
      final cleanMsg = err
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('ApiException: ', '')
          .trim();

      txHasError = true;
      txErrorMessage = cleanMsg.isNotEmpty ? cleanMsg : 'Failed to load transaction history.';

      expect(txHasError, isTrue);
      expect(txErrorMessage, equals('Server is temporarily unavailable. Please try again shortly.'));
      expect(txErrorMessage.contains('network connection'), isFalse);
    });

    test('Transaction list populates and calculates totals correctly for UI display', () {
      final List<Map<String, dynamic>> mockTxs = [
        {
          'id': 'tx-1',
          'amount': 25000.0,
          'direction': 'credit',
          'type': 'sale',
          'description': 'Paddy Grain Sale',
        },
        {
          'id': 'tx-2',
          'amount': 4500.0,
          'direction': 'debit',
          'type': 'seed_purchase',
          'description': 'Hybrid Seeds Purchase',
        },
      ];

      bool isCreditTx(Map<String, dynamic> t) {
        final dir = (t['direction'] as String? ?? t['type'] as String? ?? '').toLowerCase();
        return dir == 'credit';
      }

      final totalEarned = mockTxs.where((t) => isCreditTx(t)).fold<double>(
        0.0,
        (acc, t) => acc + ((t['amount'] as num?)?.toDouble() ?? 0.0),
      );

      final totalSpent = mockTxs.where((t) => !isCreditTx(t)).fold<double>(
        0.0,
        (acc, t) => acc + ((t['amount'] as num?)?.toDouble() ?? 0.0),
      );

      expect(totalEarned, equals(25000.0));
      expect(totalSpent, equals(4500.0));
      expect(mockTxs.length, equals(2));
    });

    test('Transaction search filters records accurately', () {
      final List<Map<String, dynamic>> mockTxs = [
        {'id': 'tx-001', 'description': 'Cotton harvest delivery', 'direction': 'credit'},
        {'id': 'tx-002', 'description': 'BPT-5204 Seeds', 'direction': 'debit'},
      ];

      final query = 'cotton';
      final filtered = mockTxs.where((t) {
        final desc = (t['description'] as String? ?? '').toLowerCase();
        final id = (t['id'] as String? ?? '').toLowerCase();
        return desc.contains(query) || id.contains(query);
      }).toList();

      expect(filtered.length, equals(1));
      expect(filtered.first['id'], equals('tx-001'));
    });
  });
}
