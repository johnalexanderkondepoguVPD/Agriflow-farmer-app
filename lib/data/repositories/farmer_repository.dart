import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/services/notification_service.dart';

class FarmerUser {
  FarmerUser({
    required this.id,
    this.name,
    this.phone,
    this.email,
    this.role,
    this.status,
  });

  final String id;
  final String? name;
  final String? phone;
  final String? email;
  final String? role;
  final String? status;

  factory FarmerUser.fromJson(Map<String, dynamic> json) {
    return FarmerUser(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      role: json['role'] as String?,
      status: json['status'] as String?,
    );
  }
}

class FarmerAuthResponse {
  FarmerAuthResponse({
    this.user,
    this.farmerProfile,
    this.accessToken,
    this.refreshToken,
  });

  final FarmerUser? user;
  final Map<String, dynamic>? farmerProfile;
  final String? accessToken;
  final String? refreshToken;
}

class FarmerRepository {
  FarmerRepository({ApiClient? client})
      : _tokens = TokenStore(),
        _client = client ?? ApiClient(TokenStore()) {
    NotificationService().setRepository(this);
  }

  final TokenStore _tokens;
  final ApiClient _client;

  static FarmerUser? _cachedUser;
  static Map<String, dynamic>? _cachedProfile;

  FarmerUser? get currentUser => _cachedUser;

  Future<bool> hasValidToken() async {
    final token = await _tokens.access;
    return token != null && token.isNotEmpty;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AUTHENTICATION
  // ─────────────────────────────────────────────────────────────────────────

  Future<FarmerAuthResponse> signInWithMobileOrEmail(
    String phoneOrEmail,
    String password,
  ) async {
    final cleanPhone = phoneOrEmail.trim();

    final data = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/auth/login', data: {
        'phone': cleanPhone,
        'password': password,
      }),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    final accessToken = data['access_token'] as String? ?? '';
    final refreshToken = data['refresh_token'] as String? ?? '';
    await _tokens.save(accessToken, refreshToken);

    if (data['user'] != null) {
      _cachedUser = FarmerUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    }
    if (data['farmer_profile'] != null) {
      _cachedProfile = Map<String, dynamic>.from(data['farmer_profile'] as Map);
    }

    // Clear any previous farmer's cached notifications/token state before binding the new session
    NotificationService().onSignOut();
    // Immediately complete FCM registration handshake for this authenticated farmer
    unawaited(NotificationService().registerTokenWithBackend(force: true));
    unawaited(NotificationService().refreshNotifications());

    return FarmerAuthResponse(
      user: _cachedUser,
      farmerProfile: _cachedProfile,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<bool> restoreSession() async {
    try {
      final token = await _tokens.access;
      final refresh = await _tokens.refresh;
      if (token == null && refresh == null) return false;

      final profile = await getFarmerProfile();
      if (profile != null) {
        // Authenticated session restored — register FCM token & refresh live count
        unawaited(NotificationService().registerTokenWithBackend());
        unawaited(NotificationService().refreshNotifications());
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> signOut({String? fcmToken}) async {
    final tokenToUnregister =
        (fcmToken != null && fcmToken.isNotEmpty) ? fcmToken : NotificationService().currentToken;
    try {
      if (tokenToUnregister != null && tokenToUnregister.isNotEmpty) {
        await _client.call(
          (d) => d.post('/auth/logout', data: {'fcm_token': tokenToUnregister}),
          (_) => null,
        );
      } else {
        await _client.call(
          (d) => d.post('/auth/logout'),
          (_) => null,
        );
      }
    } catch (_) {}
    NotificationService().onSignOut();
    _cachedUser = null;
    _cachedProfile = null;
    await _tokens.clear();

    // Clean up cached financial PDF statements and exports on logout to protect farmer privacy
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      if (await docsDir.exists()) {
        final entries = docsDir.listSync();
        for (final entry in entries) {
          if (entry is File) {
            final filename = entry.uri.pathSegments.isNotEmpty
                ? entry.uri.pathSegments.last
                : '';
            if (filename.startsWith('Invoice_') ||
                filename.startsWith('Transaction_Statement_') ||
                filename.startsWith('Transactions_')) {
              await entry.delete();
            }
          }
        }
      }
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PROFILE & IDENTITY
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getFarmerProfile() async {
    try {
      final data = await _client.call<Map<String, dynamic>>(
        (d) => d.get('/profile'),
        (j) => Map<String, dynamic>.from(j as Map),
      );
      _cachedProfile = data;
      if (data['name'] != null || data['phone'] != null) {
        _cachedUser = FarmerUser(
          id: data['farmer_id']?.toString() ?? '',
          name: data['name'] as String?,
          phone: data['phone'] as String?,
          email: data['email'] as String?,
          status: data['status'] as String?,
        );
      }
      return data;
    } catch (e) {
      return _cachedProfile;
    }
  }

  Future<dynamic> getFarmerId() async {
    if (_cachedProfile != null && _cachedProfile!['farmer_id'] != null) {
      return _cachedProfile!['farmer_id'];
    }
    final profile = await getFarmerProfile();
    return profile?['farmer_id'];
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> updates) async {
    const allowedKeys = {
      'name',
      'alternate_phone',
      'email',
      'gender',
      'date_of_birth',
      'farm_name',
      'address',
      'village',
      'mandal',
      'district',
      'state',
      'pincode',
      'crop_address',
      'acres_of_land',
      'soil_type',
      'irrigation_type',
      'primary_crop',
      'secondary_crop',
      'preferred_language',
    };

    final payload = <String, dynamic>{};
    for (final entry in updates.entries) {
      if (allowedKeys.contains(entry.key) && entry.value != null) {
        payload[entry.key] = entry.value;
      }
    }

    final updated = await _client.call<Map<String, dynamic>>(
      (d) => d.patch('/profile', data: payload),
      (j) => Map<String, dynamic>.from(j as Map),
    );
    _cachedProfile = updated;
    return updated;
  }

  Future<void> requestBankChange({
    dynamic farmerId,
    required String bankName,
    required String accountNumber,
    required String ifscCode,
    String? upiId,
  }) async {
    final payload = <String, dynamic>{
      'bank_name': bankName.trim(),
      'account_number': accountNumber.trim(),
      'ifsc_code': ifscCode.trim().toUpperCase(),
    };
    if (upiId != null && upiId.trim().isNotEmpty) {
      payload['upi_id'] = upiId.trim();
    }
    await _client.call(
      (d) => d.post('/profile/bank-request', data: payload),
      (_) => null,
    );
  }

  Future<List<Map<String, dynamic>>> getBankRequests({
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final pageRes = await _client.page<Map<String, dynamic>>(
        (d) => d.get('/profile/bank-requests', queryParameters: {'page': page, 'page_size': pageSize}),
        (item) => item,
      );
      return pageRes.items;
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> requestPersonalChange({
    required String name,
    String? district,
    String? village,
    String? address,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
    };
    if (district != null && district.trim().isNotEmpty) {
      payload['district'] = district.trim();
    }
    if (village != null && village.trim().isNotEmpty) {
      payload['village'] = village.trim();
    }
    if (address != null && address.trim().isNotEmpty) {
      payload['address'] = address.trim();
    }
    return _client.call<Map<String, dynamic>>(
      (d) => d.post('/profile/personal-request', data: payload),
      (j) => Map<String, dynamic>.from(j as Map),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DASHBOARD & MARKET
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboard([dynamic farmerId]) async {
    final data = await _client.call<Map<String, dynamic>>(
      (d) => d.get('/dashboard'),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    // Provide dual camelCase & snake_case compatibility for screens
    final activeCount = data['active_crops_count'] ?? 0;
    final acres = (data['total_acres'] as num?)?.toDouble() ?? 0.0;
    final pending = data['pending_bookings'] ?? 0;
    final earnings = (data['recent_earnings'] as num?)?.toDouble() ?? 0.0;

    data['activeCropsCount'] = activeCount;
    data['totalAcres'] = acres;
    data['pendingBookings'] = pending;
    data['recentEarnings'] = earnings;

    // Convert recent_orders to deliveries & purchases if screen expects them
    final orders = (data['recent_orders'] as List?) ?? [];
    data['upcomingDeliveries'] = orders.where((o) => o['type'] == 'grain_booking').toList();
    data['purchases'] = orders.where((o) => o['type'] == 'seed_purchase').toList();

    return data;
  }

  Future<List<Map<String, dynamic>>> getMarketRates() async {
    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/market-rates'),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SEED CATALOG & PURCHASES
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getSeeds({
    String? q,
    String? cropType,
    double? minPrice,
    double? maxPrice,
    String? warehouseId,
    bool inStockOnly = false,
  }) async {
    final qParams = <String, dynamic>{
      if (q != null && q.isNotEmpty) 'q': q,
      if (cropType != null && cropType != 'All') 'crop_type': cropType,
      if (minPrice != null) 'min_price': minPrice,
      if (maxPrice != null) 'max_price': maxPrice,
      if (warehouseId != null) 'warehouse_id': warehouseId,
      'in_stock_only': inStockOnly,
    };

    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/seeds', queryParameters: qParams),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<Map<String, dynamic>> purchaseSeeds({
    required String seedId,
    required double quantityKg,
    String grade = 'A',
    String? warehouseId,
    DateTime? pickupDate,
  }) async {
    final payload = <String, dynamic>{
      'seed_id': seedId,
      'quantity_kg': quantityKg,
      'grade': grade,
      if (warehouseId != null) 'warehouse_id': warehouseId,
      if (pickupDate != null)
        'pickup_date': pickupDate.toIso8601String().substring(0, 10),
      'payment_method': 'warehouse',
    };

    final idempotencyKey =
        '${DateTime.now().microsecondsSinceEpoch}-${seedId.hashCode}';
    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post(
        '/seeds/purchase',
        data: payload,
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    // Refresh live in-app notifications and unread badge immediately
    unawaited(NotificationService().refreshNotifications());

    return {
      'success': true,
      'orderId': res['order_id'] ?? res['invoice_number'],
      'invoiceNumber': res['invoice_number'],
      'message': 'Order placed successfully!',
      ...res,
    };
  }

  Future<Map<String, dynamic>> purchaseSeedsV2({
    dynamic farmerId,
    required String seedId,
    required double quantityKg,
    required double unitPrice,
    required double totalAmount,
    required String grade,
    required String warehouse,
    required String pickupDate,
    dynamic warehouseId,
  }) async {
    DateTime? pDate;
    if (pickupDate.isNotEmpty) {
      pDate = DateTime.tryParse(pickupDate);
    }

    return await purchaseSeeds(
      seedId: seedId,
      quantityKg: quantityKg,
      grade: grade,
      warehouseId: warehouseId?.toString(),
      pickupDate: pDate,
    );
  }

  Future<List<Map<String, dynamic>>> getSeedPurchases([dynamic farmerId]) async {
    final page = await _client.page<Map<String, dynamic>>(
      (d) => d.get('/seeds/purchases', queryParameters: {'page': 1, 'page_size': 50}),
      (item) => item,
    );
    return page.items;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CROPS & INSPECTIONS
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async {
    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/crops'),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> getVisits([dynamic farmerId]) async {
    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/crops/visits'),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<Map<String, dynamic>> addCrop({
    dynamic farmerId,
    required String cropType,
    required double acres,
    required String sowingDate,
    String? harvestDate,
    String? location,
    String? status,
  }) async {
    final payload = <String, dynamic>{
      'crop_name': location != null && location.isNotEmpty ? location : '$cropType Field',
      'crop_type': cropType,
      'acres': acres,
      'sowing_date': sowingDate,
      if (harvestDate != null && harvestDate.isNotEmpty) 'harvest_date': harvestDate,
      'status': status ?? 'Sowing',
      if (location != null && location.isNotEmpty) 'notes': location,
    };

    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/crops', data: payload),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    return res['crop'] != null
        ? Map<String, dynamic>.from(res['crop'] as Map)
        : res;
  }

  Future<Map<String, dynamic>> updateCrop({
    required dynamic cropId,
    required Map<String, dynamic> updates,
  }) async {
    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.patch('/crops/$cropId', data: updates),
      (j) => Map<String, dynamic>.from(j as Map),
    );
    return res;
  }

  Future<void> deleteCrop(dynamic cropId, {required String reason}) async {
    // SSS-007: Crops are read-only / immutable once registered
    throw UnsupportedError('Crop modification/deletion is restricted for farmers.');
  }

  Future<List<Map<String, dynamic>>> getCropInspections(dynamic cropId) async {
    try {
      return await _client.call<List<Map<String, dynamic>>>(
        (d) => d.get('/crops/$cropId/inspections'),
        (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> submitCropInspection({
    dynamic farmerId,
    required dynamic cropId,
    required File imageFile,
    String? notes,
  }) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imageFile.path,
        contentType: DioMediaType.parse('image/jpeg'),
      ),
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });

    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/crops/$cropId/scan', data: formData),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    return {
      'success': true,
      'inspection': res['inspection'] ?? res,
      'imageUrl': res['image_url'],
      'message': 'Inspection scan submitted successfully for review.',
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WAREHOUSES & BOOKINGS
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getWarehouses() async {
    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/warehouses'),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> getWarehouseSlots(
    dynamic warehouseId, {
    String? date,
  }) async {
    final q = date != null && date.isNotEmpty ? {'date': date} : null;
    return await _client.call<List<Map<String, dynamic>>>(
      (d) => d.get('/warehouses/$warehouseId/slots', queryParameters: q),
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<Map<String, dynamic>> bookDeliverySlot({
    dynamic farmerId,
    required dynamic warehouseId,
    required String grainType,
    required double quantityKg,
    required String bookingDate,
    String? deliveryAddress,
    String? warehouseSlotId,
    String? cropId,
    String? grainSaleId,
    String? vehicleNumber,
    String? notes,
  }) async {
    final slotId = warehouseSlotId?.toString().trim();

    final payload = <String, dynamic>{
      'warehouse_id': warehouseId.toString(),
      if (slotId != null && slotId.isNotEmpty) 'warehouse_slot_id': slotId,
      if (cropId != null && cropId.trim().isNotEmpty) 'crop_id': cropId.trim(),
      if (grainSaleId != null && grainSaleId.trim().isNotEmpty) 'grain_sale_id': grainSaleId.trim(),
      'grain_type': grainType,
      'quantity_kg': quantityKg,
      'booking_date': bookingDate,
      'delivery_address': (deliveryAddress ?? '').trim(),
      if (vehicleNumber != null && vehicleNumber.trim().isNotEmpty)
        'vehicle_number': vehicleNumber.trim().toUpperCase(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };

    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/grain-sales/book-slot', data: payload),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    // Refresh live in-app notifications and unread badge immediately
    unawaited(NotificationService().refreshNotifications());

    return {
      'success': true,
      'booking': {
        'id': res['booking_id'] ?? res['id'],
        'status': res['status'] ?? 'pending',
        'grain_type': grainType,
        'quantity_kg': quantityKg,
        'booking_date': bookingDate,
      },
    };
  }

  Future<List<Map<String, dynamic>>> getBookingSlots([dynamic farmerId]) async {
    try {
      final page = await _client.page<Map<String, dynamic>>(
        (d) => d.get('/grain-sales/bookings', queryParameters: {'page': 1, 'page_size': 50}),
        (item) => item,
      );
      return page.items;
    } catch (_) {
      return [];
    }
  }

  Future<void> cancelBookingSlot(dynamic slotId) async {
    await _client.call(
      (d) => d.delete('/grain-sales/bookings/$slotId'),
      (_) => null,
    );
    unawaited(NotificationService().refreshNotifications());
  }

  // ─────────────────────────────────────────────────────────────────────────
  // GRAIN SALES OFFERS
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> submitGrainSale({
    required String cropType,
    String grade = 'A',
    required double quantityKg,
    required double pricePerKg,
    String? notes,
    String? cropId,
  }) async {
    final payload = <String, dynamic>{
      'crop_type': cropType,
      'grade': grade,
      'quantity_kg': quantityKg,
      'price_per_kg': pricePerKg,
      if (notes != null) 'notes': notes,
      if (cropId != null) 'crop_id': cropId,
    };

    return await _client.call<Map<String, dynamic>>(
      (d) => d.post('/grain-sales/offers', data: payload),
      (j) => Map<String, dynamic>.from(j as Map),
    );
  }

  Future<List<Map<String, dynamic>>> getGrainSales([dynamic farmerId]) async {
    try {
      final page = await _client.page<Map<String, dynamic>>(
        (d) => d.get('/grain-sales/offers', queryParameters: {'page': 1, 'page_size': 50}),
        (item) => item,
      );
      return page.items;
    } catch (_) {
      return [];
    }
  }

  Future<void> cancelGrainSale(String saleId) async {
    await _client.call(
      (d) => d.delete('/grain-sales/offers/$saleId'),
      (_) => null,
    );
  }

  Future<Map<String, dynamic>> getYieldEstimate({
    required String cropType,
    required double acres,
    String grade = 'A',
  }) async {
    return await _client.call<Map<String, dynamic>>(
      (d) => d.get(
        '/grain-sales/yield-estimate',
        queryParameters: {'crop_type': cropType, 'acres': acres, 'grade': grade},
      ),
      (j) => Map<String, dynamic>.from(j as Map),
    );
  }

  Future<List<Map<String, dynamic>>> getMarketRateHistory({
    String? cropType,
    String? grade,
    int days = 30,
  }) async {
    try {
      return await _client.call<List<Map<String, dynamic>>>(
        (d) => d.get(
          '/market-rates/history',
          queryParameters: {
            if (cropType != null && cropType.isNotEmpty) 'crop_type': cropType,
            if (grade != null && grade.isNotEmpty) 'grade': grade,
            'days': days,
          },
        ),
        (j) => (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
    } catch (_) {
      return [];
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SELF-REGISTRATION, PASSWORD RESET & CHANGE PASSWORD
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> sendOtp(
    String phone, {
    String purpose = 'registration',
  }) async {
    return await _client.call<Map<String, dynamic>>(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/send-otp',
        data: {'phone': phone.trim(), 'purpose': purpose},
      ),
      (j) => j is Map ? Map<String, dynamic>.from(j) : <String, dynamic>{},
    );
  }

  Future<void> verifyOtp(
    String phone,
    String code, {
    String purpose = 'registration',
  }) async {
    await _client.call(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/verify-otp',
        data: {'phone': phone.trim(), 'code': code.trim(), 'purpose': purpose},
      ),
      (_) => null,
    );
  }

  Future<Map<String, dynamic>> registerFarmer({
    required String name,
    required String phone,
    String? email,
    required String password,
    required String otp,
  }) async {
    return await _client.call<Map<String, dynamic>>(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/register',
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'email': (email != null && email.trim().isNotEmpty) ? email.trim() : null,
          'password': password,
          'otp': otp.trim(),
          'role': 'farmer',
        },
      ),
      (j) => j is Map ? Map<String, dynamic>.from(j) : <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> forgotPasswordSendOtp(String phone) async {
    return await _client.call<Map<String, dynamic>>(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/forgot-password/send-otp',
        data: {'phone': phone.trim()},
      ),
      (j) => j is Map ? Map<String, dynamic>.from(j) : <String, dynamic>{},
    );
  }

  Future<void> forgotPasswordReset({
    required String phone,
    required String code,
    required String newPassword,
  }) async {
    await _client.call(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/forgot-password/reset',
        data: {
          'phone': phone.trim(),
          'code': code.trim(),
          'new_password': newPassword,
        },
      ),
      (_) => null,
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.call(
      (d) => d.post(
        '${AppConstants.rootApiBaseUrl}/auth/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
      ),
      (_) => null,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // TRANSACTIONS / LEDGER
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTransactions({
    dynamic farmerId,
    DateTime? fromDate,
    DateTime? toDate,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final qParams = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
        if (fromDate != null) 'from_date': fromDate.toIso8601String().substring(0, 10),
        if (toDate != null) 'to_date': toDate.toIso8601String().substring(0, 10),
      };
      final pageRes = await _client.page<Map<String, dynamic>>(
        (d) => d.get('/transactions', queryParameters: qParams),
        (item) => item,
      );
      return pageRes.items;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAllTransactions({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final allItems = <Map<String, dynamic>>[];
    int currentPage = 1;
    int totalPages = 1;

    do {
      final qParams = <String, dynamic>{
        'page': currentPage,
        'page_size': 50,
        if (fromDate != null) 'from_date': fromDate.toIso8601String().substring(0, 10),
        if (toDate != null) 'to_date': toDate.toIso8601String().substring(0, 10),
      };
      try {
        final pageRes = await _client.page<Map<String, dynamic>>(
          (d) => d.get('/transactions', queryParameters: qParams),
          (item) => item,
        );
        allItems.addAll(pageRes.items);
        totalPages = pageRes.totalPages;
        currentPage++;
      } catch (_) {
        break;
      }
    } while (currentPage <= totalPages);

    return allItems;
  }

  Future<Map<String, dynamic>> getBillingSummary() async {
    return await _client.call<Map<String, dynamic>>(
      (d) => d.get('/billing/summary'),
      (j) => Map<String, dynamic>.from(j as Map),
    );
  }


  // ─────────────────────────────────────────────────────────────────────────
  // DOCUMENT & PHOTO UPLOAD
  // ─────────────────────────────────────────────────────────────────────────

  Future<String> uploadDocument(File file, String docType) async {
    final bytes = await file.length();
    final maxBytes = docType == 'avatar' ? 2 * 1024 * 1024 : 5 * 1024 * 1024;
    if (bytes > maxBytes) {
      throw Exception(
        'File size exceeds limit (${docType == 'avatar' ? '2 MB' : '5 MB'}).',
      );
    }

    final ext = file.path.split('.').last.toLowerCase();
    String mime = 'image/jpeg';
    if (ext == 'png') {
      mime = 'image/png';
    } else if (ext == 'webp') {
      mime = 'image/webp';
    } else if (ext == 'pdf') {
      mime = 'application/pdf';
    }

    final formData = FormData.fromMap({
      'doc_type': docType,
      'file': await MultipartFile.fromFile(
        file.path,
        contentType: DioMediaType.parse(mime),
      ),
    });

    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/documents/upload', data: formData),
      (j) => Map<String, dynamic>.from(j as Map),
    );

    final url = res['url'] as String? ?? '';
    if (url.isEmpty) {
      throw Exception('Backend returned empty document URL.');
    }

    // Refresh profile state
    await getFarmerProfile();

    return url;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NOTIFICATIONS & PUSH
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final page = await _client.page<Map<String, dynamic>>(
      (d) => d.get('/notifications', queryParameters: {'page': 1, 'page_size': 50}),
      (item) => item,
    );
    return page.items;
  }

  Future<int> getUnreadNotificationsCount() async {
    final data = await _client.call<Map<String, dynamic>>(
      (d) => d.get('/notifications/unread-count'),
      (j) => Map<String, dynamic>.from(j as Map),
    );
    return (data['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markNotificationRead(String notifId) async {
    await _client.call(
      (d) => d.patch('/notifications/$notifId/read'),
      (_) => null,
    );
  }

  Future<void> markAllNotificationsRead() async {
    await _client.call(
      (d) => d.post('/notifications/read-all'),
      (_) => null,
    );
  }

  Future<void> registerPushToken(String token) async {
    await _client.call(
      (d) => d.post('/notifications/fcm-token', data: {
        'fcm_token': token,
        'device_type': 'android',
      }),
      (_) => null,
    );
  }

  Future<Map<String, dynamic>> triggerTestFcmPush() async {
    final res = await _client.call<Map<String, dynamic>>(
      (d) => d.post('/notifications/test-fcm'),
      (j) => Map<String, dynamic>.from(j as Map),
    );
    return res;
  }
}
