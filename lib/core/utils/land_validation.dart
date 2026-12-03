import 'package:flutter/widgets.dart';

/// Shared landholding, cultivation, and available acreage rules used across
/// Crops and Account profile editing screens.
class LandValidation {
  LandValidation._();

  static const double _eps = 0.0001;

  static const Set<String> _inactiveStatuses = {
    'harvest',
    'harvested',
    'sold',
    'completed',
    'closed',
    'failed',
    'cancelled',
    'canceled',
  };

  /// Returns true when the crop is actively occupying land under cultivation.
  ///
  /// Crops marked Harvest/Harvested/Sold/Completed/Closed/Failed/Cancelled
  /// (or with 100% lifecycle progress) release their acreage back to available land.
  static bool isCropUnderCultivation(Map<String, dynamic> crop) {
    final lifecycle = (crop['lifecycle_status'] ?? crop['lifecycleStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (_inactiveStatuses.contains(lifecycle) || lifecycle.contains('harvest')) {
      return false;
    }

    final status = (crop['status'] ?? '').toString().trim().toLowerCase();
    if (_inactiveStatuses.contains(status) || status.contains('harvest')) {
      return false;
    }

    final stage = (crop['stage'] ?? '').toString().trim().toLowerCase();
    if (_inactiveStatuses.contains(stage) || stage.contains('harvest')) {
      return false;
    }

    final progressPct = (crop['stage_progress_percent'] as num?)?.toDouble();
    if (progressPct != null && progressPct >= 100.0) {
      return false;
    }

    return true;
  }

  /// Sums acreage across crops that are actively under cultivation.
  static double calculateCultivatedAcres(List<Map<String, dynamic>> crops) {
    return crops.fold<double>(0.0, (acc, c) {
      if (!isCropUnderCultivation(c)) return acc;
      final acres = (c['acres'] as num?)?.toDouble() ?? 0.0;
      return acres > 0 ? acc + acres : acc;
    });
  }

  /// Sums acreage across harvested or otherwise completed/inactive crops.
  static double calculateHarvestedAcres(List<Map<String, dynamic>> crops) {
    return crops.fold<double>(0.0, (acc, c) {
      if (isCropUnderCultivation(c)) return acc;
      final acres = (c['acres'] as num?)?.toDouble() ?? 0.0;
      return acres > 0 ? acc + acres : acc;
    });
  }

  /// Computes remaining unallocated landholding in acres (clamped at >= 0).
  static double calculateAvailableAcres(double totalLand, double cultivatedAcres) {
    final remaining = totalLand - cultivatedAcres;
    return remaining > 0.0 ? remaining : 0.0;
  }

  /// Formats acreage cleanly without trailing `.0` for whole numbers.
  static String formatAcres(double acres) {
    if ((acres - acres.roundToDouble()).abs() < 0.05) {
      return acres.round().toString();
    }
    return acres.toStringAsFixed(1);
  }

  /// Validates an attempted update to total registered landholding (`acres_of_land`).
  ///
  /// Rejects invalid values and prevents reducing total land below
  /// currently active [cultivatedAcres]. Increasing land or reducing down to at least
  /// [cultivatedAcres] (e.g. after crops are harvested) is permitted.
  static String? validateTotalLandUpdate({
    required double? enteredAcres,
    required double cultivatedAcres,
    BuildContext? context,
  }) {
    final lang = context != null ? (Localizations.maybeLocaleOf(context)?.languageCode ?? 'en') : 'en';

    if (enteredAcres == null || enteredAcres <= 0 || enteredAcres > 10000) {
      if (lang == 'te') {
        return 'సరైన భూమి విస్తీర్ణం నమోదు చేయండి (0 కంటే ఎక్కువ, 10,000 ఎకరాల లోపు).';
      }
      if (lang == 'hi') {
        return 'कृपया मान्य भूमि आकार दर्ज करें (0 से अधिक, 10,000 एकड़ तक)।';
      }
      return 'Please enter a valid land size (greater than 0 up to 10,000 acres).';
    }

    if (cultivatedAcres > 0.0 && (enteredAcres + _eps) < cultivatedAcres) {
      final cultStr = formatAcres(cultivatedAcres);
      if (lang == 'te') {
        return '$cultStr ఎకరాలు ప్రస్తుతం సాగులో ఉన్నాయి, కాబట్టి $cultStr ఎకరాల కంటే తక్కువగా మార్చలేరు.';
      }
      if (lang == 'hi') {
        return '$cultStr एकड़ अभी खेती में हैं, इसलिए कुल भूमि को $cultStr एकड़ से कम नहीं किया जा सकता।';
      }
      return '$cultStr acres are under cultivation, so you cannot reduce total land below $cultStr acres.';
    }

    return null;
  }
}
