/// Shared form field validators used across Login, Buying Seeds, Crops,
/// Warehouse Slot Booking, and Account (Personal, Agricultural, Bank) forms.
class FormValidators {
  FormValidators._();

  static final RegExp _indianMobileRegex = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _hasLetterRegex = RegExp(r'\p{L}', unicode: true);
  static final RegExp _disallowedNameCharsRegex =
      RegExp(r'[0-9!@#$%^&*+=<>?/\\|~`{}\[\]]');
  static final RegExp _digitsOnlyAccountRegex = RegExp(r'^\d{9,18}$');
  static final RegExp _ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final RegExp _upiRegex = RegExp(r'^[a-zA-Z0-9.\-_]{2,}@[a-zA-Z0-9]{2,}$');
  static final RegExp _isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Normalizes a mobile number input by removing spaces, hyphens, and parentheses.
  static String normalizeMobileInput(String raw) {
    return raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');
  }

  /// Parses strict `YYYY-MM-DD` dates without silent month/day overflow.
  static DateTime? parseIsoDate(String raw) {
    final trimmed = raw.trim();
    if (!_isoDateRegex.hasMatch(trimmed)) return null;
    final parts = trimmed.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  /// Date-only comparison helper.
  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  // ── 1. Login Form ────────────────────────────────────────────────────────

  static String? validateLoginMobile(String raw) {
    final normalized = normalizeMobileInput(raw);
    if (normalized.isEmpty) {
      return 'Please enter your mobile number.';
    }
    if (!RegExp(r'^\d+$').hasMatch(normalized)) {
      return 'Mobile number should contain only digits.';
    }
    if (!_indianMobileRegex.hasMatch(normalized)) {
      return 'Enter a valid 10-digit mobile number (starting with 6–9).';
    }
    return null;
  }

  static String? validateLoginPassword(String raw) {
    if (raw.isEmpty) {
      return 'Please enter your password.';
    }
    if (raw.trim().isEmpty) {
      return 'Password cannot be only spaces.';
    }
    if (raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  // ── 2. Buying Seeds Form ─────────────────────────────────────────────────

  static String? validateSeedPurchase({
    required int quantityKg,
    required int? availableStockKg,
    required String pickupDate,
    required String warehouse,
    DateTime? now,
  }) {
    final stockErr = validateSeedQuantity(
      quantityKg: quantityKg,
      availableStockKg: availableStockKg,
    );
    if (stockErr != null) return stockErr;

    final dateErr = validateFutureOrTodayDate(
      pickupDate,
      fieldLabel: 'Pickup date',
      now: now,
    );
    if (dateErr != null) return dateErr;

    if (warehouse.trim().isEmpty) {
      return 'Please select a pickup warehouse.';
    }
    return null;
  }

  static String? validateSeedQuantity({
    required int quantityKg,
    required int? availableStockKg,
  }) {
    if (availableStockKg != null && availableStockKg <= 0) {
      return 'This seed variety is currently out of stock.';
    }
    if (quantityKg < 1) {
      return 'Quantity must be at least 1 kg.';
    }
    if (availableStockKg != null && quantityKg > availableStockKg) {
      return 'Only $availableStockKg kg available in stock.';
    }
    if (quantityKg > 50) {
      return 'Maximum 50 kg allowed per order.';
    }
    return null;
  }

  static String? validateFutureOrTodayDate(
    String raw, {
    required String fieldLabel,
    DateTime? now,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return '$fieldLabel is required.';
    }
    final parsed = parseIsoDate(trimmed);
    if (parsed == null) {
      return 'Please select a valid $fieldLabel (YYYY-MM-DD).';
    }
    final today = dateOnly(now ?? DateTime.now());
    if (parsed.isBefore(today)) {
      return '$fieldLabel cannot be in the past.';
    }
    return null;
  }

  // ── 3. Adding Crops Form ─────────────────────────────────────────────────

  static String? validateCustomCropName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Please enter the custom crop variety name.';
    }
    if (trimmed.length < 2) {
      return 'Crop name must be at least 2 characters.';
    }
    if (trimmed.length > 60) {
      return 'Crop name cannot exceed 60 characters.';
    }
    if (!_hasLetterRegex.hasMatch(trimmed)) {
      return 'Crop name must include letters.';
    }
    return null;
  }

  static String? validateCropAcreage({
    required String raw,
    required double totalLandAcres,
    required double availableAcres,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Acreage is required.';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Enter a valid numeric acreage.';
    }
    if (parsed <= 0) {
      return 'Acreage must be greater than 0.';
    }
    if (parsed > 10000) {
      return 'Acreage cannot exceed 10,000 acres.';
    }
    if (totalLandAcres > 0 && parsed > availableAcres + 0.0001) {
      if (availableAcres <= 0.0001) {
        return 'No available land remaining. Harvest a crop or increase total land first.';
      }
      return 'Exceeds remaining available land (${availableAcres.toStringAsFixed(1)} ac).';
    }
    return null;
  }

  static String? validateSowingDate(String raw, {DateTime? now}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Sowing date is required.';
    }
    final parsed = parseIsoDate(trimmed);
    if (parsed == null) {
      return 'Select a valid sowing date (YYYY-MM-DD).';
    }
    final current = dateOnly(now ?? DateTime.now());
    final maxAllowed = current.add(const Duration(days: 365));
    if (parsed.year < 2000 || parsed.isAfter(maxAllowed)) {
      return 'Enter a realistic sowing date.';
    }
    return null;
  }

  static String? validateOptionalPlotLocation(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 2) {
      return 'Plot location must be at least 2 characters or left blank.';
    }
    if (trimmed.length > 100) {
      return 'Plot location cannot exceed 100 characters.';
    }
    return null;
  }

  // ── 4. Warehouse Booking Slot Form ───────────────────────────────────────

  static String? validateWarehouseBookingQty({
    required String raw,
    required double availableCapacityKg,
  }) {
    if (availableCapacityKg <= 0) {
      return 'Selected warehouse has no available capacity.';
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Estimated quantity is required.';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Enter a valid numeric quantity in kg.';
    }
    if (parsed <= 0) {
      return 'Quantity must be greater than 0 kg.';
    }
    if (parsed > availableCapacityKg) {
      return 'Cannot exceed warehouse available capacity (${availableCapacityKg.round()} kg).';
    }
    return null;
  }

  static String? validateOriginFarmAddress(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Origin farm address is required.';
    }
    if (trimmed.length < 4) {
      return 'Please enter a valid origin address (min 4 characters).';
    }
    if (trimmed.length > 200) {
      return 'Origin address cannot exceed 200 characters.';
    }
    return null;
  }

  // ── 5. Personal Information Form ─────────────────────────────────────────

  static String? validateFullName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Full Name is required.';
    }
    if (trimmed.length < 2) {
      return 'Full Name must be at least 2 characters.';
    }
    if (trimmed.length > 80) {
      return 'Full Name cannot exceed 80 characters.';
    }
    if (_disallowedNameCharsRegex.hasMatch(trimmed) ||
        !_hasLetterRegex.hasMatch(trimmed)) {
      return 'Enter a valid name using letters (no numbers or symbols).';
    }
    return null;
  }

  static String? validateOptionalLocation(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 2) {
      return 'Location must be at least 2 characters.';
    }
    if (trimmed.length > 100) {
      return 'Location cannot exceed 100 characters.';
    }
    return null;
  }

  static String? validateOptionalFullAddress(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 5) {
      return 'Full address must be at least 5 characters.';
    }
    if (trimmed.length > 250) {
      return 'Full address cannot exceed 250 characters.';
    }
    return null;
  }

  // ── 6. Agricultural Details Form ─────────────────────────────────────────

  static String? validateOptionalCropField(
    String raw, {
    String fieldLabel = 'Crop name',
    String? otherCropToCompare,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 2) {
      return '$fieldLabel must be at least 2 characters.';
    }
    if (trimmed.length > 60) {
      return '$fieldLabel cannot exceed 60 characters.';
    }
    if (!_hasLetterRegex.hasMatch(trimmed)) {
      return '$fieldLabel must contain letters.';
    }
    if (otherCropToCompare != null &&
        otherCropToCompare.trim().isNotEmpty &&
        trimmed.toLowerCase() == otherCropToCompare.trim().toLowerCase()) {
      return 'Secondary crop should differ from Primary crop.';
    }
    return null;
  }

  // ── 7. Bank Details Form ─────────────────────────────────────────────────

  static String? validateBankName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Bank name is required.';
    }
    if (trimmed.length < 2) {
      return 'Please enter a valid bank name.';
    }
    if (trimmed.length > 80) {
      return 'Bank name cannot exceed 80 characters.';
    }
    if (!_hasLetterRegex.hasMatch(trimmed)) {
      return 'Bank name must include letters.';
    }
    return null;
  }

  static String? validateBankAccountNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Account number is required.';
    }
    if (trimmed.contains('*')) {
      return 'Please enter your full unmasked account number.';
    }
    if (!_digitsOnlyAccountRegex.hasMatch(trimmed)) {
      return 'Account number must contain 9–18 digits.';
    }
    return null;
  }

  static String? validateConfirmAccountNumber({
    required String accountNumber,
    required String confirmAccountNumber,
  }) {
    final acc = accountNumber.trim();
    final confirmAcc = confirmAccountNumber.trim();
    if (confirmAcc.isEmpty) {
      return 'Please re-enter your account number.';
    }
    if (acc != confirmAcc) {
      return 'Account numbers do not match.';
    }
    return null;
  }

  static String? validateIfscCode(String raw) {
    final normalized = raw.trim().toUpperCase();
    if (normalized.isEmpty) {
      return 'IFSC code is required.';
    }
    if (!_ifscRegex.hasMatch(normalized)) {
      return 'Enter a valid 11-character IFSC code (e.g. SBIN0001234).';
    }
    return null;
  }

  static String? validateOptionalUpiId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length > 80 || !_upiRegex.hasMatch(trimmed)) {
      return 'Please enter a valid UPI ID (e.g. yourname@upi).';
    }
    return null;
  }
}
