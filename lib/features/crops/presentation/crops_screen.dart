import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/crop_translation_helper.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/utils/form_validators.dart';
import '../../../core/utils/land_validation.dart';
import '../../../data/repositories/farmer_repository.dart';

class CropVariety {
  final String value;
  final String label;
  final String emoji;

  const CropVariety({required this.value, required this.label, required this.emoji});
}

const List<CropVariety> kCropVarieties = [
  CropVariety(value: 'Cotton', label: 'Cotton (Bollgard II)', emoji: '🌸'),
  CropVariety(value: 'Rice', label: 'Rice / Paddy (BPT 5204)', emoji: '🌾'),
  CropVariety(value: 'Maize', label: 'Hybrid Maize (NK 6240)', emoji: '🌽'),
  CropVariety(value: 'Groundnut', label: 'Groundnut (K-6)', emoji: '🥜'),
  CropVariety(value: 'Wheat', label: 'Wheat', emoji: '🌾'),
  CropVariety(value: 'Pulses', label: 'Red Gram / Pulses', emoji: '🌱'),
  CropVariety(value: 'Sugarcane', label: 'Sugarcane', emoji: '🎋'),
  CropVariety(value: 'Chilli', label: 'Chilli (Teja Variety)', emoji: '🌶️'),
  CropVariety(value: 'Turmeric', label: 'Turmeric', emoji: '🌿'),
  CropVariety(value: 'Other', label: 'Other Crop Variety', emoji: '🌱'),
];

String getCropEmoji(String? type) {
  if (type == null || type.isEmpty) return '🌱';
  final lower = type.toLowerCase();
  for (final c in kCropVarieties) {
    if (c.value.toLowerCase() == lower || c.label.toLowerCase().contains(lower)) {
      return c.emoji;
    }
  }
  return '🌱';
}

int getStageIndex(String? status) {
  if (status == null) return 0;
  final s = status.toLowerCase();
  if (s.contains('sow')) return 0;
  if (s.contains('grow') || s.contains('veg')) return 1;
  if (s.contains('matur') || s.contains('flower')) return 2;
  if (s.contains('harvest')) return 3;
  return 0;
}

const List<String> kGrowthStages = ['Sowing', 'Growing', 'Maturity', 'Harvest'];

class CropsScreen extends StatefulWidget {
  final String? initialCropId;
  final FarmerRepository? repository;
  const CropsScreen({super.key, this.initialCropId, this.repository});

  @override
  State<CropsScreen> createState() => _CropsScreenState();
}

class _CropsScreenState extends State<CropsScreen> {
  late final FarmerRepository _repository = widget.repository ?? FarmerRepository();

  List<Map<String, dynamic>> _crops = [];
  List<Map<String, dynamic>> _visits = [];
  bool _isLoading = true;
  bool _isRetrying = false;
  String? _errorMessage;
  String? _farmerId;
  double _registeredLand = 0.0;

  String _selectedFilter = 'All';
  String? _activeInitialCropId;

  String _formatScheduledDate(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return 'Not scheduled yet';
    try {
      final dt = DateTime.parse(rawDate);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return rawDate;
    }
  }

  @override
  void initState() {
    super.initState();
    _activeInitialCropId = widget.initialCropId;
    ConnectivityService().addOnRestoredListener(_onConnectivityRestored);
    _loadData();
  }

  @override
  void dispose() {
    ConnectivityService().removeOnRestoredListener(_onConnectivityRestored);
    super.dispose();
  }

  void _onConnectivityRestored() {
    // Clear stale connectivity error banner when internet returns
    if (mounted && _errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _loadData() async {
    if (_isRetrying) return;
    if (_crops.isEmpty) {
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
      final fIdFuture = _repository.getFarmerId();
      final cropsFuture = _repository.getCrops();
      final visitsFuture = _repository.getVisits().catchError((_) => <Map<String, dynamic>>[]);
      final profileFuture = _repository.getFarmerProfile().catchError((_) => null);

      final results = await Future.wait([fIdFuture, cropsFuture, visitsFuture, profileFuture]);
      final fId = results[0];
      final cropsData = results[1] as List<Map<String, dynamic>>;
      final visitsData = results[2] as List<Map<String, dynamic>>;
      final profileData = results[3] as Map<String, dynamic>?;

      _farmerId = fId?.toString();
      final regLand = (profileData?['acres_of_land'] as num?)?.toDouble() ?? 0.0;

      if (mounted) {
        setState(() {
          _crops = cropsData;
          _visits = visitsData;
          if (regLand > 0.0) _registeredLand = regLand;
          _isLoading = false;
          _isRetrying = false;
          _errorMessage = null; // Stale error cleared on success!
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = context.tr('errorLoad');
          _isLoading = false;
          _isRetrying = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _activeCrops =>
      _crops.where(LandValidation.isCropUnderCultivation).toList();

  double get _activeCropAcres => LandValidation.calculateCultivatedAcres(_crops);

  double get _harvestedCropAcres => LandValidation.calculateHarvestedAcres(_crops);

  double get _registeredLandholding {
    if (_registeredLand > 0.0) return _registeredLand;
    return _activeCropAcres;
  }

  double get _availableLandAcres {
    if (_registeredLand > 0.0) {
      return LandValidation.calculateAvailableAcres(_registeredLand, _activeCropAcres);
    }
    return 10000.0;
  }

  List<Map<String, dynamic>> get _filteredCrops {
    if (_activeInitialCropId != null && _activeInitialCropId!.isNotEmpty && _selectedFilter == 'All') {
      final matched = _crops.where((c) => c['id']?.toString() == _activeInitialCropId).toList();
      if (matched.isNotEmpty) return matched;
    }
    if (_selectedFilter == 'All') return _crops;
    final filterLower = _selectedFilter.toLowerCase();
    return _crops.where((c) {
      final type = (c['crop_type'] as String? ?? '').toLowerCase();
      final name = (c['crop_name'] as String? ?? '').toLowerCase();
      if (filterLower == 'rice') {
        return type.contains('rice') || type.contains('paddy') || name.contains('rice') || name.contains('paddy');
      }
      if (filterLower == 'pulses') {
        return type.contains('pulses') || type.contains('gram') || name.contains('pulses');
      }
      return type.contains(filterLower) || name.contains(filterLower);
    }).toList();
  }

  String _effectiveCropStatus(Map<String, dynamic> crop) {
    final lifecycle = (crop['lifecycle_status'] ?? crop['lifecycleStatus'] ?? '').toString().trim();
    if (!LandValidation.isCropUnderCultivation(crop)) {
      if (lifecycle.isNotEmpty) {
        return lifecycle[0].toUpperCase() + lifecycle.substring(1);
      }
      final rawStage = (crop['stage'] ?? crop['status'] ?? '').toString().trim();
      if (rawStage.toLowerCase().contains('harvest') ||
          rawStage.toLowerCase() == 'sold' ||
          rawStage.toLowerCase() == 'completed' ||
          rawStage.toLowerCase() == 'failed') {
        return rawStage;
      }
      return 'Harvested';
    }
    return (crop['status'] as String?) ?? (crop['stage'] as String?) ?? 'Sowing';
  }

  Widget _buildLandSummaryCard(
    BuildContext context, {
    required double totalLand,
    required double cultivatedAcres,
    required double availableAcres,
  }) =>
      buildLandSummaryCardWidget(
        context,
        totalLand: totalLand,
        cultivatedAcres: cultivatedAcres,
        availableAcres: availableAcres,
      );

  static Widget buildLandSummaryCardWidget(
    BuildContext context, {
    required double totalLand,
    required double cultivatedAcres,
    required double availableAcres,
  }) {
    final acUnit = CropTranslationHelper.translateUnit('ac', context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text(
                  context.tr('totalLand'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${totalLand.toStringAsFixed(1)} $acUnit',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
          Expanded(
            child: Column(
              children: [
                Text(
                  context.tr('cultivated'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${cultivatedAcres.toStringAsFixed(1)} $acUnit',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
          Expanded(
            child: Column(
              children: [
                Text(
                  context.tr('available'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${availableAcres.toStringAsFixed(1)} $acUnit',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: availableAcres > 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditLandModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _EditLandSheet(
        baselineLand: _registeredLandholding,
        cultivatedAcres: _activeCropAcres,
        harvestedAcres: _harvestedCropAcres,
        onSave: (targetAcres) async {
          await _repository.updateProfile({'acres_of_land': targetAcres});
          if (!mounted) return;
          setState(() {
            _registeredLand = targetAcres;
          });
          final acUnit = CropTranslationHelper.translateUnit('ac', context);
          final updatedAvailable = LandValidation.calculateAvailableAcres(targetAcres, _activeCropAcres);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Total land updated to ${targetAcres.toStringAsFixed(1)} $acUnit (${updatedAvailable.toStringAsFixed(1)} $acUnit free).',
              ),
              backgroundColor: const Color(0xFF28653F),
            ),
          );
          _loadData();
        },
      ),
    );
  }

  void _showAddCropModal() {
    String selectedType = 'Cotton';
    if (_selectedFilter != 'All') {
      final targetLower = _selectedFilter.trim().toLowerCase();
      final matched = kCropVarieties.where(
        (v) => v.value.toLowerCase() == targetLower,
      );
      if (matched.isNotEmpty) {
        selectedType = matched.first.value;
      } else {
        selectedType = 'Other';
      }
    }
    final customTypeController = TextEditingController(
      text: (selectedType == 'Other' && _selectedFilter != 'All') ? _selectedFilter : '',
    );
    final acresController = TextEditingController(text: '2.5');
    final sowingDateController = TextEditingController(
      text: DateTime.now().toIso8601String().split('T')[0],
    );
    final locationController = TextEditingController(text: 'North Canal Plot');
    bool submitting = false;
    bool submitted = false;
    bool customTouched = false;
    bool acresTouched = false;
    bool locationTouched = false;
    String? modalError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final customError = (selectedType == 'Other' && (submitted || customTouched))
                ? FormValidators.validateCustomCropName(customTypeController.text)
                : null;
            final acresError = (submitted || acresTouched)
                ? FormValidators.validateCropAcreage(
                    raw: acresController.text,
                    totalLandAcres: _registeredLand,
                    availableAcres: _availableLandAcres,
                  )
                : null;
            final sowingDateError = submitted
                ? FormValidators.validateSowingDate(sowingDateController.text)
                : null;
            final locationError = (submitted || locationTouched)
                ? FormValidators.validateOptionalPlotLocation(locationController.text)
                : null;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Modal Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE7F4EB),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: Text('🌱', style: TextStyle(fontSize: 20)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('addCropBtn'),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Fraunces',
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF15302A),
                                      ),
                                    ),
                                    Text(
                                      context.tr('manageCropRegistrations'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                          onPressed: () => Navigator.pop(modalContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Land Allocation Summary Card if registered land is known
                    if (_registeredLand > 0.0) ...[
                      _buildLandSummaryCard(
                        modalContext,
                        totalLand: _registeredLand,
                        cultivatedAcres: _activeCropAcres,
                        availableAcres: _availableLandAcres,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Crop Type Dropdown
                    Text(
                      '${context.tr('cropType')} *',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                      ),
                      items: kCropVarieties.map((c) {
                        return DropdownMenuItem(
                          value: c.value,
                          child: Text(
                            '${c.emoji}  ${c.label}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedType = val;
                            modalError = null;
                          });
                        }
                      },
                    ),

                    // Custom variety input if "Other"
                    if (selectedType == 'Other') ...[
                      const SizedBox(height: 12),
                      Text(
                        '${context.tr('cropType')} (Custom) *',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: customTypeController,
                        onChanged: (_) => setModalState(() {
                          customTouched = true;
                          modalError = null;
                        }),
                        decoration: InputDecoration(
                          hintText: 'e.g. Sunflower / Mustard',
                          errorText: customError,
                          errorMaxLines: 2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    // Acres Field
                    Text(
                      '${context.tr('acres')} *',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: acresController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      maxLength: 7,
                      onChanged: (_) => setModalState(() {
                        acresTouched = true;
                        modalError = null;
                      }),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Number of acres (e.g. 4.5)',
                        errorText: acresError,
                        errorMaxLines: 2,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                      ),
                    ),

                    const SizedBox(height: 14),
                    // Sowing Date Field
                    Text(
                      '${context.tr('sowingDate')} *',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: sowingDateController,
                      readOnly: true,
                      decoration: InputDecoration(
                        suffixIcon: const Icon(Icons.calendar_today, size: 18, color: Color(0xFF64748B)),
                        errorText: sowingDateError,
                        errorMaxLines: 2,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: modalContext,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setModalState(() {
                            sowingDateController.text = picked.toIso8601String().split('T')[0];
                            modalError = null;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 14),
                    // Plot Location Note (fixed duplicate Optional)
                    Text(
                      context.tr('plotLocation'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: locationController,
                      onChanged: (_) => setModalState(() {
                        locationTouched = true;
                        modalError = null;
                      }),
                      decoration: InputDecoration(
                        hintText: 'e.g. North Canal Plot',
                        errorText: locationError,
                        errorMaxLines: 2,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                      ),
                    ),

                    const SizedBox(height: 14),
                    // Auto-schedule Notice Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('📅', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.tr('autoScheduledNotice'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF166534),
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Builder(
                      builder: (_) {
                        final enteredAcres = double.tryParse(acresController.text.trim()) ?? 0.0;
                        final isNoLand = _registeredLand > 0.0 && _availableLandAcres <= 0.0001;
                        final isOverLand = _registeredLand > 0.0 && enteredAcres > (_availableLandAcres + 0.0001);

                        String? activeError = modalError;
                        if (isNoLand) {
                          activeError = CropTranslationHelper.isTelugu(context)
                              ? 'నమోదిత భూమి మొత్తం (${_registeredLand.toStringAsFixed(1)} ఎకరాలు) ఇప్పటికే సాగులో ఉంది. కొత్త పంట నమోదుకు అందుబాటులో భూమి లేదు.'
                              : 'All registered land (${_registeredLand.toStringAsFixed(1)} acres) is currently cultivated. No remaining land is available.';
                        } else if (isOverLand) {
                          activeError = CropTranslationHelper.isTelugu(context)
                              ? 'పంట విస్తీర్ణం (${enteredAcres.toStringAsFixed(1)} ఎకరాలు) మిగిలిన అందుబాటులో ఉన్న భూమి (${_availableLandAcres.toStringAsFixed(1)} ఎకరాలు) కంటే ఎక్కువగా ఉంది.'
                              : 'Crop area (${enteredAcres.toStringAsFixed(1)} acres) exceeds remaining available land (${_availableLandAcres.toStringAsFixed(1)} acres of ${_registeredLand.toStringAsFixed(1)} total registered acres).';
                        }

                        if (activeError == null) return const SizedBox.shrink();

                        return Column(
                          children: [
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFCA5A5)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Color(0xFF991B1B), size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          activeError,
                                          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (isNoLand || isOverLand) ...[
                                    const SizedBox(height: 6),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: () {
                                          Navigator.pop(modalContext);
                                          _showEditLandModal();
                                        },
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          foregroundColor: const Color(0xFF15302A),
                                        ),
                                        icon: const Icon(Icons.edit_note_rounded, size: 16),
                                        label: Text(
                                          context.tr('editLand'),
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 20),
                    // Actions
                    Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 48,
                            child: TextButton(
                              onPressed: () => Navigator.pop(modalContext),
                              style: TextButton.styleFrom(
                                backgroundColor: const Color(0xFFF1F5F9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: Text(
                                context.tr('cancel'),
                                style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 48,
                            child: Builder(
                              builder: (_) {
                                final enteredAcres = double.tryParse(acresController.text.trim()) ?? 0.0;
                                final isNoLand = _registeredLand > 0.0 && _availableLandAcres <= 0.0001;
                                final isOverLand = _registeredLand > 0.0 && enteredAcres > (_availableLandAcres + 0.0001);
                                final isSubmitValid = !submitting && !isNoLand && !isOverLand;

                                return ElevatedButton(
                                  onPressed: isSubmitValid
                                      ? () async {
                                          final customCheck = selectedType == 'Other'
                                              ? FormValidators.validateCustomCropName(customTypeController.text)
                                              : null;
                                          final acresCheck = FormValidators.validateCropAcreage(
                                            raw: acresController.text,
                                            totalLandAcres: _registeredLand,
                                            availableAcres: _availableLandAcres,
                                          );
                                          final dateCheck = FormValidators.validateSowingDate(
                                            sowingDateController.text,
                                          );
                                          final locCheck = FormValidators.validateOptionalPlotLocation(
                                            locationController.text,
                                          );

                                          final firstErr = customCheck ?? acresCheck ?? dateCheck ?? locCheck;
                                          if (firstErr != null) {
                                            setModalState(() {
                                              submitted = true;
                                              modalError = firstErr;
                                            });
                                            return;
                                          }

                                          final double acresVal = double.parse(acresController.text.trim());
                                          if (_registeredLand > 0.0 && acresVal > (_availableLandAcres + 0.0001)) {
                                            setModalState(() {
                                              submitted = true;
                                              modalError = 'Crop area (${acresVal.toStringAsFixed(1)} acres) exceeds remaining available land (${_availableLandAcres.toStringAsFixed(1)} acres of ${_registeredLand.toStringAsFixed(1)} total registered acres).';
                                            });
                                            return;
                                          }

                                      final cropTypeToRegister = selectedType == 'Other'
                                          ? customTypeController.text.trim()
                                          : selectedType;
                                      final sowingDateStr = sowingDateController.text.trim();

                                      final cropRegisteredMsg = context.tr('cropRegistered');
                                      final modalNavigator = Navigator.of(modalContext);
                                      final rootMessenger = ScaffoldMessenger.of(context);

                                      _farmerId ??= (await _repository.getFarmerId())?.toString();

                                      if (_farmerId == null) {
                                        if (!modalContext.mounted) return;
                                        setModalState(() => modalError = 'Authentication required. Please log in to add crops.');
                                        return;
                                      }

                                      if (!modalContext.mounted) return;
                                      setModalState(() {
                                        submitting = true;
                                        modalError = null;
                                      });

                                      try {
                                        await _repository.addCrop(
                                          farmerId: _farmerId!,
                                          cropType: cropTypeToRegister,
                                          acres: acresVal,
                                          sowingDate: sowingDateStr,
                                          location: locationController.text.trim(),
                                          status: 'Sowing',
                                        );

                                        if (mounted) {
                                          modalNavigator.pop();
                                          rootMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(cropRegisteredMsg),
                                              backgroundColor: const Color(0xFF28653F),
                                            ),
                                          );
                                          _loadData();
                                        }
                                      } catch (err) {
                                        if (!modalContext.mounted) return;
                                        setModalState(() {
                                          submitting = false;
                                          modalError = 'Failed to add crop: ${err.toString().replaceAll('Exception: ', '').replaceAll('PostgresException(message: ', '')}';
                                        });
                                      }
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isSubmitValid ? const Color(0xFF28653F) : const Color(0xFF94A3B8),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: const Color(0xFF94A3B8),
                                disabledForegroundColor: Colors.white70,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: isSubmitValid ? 2 : 0,
                              ),
                              child: submitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : Text(
                                      context.tr('saveCrop'),
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                    ),
                            );
                          },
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
      },
    );
  }

  // ignore: unused_element
  void _showEditCropModal(Map<String, dynamic> crop) {}

  // ignore: unused_element
  void _confirmDeleteCrop(Map<String, dynamic> crop) {}
/*

    final acresController = TextEditingController(
      text: currentCropAcres.toString(),
    );
    final locationController = TextEditingController(
      text: crop['notes'] as String? ?? '',
    );
    final initialComment = (crop['farmer_comment'] ?? crop['comment']) as String? ?? '';
    final commentController = TextEditingController(text: initialComment);
    String currentStatus = (crop['status'] as String? ?? 'Sowing');
    bool updating = false;
    String? modalError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${context.tr('editCrop')} - ${crop['crop_name'] ?? crop['crop_type']}',
                          style: const TextStyle(
                            fontFamily: 'Fraunces',
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF15302A),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (_registeredLand > 0.0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text('Total Land', style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text('${_registeredLand.toStringAsFixed(1)} ac', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                              ],
                            ),
                            Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
                            Column(
                              children: [
                                const Text('Other Crops', style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text('${otherCropsAcres.toStringAsFixed(1)} ac', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2563EB))),
                              ],
                            ),
                            Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
                            Column(
                              children: [
                                const Text('Max Allowed', style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                  '${availableForThisCrop.toStringAsFixed(1)} ac',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: availableForThisCrop > 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (modalError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Color(0xFF991B1B), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                modalError!,
                                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    Text(
                      '${context.tr('acres')} *',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: acresController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Text(
                      'Growth Stage *',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: kGrowthStages.contains(currentStatus) ? currentStatus : 'Sowing',
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      items: kGrowthStages
                          .map((st) => DropdownMenuItem(value: st, child: Text(st)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => currentStatus = val);
                        }
                      },
                    ),

                    const SizedBox(height: 14),
                    Text(
                      '${context.tr('plotLocation')} (Optional)',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Text(
                      'Farmer Comment / Update Note (Optional)',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: commentController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'e.g. Harvesting started today. Crop is ready for collection.',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: updating
                            ? null
                            : () async {
                                final acres = double.tryParse(acresController.text.trim()) ?? 1.0;
                                if (acres <= 0 || acres > 10000) {
                                  setModalState(() => modalError = 'Please enter a valid acreage (1 to 10,000 acres).');
                                  return;
                                }
                                if (_registeredLand > 0.0 && acres > (availableForThisCrop + 0.001)) {
                                  setModalState(() => modalError = 'Crop area (${acres.toStringAsFixed(1)} acres) exceeds remaining available land (${availableForThisCrop.toStringAsFixed(1)} acres of ${_registeredLand.toStringAsFixed(1)} total registered acres).');
                                  return;
                                }

                                final commentText = commentController.text.trim();
                                setModalState(() {
                                  updating = true;
                                  modalError = null;
                                });
                                 try {
                                  // Build payload — omit farmer_comment when empty.
                                  // Backend rejects empty string with 422: "comment cannot
                                  // be empty or whitespace only". Empty field = "keep existing".
                                  final Map<String, dynamic> updatePayload = {
                                    'acres': acres,
                                    'status': currentStatus,
                                    'notes': locationController.text.trim(),
                                    if (commentText.isNotEmpty) 'farmer_comment': commentText,
                                  };
                                  await _repository.updateCrop(
                                    cropId: crop['id'],
                                    updates: updatePayload,
                                  );
                                  if (mounted) {
                                    crop['acres'] = acres;
                                    crop['status'] = currentStatus;
                                    crop['stage'] = currentStatus;
                                    crop['notes'] = locationController.text.trim();
                                    if (commentText.isNotEmpty) crop['farmer_comment'] = commentText;
                                    Navigator.pop(modalCtx);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(context.tr('cropUpdated'))),
                                    );
                                    _loadData();
                                  }

                                } catch (e) {
                                  String errorMsg = 'Failed to update crop field.';
                                  if (e is DioException) {
                                    final data = e.response?.data;
                                    if (data is Map) {
                                      errorMsg = data['message'] as String? ?? data['detail']?.toString() ?? errorMsg;
                                    }
                                  } else {
                                    errorMsg = e.toString();
                                  }
                                  setModalState(() {
                                    updating = false;
                                    modalError = errorMsg;
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF28653F),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: updating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Update Crop', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ignore: unused_element
  void _confirmDeleteCrop(Map<String, dynamic> crop) {
    final reasonController = TextEditingController();
    String? reasonError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool deleting = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) => AlertDialog(
            title: Text(context.tr('deleteCrop')),
            content: deleting
                ? const Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF28653F)),
                      ),
                      SizedBox(width: 16),
                      Text('Deleting crop...'),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('deleteCropConfirm')),
                      const SizedBox(height: 14),
                      const Text(
                        'Reason for deletion *',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: reasonController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'e.g. Crop damaged due to heavy rainfall.',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          errorText: reasonError,
                        ),
                      ),
                    ],
                  ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            actions: deleting
                ? []
                : [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(context.tr('cancel')),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final reason = reasonController.text.trim();
                        if (reason.length < 3) {
                          setDialogState(() => reasonError = 'Reason for deletion must be at least 3 characters.');
                          return;
                        }
                        setDialogState(() {
                          reasonError = null;
                          deleting = true;
                        });
                        try {
                          await _repository.deleteCrop(crop['id'], reason: reason);
                          if (mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.tr('cropDeleted'))),
                            );
                            setState(() {
                              _crops.removeWhere((c) => c['id']?.toString() == crop['id']?.toString());
                            });
                            _loadData();
                          }
                        } catch (e) {
                          final errorMsg = e.toString().replaceAll('Exception: ', '').replaceAll('ApiException: ', '').trim();
                          setDialogState(() {
                            deleting = false;
                            reasonError = 'Failed to delete crop. $errorMsg';
                          });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(context.tr('delete')),
                    ),
                  ],
          ),
        );
      },
    );
  }
*/

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: const Color(0xFF28653F),
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Screen Header matching FarmerFields.jsx
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('cropsAndCycles'),
                        style: const TextStyle(
                          fontFamily: 'Fraunces',
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF15302A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr('manageCropRegistrations'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _showAddCropModal,
                  icon: const Icon(Icons.add, size: 18, color: Colors.white),
                  label: Text(
                    context.tr('addCropBtn'),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15302A),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. Registered Landholding Banner matching FarmerFields.jsx
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF15302A), Color(0xFF1F4438)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2615302A),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          context.tr('registeredLandholding'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Color(0xFF7BC79A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          key: const Key('edit_land_button'),
                          borderRadius: BorderRadius.circular(20),
                          onTap: _showEditLandModal,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.edit_note_rounded, size: 15, color: Color(0xFF7BC79A)),
                                const SizedBox(width: 4),
                                Text(
                                  context.tr('editLand'),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _registeredLandholding.toStringAsFixed(1),
                        style: const TextStyle(
                          fontFamily: 'Fraunces',
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          context.tr('acresTotal'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xD9FFFFFF),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Builder(
                    builder: (_) {
                      final activeCount = _activeCrops.length;
                      final harvestedCount = _crops.length - activeCount;
                      final harvestedNote = harvestedCount > 0 ? ' ($harvestedCount harvested)' : '';
                      return Text(
                        _registeredLand > 0.0
                            ? (CropTranslationHelper.isTelugu(context)
                                ? '$activeCount ${context.tr('activeFieldPlots')} • ${_activeCropAcres.toStringAsFixed(1)} ఎకరాలు సాగులో (${_availableLandAcres.toStringAsFixed(1)} ఎకరాలు మిగిలి ఉంది)'
                                : '$activeCount ${context.tr('activeFieldPlots')}$harvestedNote • ${_activeCropAcres.toStringAsFixed(1)} ac cultivated (${_availableLandAcres.toStringAsFixed(1)} ac free)')
                            : '$activeCount ${context.tr('activeFieldPlots')}$harvestedNote',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xB3FFFFFF),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Filter Chips
            if (_crops.isNotEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    'All',
                    'Cotton',
                    'Rice',
                    'Maize',
                    'Groundnut',
                    'Wheat',
                    'Pulses',
                    'Sugarcane',
                    'Chilli',
                    'Turmeric',
                  ].map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(
                          filter == 'All'
                              ? context.tr('allFilter')
                              : CropTranslationHelper.translateCategory(filter, context),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? Colors.white : const Color(0xFF334155),
                          ),
                        ),
                        backgroundColor: const Color(0xFFF1F5F9),
                        selectedColor: const Color(0xFF15302A),
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onSelected: (_) {
                          setState(() {
                            _selectedFilter = filter;
                            _activeInitialCropId = null;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Error Banner
            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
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
                        style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (_isLoading || _isRetrying) ? null : _loadData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF991B1B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

            // 3. Crops List / Empty / Loading
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: Color(0xFF28653F)),
                      SizedBox(height: 14),
                      Text(
                        'Fetching crops from database...',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              )
            else if (_filteredCrops.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x05000000), blurRadius: 16, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    const Text('🌱', style: TextStyle(fontSize: 42)),
                    const SizedBox(height: 10),
                    Text(
                      _selectedFilter == 'All'
                          ? context.tr('noCropsYet')
                          : 'No ${CropTranslationHelper.translateCategory(_selectedFilter, context)} crops yet',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF15302A)),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: 270,
                      child: Text(
                        _selectedFilter == 'All'
                            ? context.tr('registerFirstCrop')
                            : 'Tap Add Crop below to register a ${CropTranslationHelper.translateCategory(_selectedFilter, context)} plot.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _showAddCropModal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15302A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 2,
                      ),
                      icon: const Icon(Icons.add, size: 18, color: Colors.white),
                      label: Text(
                        context.tr('addCropBtn'),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredCrops.length,
                separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
                itemBuilder: (ctx, idx) {
                  final crop = _filteredCrops[idx];
                  return _buildCropCard(crop);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropCard(Map<String, dynamic> crop) {
    final cropType = crop['crop_type'] as String? ?? 'Crop';
    final cropName = crop['crop_name'] as String? ?? cropType;
    final acres = ((crop['acres'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(1);
    final status = _effectiveCropStatus(crop);
    final activeStageIndex = getStageIndex(status);
    final sowingDate = crop['sowing_date'] as String? ?? 'N/A';
    final notes = crop['notes'] as String?;

    // Filter farm visits matching this crop
    final cropVisits = _visits.where((v) {
      return v['crop_id'] == crop['id'];
    }).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F4EB),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(getCropEmoji(cropType), style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cropName.isNotEmpty && cropName.toLowerCase() != cropType.toLowerCase()
                                ? '${CropTranslationHelper.translateCropName(cropType, context)} · $cropName'
                                : CropTranslationHelper.translateCropName(cropType, context),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Fraunces',
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$acres ${CropTranslationHelper.translateUnit('acres', context)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F4EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  CropTranslationHelper.translateStatus(status, context),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sowed Date
          Row(
            children: [
              const Text('📅', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 6),
              Text(
                '${context.tr('sowed')}: ',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
              ),
              Flexible(
                child: Text(
                  sowingDate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B), fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 4-Stage Growth Cycle Timeline matching FarmerFields.jsx
          _buildStageTimeline(crop, activeStageIndex),
          const SizedBox(height: 14),

          // Farm Visits Section
          if (cropVisits.isNotEmpty) ...[
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 12),
            Text(
              context.tr('farmVisits'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 8),
            ...cropVisits.map((v) {
              final isDone = v['status'] == 'completed';
              final visitMonth = v['visit_month'];
              final note = v['notes'] as String? ?? 'Farm Inspection';
              final label = visitMonth != null
                  ? (CropTranslationHelper.isTelugu(context) ? 'నెల $visitMonth సందర్శన' : 'Month $visitMonth Visit')
                  : note;
              final rawDate = (v['scheduled_date'] as String?) ?? (v['scheduledDate'] as String?) ?? (v['visit_date'] as String?);
              final dateText = _formatScheduledDate(rawDate);

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isDone ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                isDone ? '✓' : '!',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: isDone ? const Color(0xFF166534) : const Color(0xFFD97706),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dateText == 'Not scheduled yet'
                                      ? (CropTranslationHelper.isTelugu(context) ? 'ఇంకా షెడ్యూల్ కాలేదు' : dateText)
                                      : (CropTranslationHelper.isTelugu(context) ? 'షెడ్యూల్: $dateText' : 'Scheduled: $dateText'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: dateText == 'Not scheduled yet' ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDone ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        CropTranslationHelper.translateStatus(v['status'] as String? ?? 'scheduled', context),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDone ? const Color(0xFF166534) : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],

          // Plot Identifier
          if (notes != null && notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '📍 $notes',
                style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
              ),
            ),

          // Leaf Disease Scan Action
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => _openLeafScanSheet(crop),
              icon: const Icon(Icons.document_scanner_outlined, size: 16, color: Color(0xFF1B4D3E)),
              label: const Text(
                'Scan Leaf Health',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1B4D3E)),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFCCE2D0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLeafScanSheet(Map<String, dynamic> crop) async {
    final notesController = TextEditingController();
    File? selectedFile;
    bool submitting = false;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> pickImage(ImageSource source) async {
            final picker = ImagePicker();
            final picked = await picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85);
            if (picked == null) return;
            final f = File(picked.path);
            final size = await f.length();
            if (size > 5 * 1024 * 1024) {
              setSheetState(() => sheetError = 'Image size must be 5 MB or less.');
              return;
            }
            setSheetState(() {
              selectedFile = f;
              sheetError = null;
            });
          }

          return Padding(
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
                    'Leaf Health Scan — ${crop['crop_name'] ?? crop['crop_type'] ?? 'Crop'}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF15302A)),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Capture or upload a clear leaf photo for agronomy inspection.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 14),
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
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: submitting ? null : () => pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: submitting ? null : () => pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                  if (selectedFile != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(selectedFile!, height: 150, fit: BoxFit.cover),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Symptoms / Notes (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (selectedFile == null) {
                              setSheetState(() => sheetError = 'Please select or capture a leaf photo.');
                              return;
                            }
                            setSheetState(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await _repository.submitCropInspection(
                                farmerId: _farmerId,
                                cropId: crop['id'],
                                imageFile: selectedFile!,
                                notes: notesController.text.trim(),
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Leaf scan submitted for agronomy review.'),
                                    backgroundColor: Color(0xFF1B4D3E),
                                  ),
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
                      backgroundColor: const Color(0xFF1B4D3E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(submitting ? 'Uploading Scan...' : 'Submit Scan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    notesController.dispose();
  }

  Widget _buildStageTimeline(Map<String, dynamic> crop, int activeStageIndex) {
    return Row(
      children: List.generate(kGrowthStages.length * 2 - 1, (index) {
        if (index.isOdd) {
          final stepIdx = index ~/ 2;
          final isPassed = stepIdx < activeStageIndex;
          return Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 22),
              decoration: BoxDecoration(
                color: isPassed ? const Color(0xFF28653F) : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }

        final stepIdx = index ~/ 2;
        final isCompleted = stepIdx < activeStageIndex;
        final isActive = stepIdx == activeStageIndex;
        final label = kGrowthStages[stepIdx];

        Color circleBg = Colors.white;
        Color circleBorder = const Color(0xFFCBD5E1);
        Color textColor = const Color(0xFF94A3B8);

        if (isCompleted) {
          circleBg = const Color(0xFF28653F);
          circleBorder = const Color(0xFF28653F);
          textColor = Colors.white;
        } else if (isActive) {
          circleBg = const Color(0xFFF59E0B);
          circleBorder = const Color(0xFFF59E0B);
          textColor = Colors.white;
        }

        return GestureDetector(
          onTap: () async {
            // Allow farmer to advance or set stage
            try {
              await _repository.updateCrop(
                cropId: crop['id'],
                updates: {'status': label},
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${crop['crop_name'] ?? 'Crop'} stage set to $label')),
                );
                _loadData();
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to update stage: $e')),
                );
              }
            }
          },
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleBg,
                  border: Border.all(color: circleBorder, width: 2),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withOpacity(0.25),
                            blurRadius: 6,
                            spreadRadius: 2,
                          )
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    isCompleted ? '✓' : '${stepIdx + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                CropTranslationHelper.translateStatus(label, context),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive || isCompleted ? FontWeight.w800 : FontWeight.w600,
                  color: isActive
                      ? const Color(0xFFD97706)
                      : isCompleted
                          ? const Color(0xFF28653F)
                          : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _EditLandSheet extends StatefulWidget {
  const _EditLandSheet({
    required this.baselineLand,
    required this.cultivatedAcres,
    required this.harvestedAcres,
    required this.onSave,
  });

  final double baselineLand;
  final double cultivatedAcres;
  final double harvestedAcres;
  final Future<void> Function(double targetAcres) onSave;

  @override
  State<_EditLandSheet> createState() => _EditLandSheetState();
}

class _EditLandSheetState extends State<_EditLandSheet> {
  late final TextEditingController _landController;
  bool _saving = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _landController = TextEditingController(
      text: widget.baselineLand > 0 ? LandValidation.formatAcres(widget.baselineLand) : '',
    );
  }

  @override
  void dispose() {
    _landController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enteredAcres = double.tryParse(_landController.text.trim());
    final previewTotal = enteredAcres ?? widget.baselineLand;
    final previewAvailable = LandValidation.calculateAvailableAcres(previewTotal, widget.cultivatedAcres);
    final validationError = LandValidation.validateTotalLandUpdate(
      enteredAcres: enteredAcres,
      cultivatedAcres: widget.cultivatedAcres,
      context: context,
    );
    final activeError = validationError ?? _submitError;
    final canSave = !_saving && validationError == null;
    final acUnit = CropTranslationHelper.translateUnit('ac', context);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F4EB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(child: Text('🌾', style: TextStyle(fontSize: 20))),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          context.tr('editLand'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Fraunces',
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF15302A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _CropsScreenState.buildLandSummaryCardWidget(
              context,
              totalLand: previewTotal,
              cultivatedAcres: widget.cultivatedAcres,
              availableAcres: previewAvailable,
            ),

            if (widget.harvestedAcres > 0) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Text(
                  '${LandValidation.formatAcres(widget.harvestedAcres)} $acUnit harvested & free to re-plant or reduce (minimum ${LandValidation.formatAcres(widget.cultivatedAcres)} $acUnit needed for active crops).',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 16),

            Text(
              '${context.tr('landSize')} *',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('edit_land_acres_field'),
              controller: _landController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              maxLength: 7,
              onChanged: (_) => setState(() => _submitError = null),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'e.g. 150',
                errorText: activeError,
                errorMaxLines: 3,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF1F5F9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        context.tr('cancel'),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      key: const Key('save_land_button'),
                      onPressed: canSave
                          ? () async {
                              final targetAcres = enteredAcres!;
                              setState(() {
                                _saving = true;
                                _submitError = null;
                              });
                              try {
                                await widget.onSave(targetAcres);
                                if (context.mounted) {
                                  Navigator.pop(context);
                                }
                              } catch (err) {
                                if (mounted) {
                                  setState(() {
                                    _saving = false;
                                    _submitError = err.toString().replaceAll('Exception: ', '').trim();
                                  });
                                }
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canSave ? const Color(0xFF28653F) : const Color(0xFF94A3B8),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF94A3B8),
                        disabledForegroundColor: Colors.white70,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: canSave ? 2 : 0,
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              context.tr('saveChanges'),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
