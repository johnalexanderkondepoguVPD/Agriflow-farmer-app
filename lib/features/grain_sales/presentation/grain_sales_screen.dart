import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/crop_translation_helper.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/utils/form_validators.dart';
import '../../../core/widgets/warehouse_icon.dart';
import '../../../data/repositories/farmer_repository.dart';

String formatQtl(dynamic kg, [BuildContext? context]) {
  if (kg == null) return '0 Qtl';
  final doubleVal = double.tryParse(kg.toString()) ?? 0.0;
  final qtl = (doubleVal / 100).round();
  final unit = context != null ? CropTranslationHelper.translateUnit('qtl', context) : 'Qtl';
  return '$qtl $unit';
}

({String day, String monthYear}) formatDateParts(String? dateStr) {
  if (dateStr == null || dateStr.isEmpty) {
    return (day: '01', monthYear: 'Jan, 2026');
  }
  try {
    final d = DateTime.parse(dateStr);
    final day = d.day.toString().padLeft(2, '0');
    final month = DateFormat('MMM').format(d);
    final year = d.year;
    return (day: day, monthYear: '$month, $year');
  } catch (_) {
    return (day: '01', monthYear: dateStr);
  }
}

String getGrainEmoji(String? type) {
  if (type == null) return '🌾';
  final t = type.toLowerCase();
  if (t.contains('cotton') || t.contains('kapus')) return '🌸';
  if (t.contains('rice') || t.contains('paddy')) return '🌾';
  if (t.contains('maize') || t.contains('corn')) return '🌽';
  if (t.contains('groundnut')) return '🥜';
  if (t.contains('wheat')) return '🌾';
  if (t.contains('sugarcane')) return '🎋';
  if (t.contains('bajra') || t.contains('millet')) return '🌾';
  if (t.contains('soybean') || t.contains('gram') || t.contains('pulses')) return '🫘';
  return '🌾';
}

/// Returns the local asset path for a grain type string.
/// Uses the same image library as the seed catalog (SSS-001).
String getGrainAsset(String? type) {
  if (type == null) return 'assets/images/paddy-seeds.jpg';
  final t = type.toLowerCase();
  if (t.contains('cotton') || t.contains('kapus')) return 'assets/images/cotton.png';
  if (t.contains('rice') || t.contains('paddy')) return 'assets/images/paddy-seeds.jpg';
  if (t.contains('maize') || t.contains('yellow maize')) return 'assets/images/maize.png';
  if (t.contains('corn') && !t.contains('maize')) return 'assets/images/sweet-corn-seeds.jpg';
  if (t.contains('groundnut')) return 'assets/images/groundnut.png';
  if (t.contains('wheat')) return 'assets/images/wheat-seeds.jpg';
  if (t.contains('sugarcane')) return 'assets/images/sugarcane.jpg';
  if (t.contains('bajra') || t.contains('millet')) return 'assets/images/bajra.png';
  if (t.contains('soybean') || t.contains('gram') || t.contains('pulses')) return 'assets/images/soybean-seeds.png';
  if (t.contains('barley')) return 'assets/images/barley-seeds.jpg';
  // Default: paddy – a real grain, never the app logo or onboarding screenshot
  return 'assets/images/paddy-seeds.jpg';
}

class GrainSalesScreen extends StatefulWidget {
  final FarmerRepository? repository;
  const GrainSalesScreen({super.key, this.repository});

  @override
  State<GrainSalesScreen> createState() => GrainSalesScreenState();
}

class GrainSalesScreenState extends State<GrainSalesScreen> with WidgetsBindingObserver {
  late final FarmerRepository _repository = widget.repository ?? FarmerRepository();
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _warehouses = [];
  List<Map<String, dynamic>> _bookings = [];
  List<Map<String, dynamic>> _marketRates = [];
  List<Map<String, dynamic>> _grainSales = [];
  List<Map<String, dynamic>> _seeds = [];
  List<Map<String, dynamic>> _crops = [];

  bool _isLoading = true;
  bool _isRetrying = false;
  String? _errorMessage;
  String? _farmerId;

  String _searchTerm = '';
  bool _showAllBookings = false;
  String _bookingStatusFilter = 'All';

  // Warehouse Filter state
  String? _filterDistrict;
  double? _minCapacityKg;
  bool _filterAvailableOnly = false;

  bool get _hasWarehouseFilters =>
      (_filterDistrict != null && _filterDistrict != 'All') ||
      (_minCapacityKg != null && _minCapacityKg! > 0) ||
      _filterAvailableOnly;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ConnectivityService().addOnRestoredListener(_onConnectivityRestored);
    _loadData();
  }

  @override
  void dispose() {
    ConnectivityService().removeOnRestoredListener(_onConnectivityRestored);
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  void _onConnectivityRestored() {
    // When internet returns, clear stale connectivity error banner to restore normal UI.
    // Do not automatically hammer the backend; wait for user Pull-to-Refresh or Retry.
    if (mounted && _errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _warehouses.isEmpty) {
      _loadData();
    }
  }

  Future<void> refreshData() => _loadData();

  Future<void> _loadData() async {
    if (_isRetrying) return;
    if (_warehouses.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isRetrying = true;
      });
    }

    try {
      final profileFuture = _repository.getFarmerProfile();
      final warehousesFuture = _repository.getWarehouses();
      final bookingsFuture = _repository.getBookingSlots().catchError((_) => <Map<String, dynamic>>[]);
      final marketRatesFuture = _repository.getMarketRates().catchError((_) => <Map<String, dynamic>>[]);
      final grainSalesFuture = _repository.getGrainSales().catchError((_) => <Map<String, dynamic>>[]);
      final seedsFuture = _repository.getSeeds().catchError((_) => <Map<String, dynamic>>[]);
      final cropsFuture = _repository.getCrops().catchError((_) => <Map<String, dynamic>>[]);

      final results = await Future.wait([
        profileFuture,
        warehousesFuture,
        bookingsFuture,
        marketRatesFuture,
        grainSalesFuture,
        seedsFuture,
        cropsFuture,
      ]);

      final profile = results[0] as Map<String, dynamic>?;
      final warehousesData = results[1] as List<Map<String, dynamic>>;
      final bookingsData = results[2] as List<Map<String, dynamic>>;
      final marketRatesData = results[3] as List<Map<String, dynamic>>;
      final grainSalesData = results[4] as List<Map<String, dynamic>>;
      final seedsData = results[5] as List<Map<String, dynamic>>;
      final cropsData = results[6] as List<Map<String, dynamic>>;

      if (profile != null && profile['farmer_id'] != null) {
        _farmerId = profile['farmer_id']?.toString();
      }

      if (mounted) {
        setState(() {
          _warehouses = warehousesData;
          _bookings = bookingsData;
          _marketRates = marketRatesData;
          _grainSales = grainSalesData;
          _seeds = seedsData;
          _crops = cropsData;
          _isLoading = false;
          _isRetrying = false;
          _errorMessage = null; // Stale error cleared on success!
        });
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _errorMessage = context.tr('errorLoad');
          _isLoading = false;
          _isRetrying = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredWarehouses {
    return _warehouses.where((w) {
      final name = (w['name'] as String? ?? '').toLowerCase();
      final address = (w['address'] as String? ?? '').toLowerCase();
      final district = (w['district'] as String? ?? '').toLowerCase();
      final term = _searchTerm.toLowerCase().trim();

      if (term.isNotEmpty && !name.contains(term) && !address.contains(term) && !district.contains(term)) {
        return false;
      }
      if (_filterDistrict != null && _filterDistrict!.isNotEmpty && _filterDistrict != 'All') {
        if (!district.contains(_filterDistrict!.toLowerCase()) && !address.contains(_filterDistrict!.toLowerCase())) {
          return false;
        }
      }
      if (_filterAvailableOnly) {
        final totalKg = (w['total_capacity_kg'] as num?)?.toDouble() ?? 500000.0;
        final usedKg = (w['current_load_kg'] as num?)?.toDouble() ?? 0.0;
        if (totalKg - usedKg <= 0) return false;
      }
      if (_minCapacityKg != null && _minCapacityKg! > 0) {
        final totalKg = (w['total_capacity_kg'] as num?)?.toDouble() ?? 500000.0;
        if (totalKg < _minCapacityKg!) return false;
      }
      return true;
    }).toList();
  }

  Map<String, dynamic>? _bookingWarehouse(Map<String, dynamic> slot) {
    final raw = slot['warehouse'] ?? slot['warehouses'];
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  bool _isBookingCancelable(Map<String, dynamic> slot) {
    final status = (slot['status']?.toString() ?? '').trim().toLowerCase();
    return status == 'pending' || status == 'confirmed';
  }

  List<Map<String, dynamic>> get _sortedFilteredBookings {
    final filtered = _bookings.where((b) {
      if (_bookingStatusFilter == 'Active') {
        return _isBookingCancelable(b);
      }
      if (_bookingStatusFilter == 'Closed') {
        return !_isBookingCancelable(b);
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final aActive = _isBookingCancelable(a) ? 0 : 1;
      final bActive = _isBookingCancelable(b) ? 0 : 1;
      if (aActive != bActive) return aActive.compareTo(bActive);
      final aDate = (a['created_at'] ?? a['booking_date'] ?? '').toString();
      final bDate = (b['created_at'] ?? b['booking_date'] ?? '').toString();
      return bDate.compareTo(aDate);
    });
    return filtered;
  }

  List<String> _acceptedCropsForWarehouse(Map<String, dynamic> wh) {
    final crops = <String>[];
    void addUnique(dynamic raw) {
      final cleaned = raw?.toString().trim() ?? '';
      if (cleaned.isEmpty) return;
      if (cleaned.toLowerCase().startsWith('qa-')) return;
      if (!crops.any((c) => c.toLowerCase() == cleaned.toLowerCase())) {
        crops.add(cleaned);
      }
    }

    final explicit = wh['accepted_crops'] ?? wh['supported_crops'] ?? wh['crops'] ?? wh['grains'];
    if (explicit is List) {
      for (final item in explicit) {
        addUnique(item);
      }
    }

    final whId = wh['id']?.toString() ?? '';
    if (whId.isNotEmpty) {
      for (final s in _seeds) {
        final singleId = s['warehouse_id']?.toString();
        final multiIds = (s['warehouse_ids'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
        final whObjs = (s['warehouses'] as List?) ?? const [];
        final matchesWh = singleId == whId ||
            multiIds.contains(whId) ||
            whObjs.any((w) => w is Map && w['id']?.toString() == whId);
        if (matchesWh) {
          final ct = (s['crop_type']?.toString() ?? '').trim();
          if (ct.isNotEmpty && ct.length >= 2) {
            addUnique(ct);
          }
        }
      }

      for (final b in _bookings) {
        final bWhId = _bookingWarehouse(b)?['id']?.toString() ?? b['warehouse_id']?.toString();
        if (bWhId == whId) {
          addUnique(b['grain_type']);
        }
      }
    }

    for (final rate in _marketRates) {
      addUnique(rate['crop_type']);
    }

    return crops;
  }

  Future<void> _confirmAndCancelBooking(
    Map<String, dynamic> slot, {
    BuildContext? parentDialogContext,
  }) async {
    final confirm = await showDialog<bool>(
      context: parentDialogContext ?? context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Cancel Booking'),
        content: const Text('Are you sure you want to cancel this delivery slot? Reserved capacity will be released back to the warehouse.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    if (parentDialogContext != null && parentDialogContext.mounted) {
      Navigator.pop(parentDialogContext);
    }

    try {
      await _repository.cancelBookingSlot(slot['id']);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking slot cancelled.'),
            backgroundColor: AppColors.canopy,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiException: ', '').trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg.isNotEmpty ? msg : 'Failed to cancel booking slot.'),
            backgroundColor: AppColors.alert,
          ),
        );
      }
    }
  }

  bool _isCropHarvestReady(Map<String, dynamic> crop) {
    final lc = (crop['lifecycle_status'] ?? crop['lifecycleStatus'] ?? '').toString().toLowerCase();
    if (lc == 'sold' || lc == 'failed') return false;
    final st = (crop['status'] ?? crop['stage'] ?? '').toString().toLowerCase();
    return st == 'harvest' || lc == 'harvested';
  }

  Map<String, dynamic>? _findActiveBookingForCrop(String cropId) {
    for (final b in _bookings) {
      if (!_isBookingCancelable(b)) continue;
      final bCropId = b['crop_id']?.toString();
      final notes = b['notes']?.toString() ?? '';
      if (bCropId == cropId || notes.contains('[Crop:$cropId]')) {
        return b;
      }
    }
    return null;
  }

  void _openBookingModal({
    dynamic warehouseId,
    String? initialDate,
    String? warehouseSlotId,
    String? cropId,
    String? initialGrainType,
    double? initialQuantityKg,
  }) {
    if (_warehouses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('noWarehousesFound')),
          backgroundColor: AppColors.alert,
        ),
      );
      return;
    }

    dynamic selectedWhId = warehouseId ?? _warehouses.first['id'];
    String selectedGrain = 'Cotton (Kapus)';
    if (initialGrainType != null && initialGrainType.trim().isNotEmpty) {
      final low = initialGrainType.toLowerCase();
      if (low.contains('paddy') || low.contains('rice')) {
        selectedGrain = 'Paddy / Rice';
      } else if (low.contains('maize') || low.contains('corn')) {
        selectedGrain = 'Yellow Maize';
      } else if (low.contains('groundnut') || low.contains('peanut')) {
        selectedGrain = 'Groundnut (Pods)';
      } else if (low.contains('wheat')) {
        selectedGrain = 'Wheat';
      } else if (low.contains('sugarcane')) {
        selectedGrain = 'Sugarcane';
      } else {
        selectedGrain = 'Cotton (Kapus)';
      }
    }
    final qtyController = TextEditingController(
      text: initialQuantityKg != null ? initialQuantityKg.toStringAsFixed(0) : '',
    );
    final dateController = TextEditingController(
      text: (initialDate != null && initialDate.isNotEmpty)
          ? initialDate
          : DateTime.now().toIso8601String().split('T')[0],
    );
    final addressController = TextEditingController();
    final vehicleController = TextEditingController();
    String? selectedSlotId = warehouseSlotId;
    List<Map<String, dynamic>> availableSlots = [];
    bool loadingSlots = false;
    bool slotsInitialized = false;
    bool isSubmitting = false;
    bool submitted = false;
    bool qtyTouched = false;
    bool addressTouched = false;
    String? sheetError;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> fetchSlotsForDate(dynamic whId, String dateStr) async {
              setSheetState(() => loadingSlots = true);
              try {
                final list = await _repository.getWarehouseSlots(whId, date: dateStr);
                if (!sheetContext.mounted) return;
                final active = list.where((s) {
                  final st = (s['status'] ?? 'active').toString().toLowerCase();
                  final availB = (s['available_bookings'] as num?)?.toInt() ?? 1;
                  return st != 'closed' && st != 'full' && availB > 0;
                }).toList();
                setSheetState(() {
                  availableSlots = active;
                  if (selectedSlotId != null &&
                      !active.any((s) => s['id']?.toString() == selectedSlotId)) {
                    selectedSlotId = active.isNotEmpty ? active.first['id']?.toString() : null;
                  } else if (selectedSlotId == null && active.isNotEmpty) {
                    selectedSlotId = active.first['id']?.toString();
                  }
                  loadingSlots = false;
                });
              } catch (_) {
                if (sheetContext.mounted) {
                  setSheetState(() {
                    availableSlots = [];
                    loadingSlots = false;
                  });
                }
              }
            }

            if (!slotsInitialized) {
              slotsInitialized = true;
              Future.microtask(() => fetchSlotsForDate(selectedWhId, dateController.text.trim()));
            }

            final chosenWh = _warehouses.firstWhere(
              (w) => w['id'].toString() == selectedWhId.toString(),
              orElse: () => _warehouses.first,
            );
            final totalKg = (chosenWh['total_capacity_kg'] as num?)?.toDouble() ?? (chosenWh['capacity'] as num?)?.toDouble() ?? 100000.0;
            final usedKg = (chosenWh['current_load_kg'] as num?)?.toDouble() ?? 0.0;
            final availableKg = (totalKg - usedKg).clamp(0.0, totalKg);
            final availableQtl = (availableKg / 100).round();

            final requestedKg = double.tryParse(qtyController.text.trim()) ?? 0.0;
            final isQtyExceeded = requestedKg > availableKg;

            final hasActiveBooking = _bookings.any((b) {
              final bWhId = _bookingWarehouse(b)?['id']?.toString() ?? b['warehouse_id']?.toString();
              final bDate = b['booking_date']?.toString();
              return bWhId == selectedWhId.toString() &&
                  bDate == dateController.text.trim() &&
                  _isBookingCancelable(b);
            });

            final qtyFieldError = isQtyExceeded
                ? 'Only $availableQtl Qtl (${availableKg.toStringAsFixed(0)} kg) currently available in this warehouse.'
                : ((submitted || qtyTouched)
                    ? FormValidators.validateWarehouseBookingQty(
                        raw: qtyController.text,
                        availableCapacityKg: availableKg,
                      )
                    : null);
            final dateFieldError = submitted
                ? FormValidators.validateFutureOrTodayDate(
                    dateController.text,
                    fieldLabel: 'Delivery date',
                  )
                : null;
            final addressFieldError = (submitted || addressTouched)
                ? FormValidators.validateOriginFarmAddress(addressController.text)
                : null;

            return SafeArea(
              top: true,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 10,
                  bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag handle for smooth UX
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // Sheet Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('bookDropOffSlot'),
                                  style: GoogleFonts.fraunces(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.forest,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Direct gate-in with no mandi queue',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () => Navigator.pop(sheetContext),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.close, size: 16, color: Color(0xFF64748B)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Sheet-level Error Banner
                      if (sheetError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFCA5A5), width: 1.5),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  sheetError!,
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // 1. Warehouse dropdown
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${context.tr('selectWarehouseLocation')} *',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Available: $availableQtl Qtl',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: availableKg > 0 ? AppColors.forest : const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.white,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<dynamic>(
                            value: selectedWhId,
                            isExpanded: true,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                            items: _warehouses.map((w) {
                              final name = w['name'] ?? 'Warehouse';
                              final address = w['address'] ?? 'Kurnool Hub';
                              return DropdownMenuItem<dynamic>(
                                value: w['id'],
                                child: Text(
                                  '$name ($address)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() {
                                  selectedWhId = val;
                                  selectedSlotId = null;
                                  sheetError = null;
                                });
                                fetchSlotsForDate(val, dateController.text.trim());
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 2. Grain crop type
                      Text(
                        '${context.tr('grainCropType')} *',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.white,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedGrain,
                            isExpanded: true,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Cotton (Kapus)', child: Text('🌸 Cotton (Kapus)')),
                              DropdownMenuItem(value: 'Paddy / Rice', child: Text('🌾 Paddy / Rice')),
                              DropdownMenuItem(value: 'Yellow Maize', child: Text('🌽 Yellow Maize')),
                              DropdownMenuItem(value: 'Groundnut (Pods)', child: Text('🥜 Groundnut (Pods)')),
                              DropdownMenuItem(value: 'Wheat', child: Text('🌾 Wheat')),
                              DropdownMenuItem(value: 'Sugarcane', child: Text('🎋 Sugarcane')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() {
                                  selectedGrain = val;
                                  sheetError = null;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3. Estimated Quantity
                      Text(
                        '${context.tr('estimatedQuantity')} *',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: qtyController,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                        onChanged: (_) => setSheetState(() {
                          qtyTouched = true;
                          sheetError = null;
                        }),
                        decoration: InputDecoration(
                          hintText: 'Enter quantity in kg',
                          hintStyle: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w400, color: const Color(0xFF94A3B8)),
                          errorText: qtyFieldError,
                          errorMaxLines: 2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: qtyFieldError != null ? const Color(0xFFDC2626) : const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: qtyFieldError != null ? const Color(0xFFDC2626) : const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 4. Delivery Date Slot
                      Text(
                        '${context.tr('deliveryDateSlot')} *',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: dateController,
                        readOnly: true,
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: sheetContext,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 90)),
                          );
                          if (picked != null) {
                            final nextDate = picked.toIso8601String().split('T')[0];
                            setSheetState(() {
                              dateController.text = nextDate;
                              selectedSlotId = null;
                              sheetError = null;
                            });
                            fetchSlotsForDate(selectedWhId, nextDate);
                          }
                        },
                        decoration: InputDecoration(
                          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF64748B)),
                          errorText: dateFieldError,
                          errorMaxLines: 2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                          ),
                        ),
                      ),
                      if (hasActiveBooking) ...[
                        const SizedBox(height: 4),
                        Text(
                          'You already have an active booking for this warehouse on ${dateController.text.trim()}.',
                          style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // 4b. Available Time Slot Chips
                      if (loadingSlots)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: LinearProgressIndicator(minHeight: 2, color: AppColors.canopy),
                        )
                      else if (availableSlots.isNotEmpty) ...[
                        Text(
                          'Available Time Slot',
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableSlots.map((sl) {
                            final sId = sl['id']?.toString() ?? '';
                            final label = (sl['slot_time'] ?? '${sl['start_time']} - ${sl['end_time']}').toString();
                            final leftKg = (sl['available_weight_kg'] as num?)?.toDouble() ?? 0.0;
                            final isSelected = selectedSlotId == sId;
                            return ChoiceChip(
                              label: Text('$label (${(leftKg / 100).toStringAsFixed(0)} Qtl)'),
                              selected: isSelected,
                              onSelected: (_) => setSheetState(() => selectedSlotId = isSelected ? null : sId),
                              selectedColor: const Color(0xFFE7F4EB),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // 5. Origin Farm Address
                      Text(
                        '${context.tr('originFarmAddress')} *',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: addressController,
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                        onChanged: (_) => setSheetState(() {
                          addressTouched = true;
                          sheetError = null;
                        }),
                        decoration: InputDecoration(
                          hintText: 'e.g. Kalluru Farm, Plot #14',
                          hintStyle: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w400, color: const Color(0xFF94A3B8)),
                          errorText: addressFieldError,
                          errorMaxLines: 2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 5b. Vehicle Number (Optional)
                      TextField(
                        controller: vehicleController,
                        textCapitalization: TextCapitalization.characters,
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Vehicle Number (Optional)',
                          hintText: 'e.g. AP21AB1234',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.forest,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 2,
                          ),
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final parsedQty = double.tryParse(qtyController.text.trim());
                                  final qtyCheck = (parsedQty != null && parsedQty > availableKg)
                                      ? 'Only $availableQtl Qtl (${availableKg.toStringAsFixed(0)} kg) currently available in this warehouse.'
                                      : FormValidators.validateWarehouseBookingQty(
                                          raw: qtyController.text,
                                          availableCapacityKg: availableKg,
                                        );
                                  final dateCheck = FormValidators.validateFutureOrTodayDate(
                                    dateController.text,
                                    fieldLabel: 'Delivery date',
                                  );
                                  final addrCheck = FormValidators.validateOriginFarmAddress(
                                    addressController.text,
                                  );

                                  final firstErr = qtyCheck ??
                                      dateCheck ??
                                      addrCheck ??
                                      (hasActiveBooking
                                          ? 'You already have an active booking for this warehouse on ${dateController.text.trim()}.'
                                          : null);

                                  if (firstErr != null) {
                                    setSheetState(() {
                                      submitted = true;
                                      sheetError = firstErr;
                                    });
                                    return;
                                  }

                                  final qty = double.parse(qtyController.text.trim());
                                  final addr = addressController.text.trim();
                                  final fId = _farmerId;

                                  setSheetState(() {
                                    isSubmitting = true;
                                    sheetError = null;
                                  });
                                  try {
                                    final res = await _repository.bookDeliverySlot(
                                      farmerId: fId,
                                      warehouseId: selectedWhId,
                                      warehouseSlotId: selectedSlotId,
                                      grainType: selectedGrain,
                                      quantityKg: qty,
                                      bookingDate: dateController.text.trim(),
                                      deliveryAddress: addr,
                                      cropId: cropId,
                                      vehicleNumber: vehicleController.text.trim(),
                                      notes: cropId != null ? '[Crop:$cropId]' : null,
                                    );

                                    if (!sheetContext.mounted) return;
                                    Navigator.pop(sheetContext);

                                    await _loadData();

                                    final bookingData = res['booking'] as Map<String, dynamic>?;
                                    final newBookingId = bookingData?['id']?.toString() ?? (1000 + DateTime.now().millisecond).toString();
                                    final rawStatus = (bookingData?['status'] as String? ?? 'pending').toLowerCase();
                                    final displayStatus = rawStatus.isNotEmpty
                                        ? rawStatus[0].toUpperCase() + rawStatus.substring(1)
                                        : 'Pending';

                                    final invoiceMap = {
                                      'title': 'Warehouse Drop-off (${selectedGrain.split(' ')[0]})',
                                      'invoiceNo': 'SLOT-$newBookingId',
                                      'date': dateController.text.trim(),
                                      'status': displayStatus,
                                      'item': '${qty.toStringAsFixed(0)} kg · $addr',
                                      'total': 'Delivery Pass Active',
                                      'warehouseName': chosenWh['name'] ?? 'Warehouse Hub',
                                    };

                                    if (mounted) {
                                      _showInvoiceModal(invoiceMap);
                                    }
                                  } catch (err) {
                                    final cleanMsg = err
                                        .toString()
                                        .replaceFirst('Exception: ', '')
                                        .replaceFirst('ApiException: ', '')
                                        .trim();
                                    setSheetState(() {
                                      isSubmitting = false;
                                      sheetError = cleanMsg.isNotEmpty ? cleanMsg : 'Booking failed. Please try again.';
                                    });
                                  } finally {
                                    if (sheetContext.mounted && isSubmitting) {
                                      setSheetState(() => isSubmitting = false);
                                    }
                                  }
                                },
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(
                                  context.tr('confirmDeliverySlot'),
                                  style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDialogDetailRow(
    String label,
    String value, {
    double fontSize = 13,
    TextStyle? labelStyle,
    TextStyle? valueStyle,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: labelStyle ??
              GoogleFonts.manrope(
                fontSize: fontSize,
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: valueStyle ??
                GoogleFonts.manrope(
                  fontSize: fontSize,
                  color: const Color(0xFF1E293B),
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ],
    );
  }

  void _showInvoiceModal(Map<String, dynamic> invoice) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Success Circle Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE7F4EB),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.check_rounded, color: Color(0xFF28653F), size: 30),
                ),
                const SizedBox(height: 16),

                Text(
                  invoice['title'] ?? 'Warehouse Slot',
                  style: GoogleFonts.fraunces(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Invoice #${invoice['invoiceNo']}',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 20),

                // Invoice Details Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildDialogDetailRow('Date:', invoice['date'] ?? ''),
                      const SizedBox(height: 10),
                      _buildDialogDetailRow(
                        'Status:',
                        invoice['status'] ?? 'Confirmed',
                        valueStyle: GoogleFonts.manrope(
                          fontSize: 13,
                          color: const Color(0xFF166534),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildDialogDetailRow('Item:', invoice['item'] ?? ''),
                      const SizedBox(height: 10),
                      const Divider(color: Color(0xFFE2E8F0), height: 1),
                      const SizedBox(height: 10),
                      _buildDialogDetailRow(
                        'Total Amount:',
                        invoice['total'] ?? 'Delivery Pass Active',
                        labelStyle: GoogleFonts.manrope(
                          fontSize: 13,
                          color: const Color(0xFF1E293B),
                          fontWeight: FontWeight.w800,
                        ),
                        valueStyle: GoogleFonts.fraunces(
                          fontSize: 15,
                          color: AppColors.forest,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      context.tr('done'),
                      style: GoogleFonts.manrope(fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWarehouseDetailsSheet(Map<String, dynamic> wh) {
    final totalKg = (wh['total_capacity_kg'] as num?)?.toDouble() ??
        (wh['capacity'] as num?)?.toDouble() ??
        500000.0;
    final availKg = (wh['available_capacity'] as num?)?.toDouble() ??
        (wh['available'] as num?)?.toDouble() ??
        totalKg;
    final usedKg = (wh['current_load_kg'] as num?)?.toDouble() ??
        (totalKg - availKg).clamp(0.0, totalKg);
    final totalQtl = (totalKg / 100).round();
    final availQtl = (availKg / 100).round();
    final usedQtl = (usedKg / 100).round();
    final progressRatio = totalKg > 0 ? (usedKg / totalKg).clamp(0.0, 1.0) : 0.0;

    final whName = wh['name']?.toString() ?? 'Warehouse';
    final whAddress = wh['address']?.toString() ?? 'Address not listed';
    final whLocation = wh['location']?.toString() ?? '';
    final contact = wh['contact_number']?.toString().trim() ?? '';
    final statusText = wh['status']?.toString() ??
        (availQtl > 0 ? 'Available' : 'Full');
    final acceptedCrops = _acceptedCropsForWarehouse(wh);
    final slotsFuture = _repository
        .getWarehouseSlots(wh['id'])
        .catchError((_) => <Map<String, dynamic>>[]);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WarehouseIcon(size: 28, bgColor: Color(0xFFE7F4EB)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              CropTranslationHelper.translateWarehouseName(whName, context),
                              style: GoogleFonts.fraunces(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.forest,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '📍 $whAddress${whLocation.isNotEmpty && whLocation != whAddress ? ' · $whLocation' : ''}',
                              style: GoogleFonts.manrope(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: availKg > 0 ? const Color(0xFFE7F4EB) : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '• ${CropTranslationHelper.translateWarehouseStatus(statusText, context)}',
                                style: GoogleFonts.manrope(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: availKg > 0 ? const Color(0xFF166534) : const Color(0xFF991B1B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  if (contact.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final uri = Uri.parse('tel:${contact.replaceAll(RegExp(r'\s+'), '')}');
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAF7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.phone_outlined, size: 17, color: AppColors.canopyDeep),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Contact: $contact',
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            Text(
                              'Call',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.canopyDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAF7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Storage Capacity',
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progressRatio,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.forest),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildDialogDetailRow('Available:', '$availQtl Qtl (${availKg.toStringAsFixed(0)} kg)', fontSize: 12.5),
                        const SizedBox(height: 6),
                        _buildDialogDetailRow('Used Load:', '$usedQtl Qtl (${usedKg.toStringAsFixed(0)} kg)', fontSize: 12.5),
                        const SizedBox(height: 6),
                        _buildDialogDetailRow('Total Capacity:', '$totalQtl Qtl (${totalKg.toStringAsFixed(0)} kg)', fontSize: 12.5),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Crops & Grains Accepted',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (acceptedCrops.isEmpty)
                    Text(
                      'Accepts scheduled grain deliveries based on daily procurement rates.',
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        color: const Color(0xFF64748B),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: acceptedCrops.map((crop) {
                        final matchingRates = _marketRates.where(
                          (r) =>
                              (r['crop_type']?.toString() ?? '').toLowerCase() ==
                                  crop.toLowerCase() &&
                              (r['grade']?.toString() ?? '').toUpperCase() == 'A',
                        );
                        final rateSuffix = matchingRates.isNotEmpty
                            ? ' · ₹${((matchingRates.first['price_per_kg'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}/kg'
                            : '';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F4EB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Text(
                            '${getGrainEmoji(crop)} ${CropTranslationHelper.translateCropName(crop, context)}$rateSuffix',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF166534),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Upcoming Drop-Off Slots',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: slotsFuture,
                    builder: (ctx, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                        );
                      }
                      final slots = snap.data ?? const [];
                      if (slots.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            'No pre-scheduled time slots published; you can book a custom date directly below.',
                            style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF64748B)),
                          ),
                        );
                      }
                      return Column(
                        children: slots.take(4).map((sl) {
                          final slotDate = sl['slot_date']?.toString() ?? '';
                          final slotTime = sl['slot_time']?.toString() ?? 'Open window';
                          final remKg = (sl['available_weight_kg'] as num?)?.toDouble() ?? 0.0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$slotDate · $slotTime',
                                        style: GoogleFonts.manrope(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                      Text(
                                        'Remaining: ${(remKg / 100).round()} Qtl (${remKg.toStringAsFixed(0)} kg)',
                                        style: GoogleFonts.manrope(
                                          fontSize: 11,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: availKg <= 0
                                      ? null
                                      : () {
                                          Navigator.pop(sheetCtx);
                                          _openBookingModal(
                                            warehouseId: wh['id'],
                                            initialDate: slotDate,
                                            warehouseSlotId: sl['id']?.toString(),
                                          );
                                        },
                                  child: const Text('Select'),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.event_available_rounded, size: 18),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: availKg <= 0
                          ? null
                          : () {
                              Navigator.pop(sheetCtx);
                              _openBookingModal(warehouseId: wh['id']);
                            },
                      label: Text(
                        availKg <= 0 ? 'Warehouse At Full Capacity' : context.tr('bookDropOffSlot'),
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showBookingDetailsModal(Map<String, dynamic> slot) {
    final wh = _bookingWarehouse(slot);
    final whName = wh?['name']?.toString() ?? 'Warehouse Hub';
    final whAddress = wh?['address']?.toString() ?? '';
    final whContact = wh?['contact_number']?.toString() ?? '';
    final rawQty = (slot['quantity_kg'] as num?)?.toDouble() ?? 0.0;
    final slotTime = slot['slot_time']?.toString() ?? '';
    final deliveryAddr = slot['delivery_address']?.toString() ?? '';
    final notes = slot['notes']?.toString() ?? '';

    final invoiceMap = {
      'title': 'Warehouse Slot (${slot['grain_type'] ?? 'Grain'})',
      'invoiceNo': 'SLOT-${slot['id']}',
      'date': slot['booking_date']?.toString() ?? '',
      'status': (slot['status'] as String? ?? 'Confirmed').toUpperCase(),
      'warehouseName': whName,
    };

    final isCancelable = _isBookingCancelable(slot);

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE7F4EB),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text('🚚', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(height: 12),
                Text(
                  invoiceMap['title'] ?? '',
                  style: GoogleFonts.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Booking #${invoiceMap['invoiceNo']}',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildDialogDetailRow('Warehouse:', invoiceMap['warehouseName'] ?? '', fontSize: 12.5),
                      if (whAddress.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildDialogDetailRow('Location:', whAddress, fontSize: 12.5),
                      ],
                      if (whContact.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildDialogDetailRow('Contact:', whContact, fontSize: 12.5),
                      ],
                      const SizedBox(height: 8),
                      _buildDialogDetailRow('Crop:', slot['grain_type']?.toString() ?? 'Grain', fontSize: 12.5),
                      const SizedBox(height: 8),
                      _buildDialogDetailRow('Date:', invoiceMap['date'] ?? '', fontSize: 12.5),
                      if (slotTime.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildDialogDetailRow('Time Slot:', slotTime, fontSize: 12.5),
                      ],
                      if (deliveryAddr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildDialogDetailRow('Origin Farm:', deliveryAddr, fontSize: 12.5),
                      ],
                      const SizedBox(height: 8),
                      _buildDialogDetailRow(
                        'Status:',
                        invoiceMap['status'] ?? '',
                        fontSize: 12.5,
                        valueStyle: GoogleFonts.manrope(
                          fontSize: 12.5,
                          color: isCancelable ? const Color(0xFF166534) : const Color(0xFF64748B),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildDialogDetailRow('Quantity:', '${formatQtl(rawQty, context)} (${rawQty.toStringAsFixed(0)} kg)', fontSize: 12.5),
                      if (notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildDialogDetailRow('Notes:', notes, fontSize: 12.5),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (isCancelable) ...[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF991B1B),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _confirmAndCancelBooking(slot, parentDialogContext: ctx),
                          child: Text(
                            'Cancel Slot',
                            style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          context.tr('done'),
                          style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      body: RefreshIndicator(
        color: AppColors.canopy,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header & Primary CTA
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('grainSlotBooking'),
                          style: GoogleFonts.fraunces(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('selectWarehouseSub'),
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      elevation: 2,
                    ),
                    onPressed: () => _openBookingModal(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 16, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          context.tr('bookSlotBtn'),
                          style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Error banner if any
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.manrope(
                            color: const Color(0xFF991B1B),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: (_isLoading || _isRetrying) ? null : _loadData,
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFF991B1B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: _isRetrying
                            ? const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Retry', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 2. Search Bar with Filter Icon
              Row(
                children: [
                    Expanded(
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchTerm = val),
                          style: GoogleFonts.manrope(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
                          decoration: InputDecoration(
                            hintText: context.tr('searchWarehousePlaceholder'),
                            hintStyle: GoogleFonts.manrope(color: const Color(0xFF94A3B8), fontSize: 13.5),
                            prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF15302A), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: _showWarehouseFilterSheet,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _hasWarehouseFilters ? const Color(0xFFE7F4EB) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasWarehouseFilters ? AppColors.canopy : const Color(0xFFCBD5E1),
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.filter_list_rounded,
                          size: 22,
                          color: _hasWarehouseFilters ? AppColors.canopy : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

              // 3. Harvest-Ready Crops & Collection Slot Booking
              if (_crops.isNotEmpty) ...[
                Text(
                  'Harvest-Ready Crops',
                  style: GoogleFonts.fraunces(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 156,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _crops.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (ctx, idx) {
                      final crop = _crops[idx];
                      final cropId = crop['id']?.toString() ?? '';
                      final cropName = (crop['crop_name'] ?? crop['crop_type'] ?? 'Crop').toString();
                      final cropType = (crop['crop_type'] ?? '').toString();
                      final acres = (crop['acres'] as num?)?.toDouble() ?? 0.0;
                      final ready = _isCropHarvestReady(crop);
                      final activeBooking = cropId.isNotEmpty ? _findActiveBookingForCrop(cropId) : null;
                      final stageText = ready ? 'Harvest Ready' : (crop['status'] ?? 'Growing').toString();

                      return Container(
                        width: 224,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: ready ? AppColors.canopy.withValues(alpha: 0.45) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    cropName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: ready ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    stageText,
                                    style: GoogleFonts.manrope(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: ready ? const Color(0xFF166534) : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$cropType · ${acres.toStringAsFixed(1)} Ac',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            if (activeBooking != null)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Slot Booked (${(activeBooking['status'] ?? 'pending').toString().toUpperCase()})',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.manrope(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                              )
                            else
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: ready
                                      ? () => _openBookingModal(
                                            cropId: cropId,
                                            initialGrainType: cropType,
                                            initialQuantityKg: (acres > 0 ? acres * 500 : 500),
                                          )
                                      : () => _markCropHarvestReady(crop),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ready ? AppColors.forest : const Color(0xFFE7F4EB),
                                    foregroundColor: ready ? Colors.white : AppColors.forest,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    elevation: 0,
                                  ),
                                  child: Text(
                                    ready ? 'Book Harvest Slot' : 'Mark Harvest Ready',
                                    style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 4. Available Warehouses Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.tr('availableWarehouses'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F4EB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_filteredWarehouses.length} ${CropTranslationHelper.isTelugu(context) ? 'అందుబాటులో ఉన్నాయి' : 'Available'}',
                      style: GoogleFonts.manrope(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF28653F),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF7BC79A)),
                  ),
                )
              else if (_filteredWarehouses.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      context.tr('noWarehousesFound'),
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredWarehouses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (ctx, index) {
                    final wh = _filteredWarehouses[index];
                    final totalKg = (wh['total_capacity_kg'] as num?)?.toDouble() ?? (wh['capacity'] as num?)?.toDouble() ?? 500000.0;
                    final availKg = (wh['available_capacity'] as num?)?.toDouble() ?? (wh['available'] as num?)?.toDouble() ?? totalKg;
                    final usedKg = (wh['current_load_kg'] as num?)?.toDouble() ?? (totalKg - availKg).clamp(0.0, totalKg);

                    final totalQtl = (totalKg / 100).round();
                    final availQtl = (availKg / 100).round();
                    final usedQtl = (usedKg / 100).round();

                    final availRatio = totalKg > 0 ? (availKg / totalKg) : 0.0;
                    final isHighCap = availQtl >= 1000 || availRatio >= 0.4;
                    final isMedCap = availQtl > 0 && !isHighCap;

                    final tagText = wh['status'] as String? ??
                        (isHighCap
                            ? context.tr('highCapacity')
                            : isMedCap
                                ? context.tr('mediumCapacity')
                                : context.tr('lowCapacity'));

                    final tagColor = isHighCap
                        ? const Color(0xFF166534)
                        : isMedCap
                            ? const Color(0xFF92400E)
                            : const Color(0xFF64748B);

                    final tagBg = isHighCap
                        ? const Color(0xFFE7F4EB)
                        : isMedCap
                            ? const Color(0xFFFEF3C7)
                            : const Color(0xFFF1F5F9);

                    final progressRatio = totalKg > 0 ? (usedKg / totalKg).clamp(0.0, 1.0) : 0.0;
                    final acceptedCrops = _acceptedCropsForWarehouse(wh);

                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _showWarehouseDetailsSheet(wh),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x08000000),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      WarehouseIcon(
                                        size: 24,
                                        bgColor: isHighCap ? const Color(0xFFE7F4EB) : const Color(0xFFFEF3C7),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              CropTranslationHelper.translateWarehouseName(wh['name'] ?? 'Warehouse', context),
                                              style: GoogleFonts.fraunces(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF1E293B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '📍 ${wh['address'] ?? 'Kurnool, AP'}',
                                              style: GoogleFonts.manrope(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: tagBg,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '• ${CropTranslationHelper.translateWarehouseStatus(tagText, context)}',
                                                style: GoogleFonts.manrope(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: tagColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      CropTranslationHelper.isTelugu(context) ? 'అందుబాటులో' : 'Available',
                                      style: GoogleFonts.manrope(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    RichText(
                                      text: TextSpan(
                                        text: '$availQtl ',
                                        style: GoogleFonts.fraunces(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF1E293B),
                                        ),
                                        children: [
                                          TextSpan(
                                            text: CropTranslationHelper.translateUnit('qtl', context),
                                            style: GoogleFonts.manrope(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      CropTranslationHelper.isTelugu(context)
                                          ? 'మొత్తం $totalQtl ${CropTranslationHelper.translateUnit('qtl', context)}'
                                          : 'Total $totalQtl Qtl',
                                      style: GoogleFonts.manrope(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: progressRatio,
                                minHeight: 6,
                                backgroundColor: const Color(0xFFF1F5F9),
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.forest),
                              ),
                            ),
                            const SizedBox(height: 6),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    CropTranslationHelper.isTelugu(context)
                                        ? 'వాడినవి: $usedQtl ${CropTranslationHelper.translateUnit('qtl', context)}'
                                        : 'Used: $usedQtl Qtl',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    CropTranslationHelper.isTelugu(context)
                                        ? 'అందుబాటులో: $availQtl ${CropTranslationHelper.translateUnit('qtl', context)}'
                                        : 'Available: $availQtl Qtl',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    CropTranslationHelper.isTelugu(context)
                                        ? 'మొత్తం: $totalQtl ${CropTranslationHelper.translateUnit('qtl', context)}'
                                        : 'Total: $totalQtl Qtl',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                            if (acceptedCrops.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: acceptedCrops.take(4).map((c) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${getGrainEmoji(c)} ${CropTranslationHelper.translateCropName(c, context)}',
                                      style: GoogleFonts.manrope(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Tap for warehouse & crop details',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.canopyDeep,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.canopyDeep),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                    },
                ),
              const SizedBox(height: 24),

              // 4. Recent Bookings & Delivery Slots Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.tr('yourPastBookings'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_sortedFilteredBookings.length > 3)
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => setState(() => _showAllBookings = !_showAllBookings),
                      child: Text(
                        _showAllBookings ? 'Show Less' : '${context.tr('viewAll')} (${_sortedFilteredBookings.length}) >',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF28653F),
                        ),
                      ),
                    ),
                ],
              ),
              if (_bookings.isNotEmpty) ...[
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final opt in [
                        {'key': 'All', 'label': 'All (${_bookings.length})'},
                        {
                          'key': 'Active',
                          'label': 'Active (${_bookings.where(_isBookingCancelable).length})'
                        },
                        {
                          'key': 'Closed',
                          'label': 'Completed / Cancelled (${_bookings.where((b) => !_isBookingCancelable(b)).length})'
                        },
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: _bookingStatusFilter == opt['key'],
                            label: Text(
                              opt['label']!,
                              style: GoogleFonts.manrope(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _bookingStatusFilter == opt['key']
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                            selectedColor: AppColors.forest,
                            backgroundColor: const Color(0xFFF1F5F9),
                            onSelected: (_) => setState(() {
                              _bookingStatusFilter = opt['key']!;
                              _showAllBookings = false;
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),

              if (_sortedFilteredBookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      const Text('🚚', style: TextStyle(fontSize: 32)),
                      const SizedBox(height: 6),
                      Text(
                        _bookings.isEmpty ? context.tr('noBookingsYet') : 'No bookings in this filter',
                        style: GoogleFonts.fraunces(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forest,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Book a warehouse drop-off slot for direct gate-in without waiting in queue.',
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          color: const Color(0xFF64748B),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        ),
                        onPressed: () => _openBookingModal(),
                        child: Text(
                          context.tr('bookFirstSlot'),
                          style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _showAllBookings
                      ? _sortedFilteredBookings.length
                      : (_sortedFilteredBookings.length > 3 ? 3 : _sortedFilteredBookings.length),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, index) {
                    final slot = _sortedFilteredBookings[index];
                    final dateInfo = formatDateParts(slot['booking_date'] as String?);
                    final wh = _bookingWarehouse(slot);
                    final whName = wh?['name']?.toString() ?? 'Warehouse Hub';
                    final slotTime = slot['slot_time']?.toString() ?? '';
                    final deliveryAddr = slot['delivery_address']?.toString() ?? '';

                    final statusStr = (slot['status'] as String? ?? 'confirmed').toLowerCase();
                    final isConfirmed = statusStr == 'confirmed' || statusStr == 'approved';
                    final isPending = statusStr == 'pending';
                    final isCancelable = _isBookingCancelable(slot);

                    final statusDotColor = isConfirmed
                        ? const Color(0xFF166534)
                        : isPending
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF94A3B8);

                    final statusTextColor = isConfirmed
                        ? const Color(0xFF166534)
                        : isPending
                            ? const Color(0xFF92400E)
                            : const Color(0xFF475569);

                    final statusBgColor = isConfirmed
                        ? const Color(0xFFDCFCE7)
                        : isPending
                            ? const Color(0xFFFEF3C7)
                            : const Color(0xFFF1F5F9);

                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _showBookingDetailsModal(slot),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x05000000),
                              blurRadius: 14,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Grain type thumbnail image
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    getGrainAsset(slot['grain_type'] as String?),
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 52,
                                      height: 52,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFE7F4EB),
                                        borderRadius: BorderRadius.all(Radius.circular(10)),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        getGrainEmoji(slot['grain_type'] as String?),
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        CropTranslationHelper.translateWarehouseName(whName, context),
                                        style: GoogleFonts.fraunces(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF1E293B),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: statusDotColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              '${dateInfo.day} ${dateInfo.monthYear}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.manrope(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (deliveryAddr.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          '📍 $deliveryAddr',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.manrope(
                                            fontSize: 11,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusBgColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    CropTranslationHelper.translateStatus(slot['status'] as String? ?? 'Confirmed', context).toUpperCase(),
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: statusTextColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right, size: 18, color: Color(0xFF94A3B8)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(height: 1, color: const Color(0xFFF1F5F9)),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${getGrainEmoji(slot['grain_type'])} ${CropTranslationHelper.translateCropName(slot['grain_type'] ?? 'Grain', context)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '${formatQtl(slot['quantity_kg'], context)}${slotTime.isNotEmpty ? ' • $slotTime' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF166534),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (isCancelable) ...[
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.cancel_outlined, size: 15),
                                    label: const Text('Cancel Booking'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF991B1B),
                                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      textStyle: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w700),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    onPressed: () => _confirmAndCancelBooking(slot),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Recent Grain Sale Offers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: _openYieldEstimatorSheet,
                    icon: const Icon(Icons.calculate_outlined, size: 17, color: AppColors.forest),
                    label: Text(
                      'Yield',
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openSubmitOfferModal,
                    icon: const Icon(Icons.add_circle_outline, size: 17, color: AppColors.canopy),
                    label: Text(
                      'Offer',
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.canopy,
                      ),
                    ),
                  ),
                ],
              ),
              if (_grainSales.isNotEmpty) ...[
                const SizedBox(height: 10),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _grainSales.length > 5 ? 5 : _grainSales.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final sale = _grainSales[idx];
                    final crop = sale['crop_type']?.toString() ?? 'Grain';
                    final grade = sale['grade']?.toString() ?? 'A';
                    final qtyKg = (sale['quantity_kg'] as num?)?.toDouble() ?? 0.0;
                    final goodKg = (sale['good_material_kg'] as num?)?.toDouble() ?? 0.0;
                    final totalAmt = (sale['total_amount'] as num?)?.toDouble() ?? 0.0;
                    final status = (sale['status']?.toString() ?? 'pending').toUpperCase();
                    final canWithdraw = status == 'PENDING' && sale['id'] != null;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Text(getGrainEmoji(crop), style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${CropTranslationHelper.translateCropName(crop, context)} · Grade $grade',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${qtyKg.toStringAsFixed(0)} kg${goodKg > 0 ? ' · Net ${goodKg.toStringAsFixed(0)} kg' : ''}',
                                  style: GoogleFonts.manrope(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: status == 'PAID' || status == 'APPROVED'
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status,
                                  style: GoogleFonts.manrope(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: status == 'PAID' || status == 'APPROVED'
                                        ? const Color(0xFF166534)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                              if (totalAmt > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '₹${NumberFormat('#,##,###').format(totalAmt.round())}',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.forest,
                                  ),
                                ),
                              ],
                              if (canWithdraw) ...[
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () => _withdrawOffer(sale['id'].toString()),
                                  child: Text(
                                    'Withdraw',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 24),

              // 5. Today's APMC Mandi Market Rates
              if (_marketRates.isNotEmpty) ...[
                const Divider(color: Color(0xFFE2E8F0)),
                const SizedBox(height: 14),
                Text(
                  context.tr('todaysMandiKurnool'),
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF64748B),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 108,
                  ),
                  itemCount: _marketRates.length > 4 ? 4 : _marketRates.length,
                  itemBuilder: (ctx, idx) {
                    final rate = _marketRates[idx];
                    final pricePerKg = (rate['price_per_kg'] as num?)?.toDouble() ?? 0.0;
                    final pricePerQtl = (pricePerKg * 100).round();

                    final cropType = rate['crop_type'] as String? ?? '';
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              // Crop image thumbnail
                              ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Image.asset(
                                  getGrainAsset(cropType),
                                  width: 30,
                                  height: 30,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Text(
                                    getGrainEmoji(cropType),
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  CropTranslationHelper.translateCropName(cropType, context),
                                  style: GoogleFonts.manrope(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E293B),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE7F4EB),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  CropTranslationHelper.translateGrade('Grade ${rate['grade'] ?? 'A'}', context),
                                  style: GoogleFonts.manrope(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF166534),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          RichText(
                            text: TextSpan(
                              text: '₹${NumberFormat('#,##,###').format(pricePerQtl)} ',
                              style: GoogleFonts.fraunces(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.forest,
                              ),
                              children: [
                                TextSpan(
                                  text: ' ${CropTranslationHelper.translateUnit('/qtl', context)}',
                                  style: GoogleFonts.manrope(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '₹$pricePerKg ${CropTranslationHelper.translateUnit('/kg', context)}',
                            style: GoogleFonts.manrope(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _markCropHarvestReady(Map<String, dynamic> crop) async {
    final cropId = crop['id']?.toString();
    if (cropId == null || cropId.isEmpty) return;
    final today = DateTime.now().toIso8601String().split('T')[0];
    try {
      await _repository.updateCrop(
        cropId: cropId,
        updates: {
          'status': 'Harvest',
          'lifecycle_status': 'harvested',
          'harvest_date': crop['harvest_date'] ?? today,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Crop marked Harvest Ready! You can now book a harvest slot.'),
            backgroundColor: AppColors.canopy,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: AppColors.alert),
        );
      }
    }
  }

  Future<void> _openYieldEstimatorSheet() async {
    String selectedCrop = 'Cotton';
    String selectedGrade = 'A';
    final acresController = TextEditingController(text: '5');
    Map<String, dynamic>? estimate;
    bool busy = false;
    String? err;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Yield & Revenue Estimator',
                  style: GoogleFonts.fraunces(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.forest),
                ),
                const SizedBox(height: 12),
                if (err != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                    child: Text(err!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                DropdownButtonFormField<String>(
                  value: selectedCrop,
                  decoration: const InputDecoration(labelText: 'Crop Type', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Cotton', child: Text('Cotton')),
                    DropdownMenuItem(value: 'Paddy', child: Text('Paddy / Rice')),
                    DropdownMenuItem(value: 'Maize', child: Text('Maize')),
                    DropdownMenuItem(value: 'Groundnut', child: Text('Groundnut')),
                    DropdownMenuItem(value: 'Chilli', child: Text('Chilli')),
                    DropdownMenuItem(value: 'Turmeric', child: Text('Turmeric')),
                  ],
                  onChanged: (v) => setSheetState(() => selectedCrop = v ?? 'Cotton'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: acresController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Cultivated Area (Acres)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedGrade,
                  decoration: const InputDecoration(labelText: 'Expected Grade', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('Grade A')),
                    DropdownMenuItem(value: 'B', child: Text('Grade B')),
                    DropdownMenuItem(value: 'C', child: Text('Grade C')),
                  ],
                  onChanged: (v) => setSheetState(() => selectedGrade = v ?? 'A'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final acres = double.tryParse(acresController.text.trim()) ?? 0;
                          if (acres <= 0) {
                            setSheetState(() => err = 'Enter cultivated area greater than 0 acres.');
                            return;
                          }
                          setSheetState(() {
                            busy = true;
                            err = null;
                          });
                          try {
                            final res = await _repository.getYieldEstimate(
                              cropType: selectedCrop,
                              acres: acres,
                              grade: selectedGrade,
                            );
                            setSheetState(() {
                              estimate = res;
                              busy = false;
                            });
                          } catch (e) {
                            setSheetState(() {
                              busy = false;
                              err = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.forest, foregroundColor: Colors.white),
                  child: Text(busy ? 'Calculating...' : 'Estimate Payout'),
                ),
                if (estimate != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F4EB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expected Yield: ${((estimate!['expected_yield_kg'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} kg',
                          style: GoogleFonts.manrope(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.forest),
                        ),
                        if (estimate!['estimated_revenue'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Estimated Revenue: ₹${NumberFormat('#,##,###').format(((estimate!['estimated_revenue'] as num?)?.toDouble() ?? 0).round())}',
                            style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.canopyDeep),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    acresController.dispose();
  }

  Future<void> _withdrawOffer(String saleId) async {
    try {
      await _repository.cancelGrainSale(saleId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Grain offer withdrawn.'), backgroundColor: AppColors.canopy),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: AppColors.alert),
        );
      }
    }
  }

  Future<void> _openSubmitOfferModal() async {
    String selectedCrop = 'Cotton';
    String selectedGrade = 'A';
    final qtyController = TextEditingController(text: '500');
    final priceController = TextEditingController(text: '70');
    final notesController = TextEditingController();
    bool submitting = false;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Submit Grain Selling Offer',
                  style: GoogleFonts.fraunces(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.forest),
                ),
                const SizedBox(height: 12),
                if (sheetError != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(sheetError!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                DropdownButtonFormField<String>(
                  value: selectedCrop,
                  decoration: const InputDecoration(labelText: 'Crop Type', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Cotton', child: Text('Cotton')),
                    DropdownMenuItem(value: 'Paddy', child: Text('Paddy / Rice')),
                    DropdownMenuItem(value: 'Maize', child: Text('Maize')),
                    DropdownMenuItem(value: 'Groundnut', child: Text('Groundnut')),
                    DropdownMenuItem(value: 'Wheat', child: Text('Wheat')),
                    DropdownMenuItem(value: 'Pulses', child: Text('Pulses')),
                    DropdownMenuItem(value: 'Soybean', child: Text('Soybean')),
                  ],
                  onChanged: (v) => setSheetState(() => selectedCrop = v ?? 'Cotton'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedGrade,
                  decoration: const InputDecoration(labelText: 'Quality Grade', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('Grade A')),
                    DropdownMenuItem(value: 'B', child: Text('Grade B')),
                    DropdownMenuItem(value: 'C', child: Text('Grade C')),
                  ],
                  onChanged: (v) => setSheetState(() => selectedGrade = v ?? 'A'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity (kg)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Asking Price (₹/kg)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes (Optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final qty = double.tryParse(qtyController.text.trim()) ?? 0;
                          final price = double.tryParse(priceController.text.trim()) ?? 0;
                          if (qty <= 0 || qty > 10000000) {
                            setSheetState(() => sheetError = 'Enter a valid quantity in kg.');
                            return;
                          }
                          if (price <= 0) {
                            setSheetState(() => sheetError = 'Enter a valid asking price per kg.');
                            return;
                          }
                          setSheetState(() {
                            submitting = true;
                            sheetError = null;
                          });
                          try {
                            await _repository.submitGrainSale(
                              cropType: selectedCrop,
                              grade: selectedGrade,
                              quantityKg: qty,
                              pricePerKg: price,
                              notes: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Grain selling offer submitted!'), backgroundColor: AppColors.canopy),
                              );
                              _loadData();
                            }
                          } catch (e) {
                            setSheetState(() {
                              submitting = false;
                              sheetError = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(submitting ? 'Submitting...' : 'Submit Offer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    qtyController.dispose();
    priceController.dispose();
    notesController.dispose();
  }

  void _showWarehouseFilterSheet() {
    final districts = <String>{'All'};
    for (final w in _warehouses) {
      final d = w['district'] as String? ?? w['address']?.toString().split(',').last.trim();
      if (d != null && d.isNotEmpty) districts.add(d);
    }

    String tempDistrict = _filterDistrict ?? 'All';
    double tempMinCap = _minCapacityKg ?? 0.0;
    bool tempAvail = _filterAvailableOnly;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter Warehouses',
                        style: GoogleFonts.fraunces(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forest,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempDistrict = 'All';
                            tempMinCap = 0.0;
                            tempAvail = false;
                          });
                        },
                        child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF2E7D5B))),
                      ),
                    ],
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 14),
                  const Text('District / Region', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: districts.map((d) {
                      final isSelected = tempDistrict.toLowerCase() == d.toLowerCase();
                      return ChoiceChip(
                        label: Text(d, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isSelected ? Colors.white : const Color(0xFF334155))),
                        selected: isSelected,
                        selectedColor: AppColors.forest,
                        backgroundColor: const Color(0xFFF1F5F9),
                        onSelected: (val) {
                          setModalState(() => tempDistrict = d);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available Capacity Only', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                    subtitle: const Text('Hide warehouses that are at 100% capacity', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                    value: tempAvail,
                    activeColor: AppColors.canopy,
                    onChanged: (v) => setModalState(() => tempAvail = v),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _filterDistrict = tempDistrict;
                          _minCapacityKg = tempMinCap;
                          _filterAvailableOnly = tempAvail;
                        });
                        Navigator.pop(sheetCtx);
                      },
                      child: const Text('Apply Filter', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

}
