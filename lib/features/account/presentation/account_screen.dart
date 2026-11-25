import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/repositories/farmer_repository.dart';
import 'widgets/pdf_generator.dart';

class AccountScreen extends StatefulWidget {
  final String? initialSubView;
  const AccountScreen({super.key, this.initialSubView});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _repository = FarmerRepository();
  final _imagePicker = ImagePicker();

  String _subView = 'main'; // 'main' | 'personal' | 'agri' | 'bank' | 'documents' | 'transactions' | 'terms' | 'privacy' | 'help'

  // Profile & Real Data State
  Map<String, dynamic>? _profile;
  String? _avatarUrl;
  File? _localAvatarFile;
  int _fieldsCount = 0;
  double _totalAcres = 0.0;
  String _seasonYield = '0t';
  String? _farmerId;
  bool _isLoading = true;

  // Personal Info Form State
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _locationController = TextEditingController();
  final _addressController = TextEditingController();
  bool _savingPersonal = false;
  bool _isEditingPersonal = false;
  String _origName = '';
  String _origLocation = '';
  String _origAddress = '';

  // Agri Details Form State
  final _landSizeController = TextEditingController();
  String _soilType = 'Black Cotton Soil';
  String _irrigationType = 'Drip Irrigation';
  final _primaryCropController = TextEditingController();
  final _secondaryCropController = TextEditingController();
  bool _savingAgri = false;
  bool _isEditingAgri = false;
  String _origLandSize = '';
  String _origSoilType = 'Black Cotton Soil';
  String _origIrrigationType = 'Drip Irrigation';
  String _origPrimaryCrop = 'Cotton';
  String _origSecondaryCrop = 'Chilli';

  // Dirty check getters (SSS-014: Save Changes enabled only when modified)
  bool get _isPersonalDirty =>
      _nameController.text.trim() != _origName.trim() ||
      _locationController.text.trim() != _origLocation.trim() ||
      _addressController.text.trim() != _origAddress.trim();

  bool get _isAgriDirty =>
      _landSizeController.text.trim() != _origLandSize.trim() ||
      _soilType != _origSoilType ||
      _irrigationType != _origIrrigationType ||
      _primaryCropController.text.trim() != _origPrimaryCrop.trim() ||
      _secondaryCropController.text.trim() != _origSecondaryCrop.trim();

  void _onFormFieldChanged() {
    if (mounted) setState(() {});
  }

  // Bank Form State
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _confirmAccountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _upiIdController = TextEditingController();
  // ignore: unused_field - kept for potential future use
  // bool _savingBank = false; // Replaced by modal-local isSubmitting

  // Documents Upload State
  String? _aadhaarUrl;
  String? _passbookUrl;
  String? _landProofUrl;

  // Transactions State
  List<Map<String, dynamic>> _transactions = [];
  bool _loadingTx = false;
  bool _txHasError = false;
  String? _txErrorMessage;
  final _searchTxController = TextEditingController();
  String _searchTx = '';
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    if (widget.initialSubView != null) {
      _subView = widget.initialSubView!;
    }
    _nameController.addListener(_onFormFieldChanged);
    _locationController.addListener(_onFormFieldChanged);
    _addressController.addListener(_onFormFieldChanged);
    _landSizeController.addListener(_onFormFieldChanged);
    _primaryCropController.addListener(_onFormFieldChanged);
    _secondaryCropController.addListener(_onFormFieldChanged);
    ConnectivityService().addOnRestoredListener(_onConnectivityRestored);
    _loadFarmerAccountData();
  }

  @override
  void didUpdateWidget(covariant AccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubView != null && widget.initialSubView != oldWidget.initialSubView) {
      setState(() {
        _subView = widget.initialSubView!;
      });
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFormFieldChanged);
    _locationController.removeListener(_onFormFieldChanged);
    _addressController.removeListener(_onFormFieldChanged);
    _landSizeController.removeListener(_onFormFieldChanged);
    _primaryCropController.removeListener(_onFormFieldChanged);
    _secondaryCropController.removeListener(_onFormFieldChanged);
    ConnectivityService().removeOnRestoredListener(_onConnectivityRestored);
    _nameController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _addressController.dispose();
    _landSizeController.dispose();
    _primaryCropController.dispose();
    _secondaryCropController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _confirmAccountNumberController.dispose();
    _ifscController.dispose();
    _upiIdController.dispose();
    _searchTxController.dispose();
    super.dispose();
  }

  void _onConnectivityRestored() {
    if (mounted && _txHasError) {
      setState(() {
        _txHasError = false;
        _txErrorMessage = null;
      });
      _loadTransactions();
    }
  }

  Future<void> _loadFarmerAccountData() async {
    if (_profile == null) {
      setState(() => _isLoading = true);
    }
    try {
      final p = await _repository.getFarmerProfile();
      if (p != null) {
        _profile = p;
        if (p['farmer_id'] != null) {
          _farmerId = p['farmer_id']?.toString();
        }

        final pName = p['name'] as String? ?? 'Farmer';
        _nameController.text = pName;
        final phoneNum = p['phone'] as String? ?? (_repository.currentUser?.phone ?? '9502662924');
        _emailController.text = phoneNum.startsWith('+') ? phoneNum : '+91 $phoneNum';
        _locationController.text = p['district'] as String? ?? p['village'] as String? ?? 'Kurnool';
        _addressController.text = p['village'] != null
            ? '${p['village']}, ${p['district'] ?? 'Kurnool'}, Andhra Pradesh 518004'
            : 'Sri Siva Sai Seeds, Kurnool, Andhra Pradesh, 518004';

        final land = (p['acres_of_land'] as num?)?.toDouble() ?? 0.0;
        _landSizeController.text = land > 0 ? land.toString() : '0.0';
        _totalAcres = land;

        if (_primaryCropController.text.isEmpty) {
          _primaryCropController.text = 'Cotton';
        }
        if (_secondaryCropController.text.isEmpty) {
          _secondaryCropController.text = 'Chilli';
        }

        // SSS-014: Capture original baseline values so "Save Changes" is only enabled when modified
        _origName = _nameController.text;
        _origLocation = _locationController.text;
        _origAddress = _addressController.text;
        _origLandSize = _landSizeController.text;
        _origSoilType = _soilType;
        _origIrrigationType = _irrigationType;
        _origPrimaryCrop = _primaryCropController.text;
        _origSecondaryCrop = _secondaryCropController.text;

        final rawAvatar = (p['avatar_url'] ?? p['profile_photo']) as String?;
        if (rawAvatar != null && rawAvatar.isNotEmpty) {
          _avatarUrl = rawAvatar;
        }
        _bankNameController.text = p['bank_name'] as String? ?? 'State Bank of India';
        _accountNumberController.clear();
        _confirmAccountNumberController.clear();
        _ifscController.text = p['bank_ifsc'] as String? ?? 'SBIN0001234';
        _upiIdController.text = p['upi_id'] as String? ?? '';

        final rawAadhaar = (p['aadhaar_url'] ?? p['aadhaar_card_url']) as String?;
        if (rawAadhaar != null && rawAadhaar.isNotEmpty) {
          _aadhaarUrl = rawAadhaar;
        }

        final rawPassbook = (p['passbook_url'] ?? p['bank_passbook_url']) as String?;
        if (rawPassbook != null && rawPassbook.isNotEmpty) {
          _passbookUrl = rawPassbook;
        }

        final rawLand = (p['land_proof_url'] ?? p['land_ownership_url']) as String?;
        if (rawLand != null && rawLand.isNotEmpty) {
          _landProofUrl = rawLand;
        }
      }

      // Parallelize stats and transactions loading
      if (_farmerId != null) {
        await Future.wait([
          _repository.getCrops(_farmerId!).then((cropsData) {
            _fieldsCount = cropsData.length;
            final acresSum = cropsData.fold<double>(0.0, (acc, c) => acc + ((c['acres'] as num?)?.toDouble() ?? 0.0));
            // SSS-012: Registered land from profile (acres_of_land) is the authoritative source of truth.
            // Only fallback to sum of crops if registered land was unrecorded (0.0).
            if (_totalAcres <= 0.0 && acresSum > 0.0) {
              _totalAcres = acresSum;
              _landSizeController.text = acresSum.toString();
              _origLandSize = _landSizeController.text;
            }
          }).catchError((_) {}),
          _repository.getDashboard(_farmerId!).then((dash) {
            final recentEarnings = (dash['recentEarnings'] as num?)?.toDouble() ?? 0.0;
            if (recentEarnings > 0) {
              _seasonYield = '${(recentEarnings / 1000).toStringAsFixed(0)}t';
            }
          }).catchError((_) {}),
          _loadTransactions(),
        ]);
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  String _getMemberSinceYear() {
    if (_profile != null && _profile!['created_at'] != null) {
      final dt = DateTime.tryParse(_profile!['created_at'].toString());
      if (dt != null) return dt.year.toString();
    }
    return '2023';
  }

  Future<void> _loadTransactions() async {
    if (_loadingTx) return;
    setState(() {
      _loadingTx = true;
      _txHasError = false;
      _txErrorMessage = null;
    });
    try {
      final txs = await _repository.getTransactions(
        farmerId: _farmerId,
        fromDate: _startDate,
        toDate: _endDate,
      );
      if (mounted) {
        setState(() {
          _transactions = txs;
          _loadingTx = false;
          _txHasError = false;
          _txErrorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        final cleanMsg = e
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('ApiException: ', '')
            .trim();
        setState(() {
          _loadingTx = false;
          _txHasError = true;
          _txErrorMessage = cleanMsg.isNotEmpty ? cleanMsg : 'Failed to load transaction history.';
        });
      }
    }
  }

  // Avatar Selection, Preview & Real DB Upload Flow
  void _openAvatarEditSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
              const SizedBox(height: 16),
              Text(
                'Profile Photo',
                style: GoogleFonts.fraunces(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose how you want to update your profile photo',
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  color: const Color(0xFF657268),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: AppColors.canopyDeep, size: 22),
                ),
                title: Text(
                  'Choose from Gallery',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Select an existing image from your device',
                  style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF657268)),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndPreviewPhoto(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_outlined, color: Color(0xFF0284C7), size: 22),
                ),
                title: Text(
                  'Take Photo with Camera',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Capture a new photo with your device camera',
                  style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF657268)),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndPreviewPhoto(ImageSource.camera);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: Color(0xFFD97706), size: 22),
                ),
                title: Text(
                  'Edit Profile Information',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Edit your name, village, and location details',
                  style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF657268)),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  setState(() => _subView = 'personal');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndPreviewPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(source: source, imageQuality: 85);
      if (picked == null) return;

      final file = File(picked.path);
      if (!mounted) return;

      // Show selected image preview dialog before confirming
      final bool? confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Confirm Profile Photo',
              style: GoogleFonts.fraunces(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.forest),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.forestSoft, width: 3),
                  ),
                  child: ClipOval(
                    child: Image.file(file, width: 160, height: 160, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Would you like to set this as your new profile photo?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(fontSize: 12.5, color: const Color(0xFF657268)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx, false),
                child: Text('Cancel', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.canopy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(dialogCtx, true),
                child: const Text('Save Photo', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      );

      if (confirmed != true) return;

      // 1. Immediately apply the selected image locally for instantaneous visual feedback
      setState(() {
        _localAvatarFile = file;
      });
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saving profile photo to database...'),
          duration: Duration(seconds: 2),
        ),
      );

      final url = await _repository.uploadDocument(file, 'avatar');

      if (mounted) {
        setState(() {
          _avatarUrl = url;
          _localAvatarFile = null;
        });
        await _loadFarmerAccountData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated successfully!'),
            backgroundColor: AppColors.canopy,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _localAvatarFile = null;
        });
        final cleanMsg = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiException: ', '').trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cleanMsg.isNotEmpty ? cleanMsg : 'Failed to update profile photo.'),
            backgroundColor: AppColors.alert,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _pickAndPreviewPhoto(source),
            ),
          ),
        );
      }
    }
  }

  // Personal Info Form Save
  Future<void> _handleSavePersonal() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name is required.'), backgroundColor: AppColors.alert),
      );
      return;
    }

    setState(() => _savingPersonal = true);
    try {
      await _repository.updateProfile({
        'name': name,
        'district': _locationController.text.trim(),
        'village': _addressController.text.trim().split(',').first.trim(),
      });
      if (mounted) {
        setState(() {
          _origName = _nameController.text;
          _origLocation = _locationController.text;
          _origAddress = _addressController.text;
          _isEditingPersonal = false;
          _subView = 'main'; // Returns back to previous screen
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Personal information updated successfully.'),
            backgroundColor: AppColors.canopy,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _loadFarmerAccountData();
      }
    } catch (e) {
      if (mounted) {
        final cleanMsg = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiException: ', '').trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(cleanMsg.isNotEmpty ? cleanMsg : 'Failed to update personal info.'), backgroundColor: AppColors.alert),
        );
      }
    } finally {
      if (mounted) setState(() => _savingPersonal = false);
    }
  }

  // Agricultural Details Form Save
  Future<void> _handleSaveAgri() async {
    final rawSize = _landSizeController.text.trim();
    if (rawSize.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total land size is required.'), backgroundColor: AppColors.alert),
      );
      return;
    }
    final size = double.tryParse(rawSize);
    if (size == null || size <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid land size in acres.'), backgroundColor: AppColors.alert),
      );
      return;
    }

    setState(() => _savingAgri = true);
    try {
      await _repository.updateProfile({
        'acres_of_land': size,
      });
      if (mounted) {
        setState(() {
          _totalAcres = size;
          _origLandSize = _landSizeController.text;
          _origSoilType = _soilType;
          _origIrrigationType = _irrigationType;
          _origPrimaryCrop = _primaryCropController.text;
          _origSecondaryCrop = _secondaryCropController.text;
          _isEditingAgri = false;
          _subView = 'main'; // Returns back to previous screen
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agricultural details updated successfully.'),
            backgroundColor: AppColors.canopy,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _loadFarmerAccountData();
      }
    } catch (e) {
      if (mounted) {
        final cleanMsg = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiException: ', '').trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(cleanMsg.isNotEmpty ? cleanMsg : 'Failed to update agricultural details.'), backgroundColor: AppColors.alert),
        );
      }
    } finally {
      if (mounted) setState(() => _savingAgri = false);
    }
  }

  // Bank Form Save with Robust Validation
  Future<void> _handleSaveBankRequest({
    required BuildContext sheetContext,
    required StateSetter setSheetState,
    required String bankName,
    required String accountNumber,
    required String confirmAccountNumber,
    required String ifscCode,
    required String upiId,
    bool isInitialSetup = false,
    required void Function(String?) onError,
    required void Function(bool) onSubmitting,
  }) async {
    final acc = accountNumber.trim();
    final confirmAcc = confirmAccountNumber.trim();
    final bank = bankName.trim();
    final ifsc = ifscCode.trim().toUpperCase();
    final upi = upiId.trim();

    // 1. Bank Name validation
    if (bank.isEmpty) {
      setSheetState(() => onError('Bank name is required.'));
      return;
    }
    if (bank.length < 2) {
      setSheetState(() => onError('Please enter a valid bank name.'));
      return;
    }

    // 2. Account Number: Digits only, 9-18 digits, no asterisks
    if (acc.isEmpty) {
      setSheetState(() => onError('Account number is required.'));
      return;
    }
    if (acc.contains('*')) {
      setSheetState(() => onError('Please enter your full unmasked account number.'));
      return;
    }

    final digitsOnlyRegex = RegExp(r'^\d{9,18}$');
    if (!digitsOnlyRegex.hasMatch(acc)) {
      setSheetState(() => onError('Account number must contain 9–18 digits.'));
      return;
    }

    // 3. Confirm Account: Must match exactly
    if (confirmAcc.isEmpty) {
      setSheetState(() => onError('Please re-enter your account number.'));
      return;
    }
    if (acc != confirmAcc) {
      setSheetState(() => onError('Account numbers do not match.'));
      return;
    }

    // 4. IFSC format validation: 4 letters + '0' + 6 alphanumeric
    if (ifsc.isEmpty) {
      setSheetState(() => onError('IFSC code is required.'));
      return;
    }
    final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
    if (!ifscRegex.hasMatch(ifsc)) {
      setSheetState(() => onError('Please enter a valid IFSC code.'));
      return;
    }

    // 5. UPI ID: Optional, format check if provided
    if (upi.isNotEmpty && (!upi.contains('@') || upi.length < 3)) {
      setSheetState(() => onError('Please enter a valid UPI ID (e.g. yourname@upi).'));
      return;
    }

    final fId = _farmerId ?? 1001;
    setSheetState(() {
      onSubmitting(true);
      onError(null);
    });
    try {
      await _repository.requestBankChange(
        farmerId: fId,
        bankName: bank,
        accountNumber: acc,
        ifscCode: ifsc,
        upiId: upi.isNotEmpty ? upi : null,
      );
      if (sheetContext.mounted) {
        Navigator.pop(sheetContext);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isInitialSetup
                  ? 'Bank details submitted successfully. Pending Admin verification.'
                  : 'Bank change request submitted successfully. Pending Admin approval.',
            ),
            backgroundColor: AppColors.canopy,
          ),
        );
        await _loadFarmerAccountData();
      }
    } catch (e) {
      final errorMsg = e.toString()
          .replaceAll('Exception: ', '')
          .replaceAll('ApiException: ', '')
          .trim();
      if (sheetContext.mounted) {
        setSheetState(() {
          onSubmitting(false);
          onError(isInitialSetup
              ? 'Failed to submit bank details. $errorMsg'
              : 'Failed to request bank change. $errorMsg');
        });
      }
    }
  }

  void _showRequestBankChangeSheet({bool isInitialSetup = false}) {
    final existingBank = isInitialSetup ? '' : (_profile?['bank_name'] as String? ?? '');
    final existingIfsc = isInitialSetup ? '' : (_profile?['bank_ifsc'] as String? ?? '');
    final existingUpi = isInitialSetup ? '' : (_profile?['upi_id'] as String? ?? '');

    final reqBankNameController = TextEditingController(text: existingBank);
    final reqAccountNumberController = TextEditingController(); // ALWAYS STARTS EMPTY
    final reqConfirmAccountNumberController = TextEditingController(); // ALWAYS STARTS EMPTY
    final reqIfscController = TextEditingController(text: existingIfsc);
    final reqUpiIdController = TextEditingController(text: existingUpi);
    bool obscureAcc = true;
    bool obscureConfirm = true;
    String? sheetError;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.canopy.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isInitialSetup ? Icons.add_card_rounded : Icons.account_balance_rounded,
                            color: AppColors.canopy,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isInitialSetup ? 'Add Bank Details' : 'Request Bank Change',
                                style: GoogleFonts.fraunces(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.forest,
                                ),
                              ),
                              Text(
                                isInitialSetup
                                    ? 'Enter your bank account details for verification'
                                    : 'Enter your new bank details for Admin verification',
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, color: Color(0xFF2563EB), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isInitialSetup
                                  ? 'Your bank details will be securely verified by Sri Siva Sai Seeds admin before being activated for harvest payouts.'
                                  : 'Active bank details remain active until the new details are reviewed and approved by Sri Siva Sai Seeds admin.',
                              style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF1E40AF)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Bank Name
                    Text('Bank Name *', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reqBankNameController,
                      style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'e.g. State Bank of India, HDFC Bank',
                        prefixIcon: const Icon(Icons.account_balance_outlined, size: 18, color: Color(0xFF94A3B8)),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Account Number (Starts EMPTY)
                    Text(
                      isInitialSetup ? 'Account Number *' : 'New Account Number *',
                      style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reqAccountNumberController,
                      keyboardType: TextInputType.number,
                      obscureText: obscureAcc,
                      style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 1),
                      decoration: InputDecoration(
                        hintText: 'Enter 9–18 digit account number',
                        prefixIcon: const Icon(Icons.pin_outlined, size: 18, color: Color(0xFF94A3B8)),
                        suffixIcon: IconButton(
                          icon: Icon(obscureAcc ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 18, color: const Color(0xFF64748B)),
                          onPressed: () => setSheetState(() => obscureAcc = !obscureAcc),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Confirm Account Number (Starts EMPTY)
                    Text(
                      isInitialSetup ? 'Confirm Account Number *' : 'Confirm New Account Number *',
                      style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reqConfirmAccountNumberController,
                      keyboardType: TextInputType.number,
                      obscureText: obscureConfirm,
                      style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 1),
                      decoration: InputDecoration(
                        hintText: 'Re-enter account number to confirm',
                        prefixIcon: const Icon(Icons.lock_outline, size: 18, color: Color(0xFF94A3B8)),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 18, color: const Color(0xFF64748B)),
                          onPressed: () => setSheetState(() => obscureConfirm = !obscureConfirm),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // IFSC Code
                    Text('IFSC Code *', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reqIfscController,
                      textCapitalization: TextCapitalization.characters,
                      style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                      decoration: InputDecoration(
                        hintText: 'e.g. SBIN0001234',
                        prefixIcon: const Icon(Icons.tag_rounded, size: 18, color: Color(0xFF94A3B8)),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // UPI ID
                    Text('UPI ID (Optional)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reqUpiIdController,
                      style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'e.g. yourname@upi',
                        prefixIcon: const Icon(Icons.alternate_email_rounded, size: 18, color: Color(0xFF94A3B8)),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      ),
                    ),
                    if (sheetError != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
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
                                sheetError!,
                                style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF991B1B)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.canopyDeep,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () => _handleSaveBankRequest(
                                  sheetContext: sheetContext,
                                  setSheetState: setSheetState,
                                  bankName: reqBankNameController.text,
                                  accountNumber: reqAccountNumberController.text,
                                  confirmAccountNumber: reqConfirmAccountNumberController.text,
                                  ifscCode: reqIfscController.text,
                                  upiId: reqUpiIdController.text,
                                  isInitialSetup: isInitialSetup,
                                  onError: (msg) => sheetError = msg,
                                  onSubmitting: (val) => isSubmitting = val,
                                ),
                        child: isSubmitting
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(
                                isInitialSetup ? 'Submit Bank Details' : 'Submit Bank Change Request',
                                style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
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

  // Document Upload with 2MB/5MB Limit, Source Picker, and Confirmation Dialog
  Future<void> _handleDocumentUpload(String docType) async {
    final maxMb = docType == 'avatar' ? 2 : 5;
    File? selectedFile;
    String fileName = '';

    // Show source picker sheet
    final String? source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
              const SizedBox(height: 16),
              Text(
                'Upload ${docType.toUpperCase()} Document',
                style: GoogleFonts.fraunces(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Max size: $maxMb MB · Allowed: JPEG, PNG, WebP${docType != 'avatar' ? ', PDF' : ''}',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: const Color(0xFF657268),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.camera_alt_outlined, color: Color(0xFF0284C7), size: 20),
                ),
                title: Text('Take Photo with Camera', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 13.5)),
                onTap: () => Navigator.pop(sheetCtx, 'camera'),
              ),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.photo_library_outlined, color: AppColors.canopyDeep, size: 20),
                ),
                title: Text('Choose Photo from Gallery', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 13.5)),
                onTap: () => Navigator.pop(sheetCtx, 'gallery'),
              ),
              if (docType != 'avatar')
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFD97706), size: 20),
                  ),
                  title: Text('Select PDF Document', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  onTap: () => Navigator.pop(sheetCtx, 'file'),
                ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    try {
      if (source == 'camera') {
        final picked = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 85);
        if (picked != null) {
          selectedFile = File(picked.path);
          fileName = picked.name;
        }
      } else if (source == 'gallery') {
        final picked = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 85);
        if (picked != null) {
          selectedFile = File(picked.path);
          fileName = picked.name;
        }
      } else if (source == 'file') {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        );
        if (result != null && result.files.single.path != null) {
          selectedFile = File(result.files.single.path!);
          fileName = result.files.single.name;
        }
      }

      if (selectedFile == null) return;

      final bytes = await selectedFile.length();
      final maxBytes = maxMb * 1024 * 1024;
      if (bytes > maxBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File size exceeds the maximum allowed limit of $maxMb MB.'),
              backgroundColor: AppColors.alert,
            ),
          );
        }
        return;
      }

      final ext = selectedFile.path.split('.').last.toLowerCase();
      final allowedExts = docType == 'avatar' ? {'jpg', 'jpeg', 'png', 'webp'} : {'jpg', 'jpeg', 'png', 'webp', 'pdf'};
      if (!allowedExts.contains(ext)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File format .$ext is not supported. Use ${allowedExts.join(', ')}.'),
              backgroundColor: AppColors.alert,
            ),
          );
        }
        return;
      }

      final sizeMb = (bytes / (1024 * 1024)).toStringAsFixed(2);

      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Confirm Document Upload',
            style: GoogleFonts.fraunces(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.forest),
          ),
          content: Text(
            'Are you sure you want to upload $fileName ($sizeMb MB) as your ${docType.toUpperCase()} document?',
            style: GoogleFonts.manrope(fontSize: 13, color: const Color(0xFF64748B)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, false),
              child: Text('Cancel', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(dCtx, true),
              child: Text('Upload Now', style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );

      if (confirm == true) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Uploading document...'), duration: Duration(seconds: 2)),
        );

        final url = await _repository.uploadDocument(selectedFile, docType);
        if (mounted) {
          setState(() {
            if (docType == 'aadhaar') _aadhaarUrl = url;
            if (docType == 'passbook') _passbookUrl = url;
            if (docType == 'land') _landProofUrl = url;
            if (docType == 'avatar') _avatarUrl = url;
          });
          await _loadFarmerAccountData();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${docType.toUpperCase()} document updated and saved successfully!'),
              backgroundColor: AppColors.canopy,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document upload failed: $e'), backgroundColor: AppColors.alert),
        );
      }
    }
  }

  Future<void> _launchDocumentUrl(String rawUrl) async {
    if (rawUrl.isEmpty) return;
    try {
      final cleanUrl = rawUrl.trim();
      final uri = Uri.parse(cleanUrl);
      bool launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}

      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        } catch (_) {}
      }

      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.inAppWebView);
        } catch (_) {}
      }

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open document URL. Please check your browser application.'),
            backgroundColor: AppColors.alert,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error launching document URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open link: $e'),
            backgroundColor: AppColors.alert,
          ),
        );
      }
    }
  }

  // Document View Dialog
  void _showDocumentPreview(String title, String? url, {String? docType}) {
    if (url == null || url.isEmpty) return;

    final cleanUrl = url.split('?').first.toLowerCase();
    final isPdf = cleanUrl.endsWith('.pdf') || cleanUrl.contains('.pdf');
    final isImg = !isPdf;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.fraunces(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.forest),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 360),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                alignment: Alignment.center,
                child: isImg
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 4.0,
                          child: Image.network(
                            url,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              final total = loadingProgress.expectedTotalBytes;
                              final loaded = loadingProgress.cumulativeBytesLoaded;
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const CircularProgressIndicator(color: AppColors.forest),
                                      const SizedBox(height: 12),
                                      Text(
                                        total != null
                                            ? 'Loading preview (${(loaded / 1024).toStringAsFixed(0)} / ${(total / 1024).toStringAsFixed(0)} KB)...'
                                            : 'Loading document preview...',
                                        style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (ctx, err, stack) => Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.broken_image_rounded, size: 40, color: Color(0xFF94A3B8)),
                                    const SizedBox(height: 8),
                                    Text('Unable to display preview directly', style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF475569))),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.surfaceAlt,
                                        foregroundColor: AppColors.forest,
                                        elevation: 0,
                                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                      label: const Text('Open in Browser', style: TextStyle(fontWeight: FontWeight.w700)),
                                      onPressed: () => _launchDocumentUrl(url),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.picture_as_pdf_rounded, size: 36, color: Color(0xFFD97706)),
                          ),
                          const SizedBox(height: 12),
                          Text('PDF Document Uploaded', style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.forest)),
                          const SizedBox(height: 4),
                          Text('Private KYC File · Signed Access', style: GoogleFonts.manrope(fontSize: 11, color: const Color(0xFF657268))),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.canopyDeep,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('Open PDF Document', style: TextStyle(fontWeight: FontWeight.w700)),
                            onPressed: () => _launchDocumentUrl(url),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (docType != null) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.canopyDeep,
                          side: const BorderSide(color: AppColors.canopyDeep),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.upload_file_rounded, size: 16),
                        label: Text(context.tr('update'), style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _handleDocumentUpload(docType);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Export PDF Statement
  Future<void> _handleExportPDF() async {
    try {
      final name = _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'Farmer';
      final address = _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : 'Kurnool, AP';

      final file = await NativePdfGenerator.generateAndSaveTransactionPDF(
        farmerName: name,
        address: address,
        transactions: _transactions,
      );

      // Open PDF report
      await OpenFile.open(file.path);

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('PDF report generated successfully'),
            backgroundColor: AppColors.canopy,
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            messenger.hideCurrentSnackBar();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to export PDF report: $e'),
            backgroundColor: AppColors.alert,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // Export CSV Statement
  Future<void> _handleExportCSV() async {
    try {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Generating CSV export across all pages...'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      final allTxs = await _repository.getAllTransactions(
        fromDate: _startDate,
        toDate: _endDate,
      );

      final csvBuf = StringBuffer();
      csvBuf.writeln('Date,Description,Reference/Invoice,Type,Amount (INR),Status');

      for (final tx in allTxs) {
        final date = (tx['created_at'] ?? tx['date'] ?? '').toString().split('T').first;
        final desc = (tx['description'] ?? 'Transaction').toString().replaceAll(',', ' ');
        final ref = (tx['id'] ?? tx['reference_id'] ?? '').toString().replaceAll(',', ' ');
        final type = (tx['type'] ?? 'credit').toString().toUpperCase();
        final amt = (tx['amount'] ?? 0).toString();
        final status = (tx['status'] ?? 'Completed').toString();
        csvBuf.writeln('$date,$desc,$ref,$type,$amt,$status');
      }

      final outputDir = await getApplicationDocumentsDirectory();
      final file = File('${outputDir.path}/Transactions_${DateTime.now().millisecondsSinceEpoch}.csv');
      await file.writeAsString(csvBuf.toString());

      // Open CSV report
      await OpenFile.open(file.path);

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('CSV report exported successfully'),
            backgroundColor: AppColors.canopy,
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            messenger.hideCurrentSnackBar();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to export CSV: $e'),
            backgroundColor: AppColors.alert,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // SubHeader Component
  Widget _buildSubHeader(
    String title, {
    bool showEdit = false,
    bool isEditing = false,
    VoidCallback? onEditTap,
  }) {
    return Row(
      children: [
        InkWell(
          onTap: () => setState(() {
            _subView = 'main';
            _isEditingPersonal = false;
            _isEditingAgri = false;
          }),
          borderRadius: BorderRadius.circular(20),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF1E293B)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.fraunces(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.forest,
            ),
          ),
        ),
        if (showEdit)
          InkWell(
            onTap: onEditTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isEditing ? const Color(0xFFF1F5F9) : AppColors.forest,
                shape: BoxShape.circle,
                border: isEditing ? Border.all(color: const Color(0xFFCBD5E1)) : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                size: 16,
                color: isEditing ? const Color(0xFF475569) : Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  // 1. Personal Information Sub-view
  Widget _buildPersonalInfoView() {
    final farmerName = _nameController.text.isNotEmpty ? _nameController.text : 'Asha';
    final initials = farmerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join().toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(
          context.tr('personalInfo'),
          showEdit: true,
          isEditing: _isEditingPersonal,
          onEditTap: () => setState(() {
            if (_isEditingPersonal) {
              _nameController.text = _origName;
              _locationController.text = _origLocation;
              _addressController.text = _origAddress;
            }
            _isEditingPersonal = !_isEditingPersonal;
          }),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        if (_localAvatarFile != null)
                          ClipOval(
                            child: Image.file(
                              _localAvatarFile!,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                            ),
                          )
                        else if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                          ClipOval(
                            child: Image.network(
                              _avatarUrl!,
                              key: ValueKey(_avatarUrl),
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => CircleAvatar(
                                radius: 42,
                                backgroundColor: AppColors.forestSoft,
                                child: Text(initials, style: const TextStyle(color: Color(0xFFEFF6E8), fontSize: 26, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          )
                        else
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: AppColors.forestSoft,
                            child: Text(initials, style: const TextStyle(color: Color(0xFFEFF6E8), fontSize: 26, fontWeight: FontWeight.w600)),
                          ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: _openAvatarEditSheet,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.canopyDeep,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _openAvatarEditSheet,
                      icon: const Icon(Icons.photo_camera_outlined, size: 16, color: AppColors.canopyDeep),
                      label: Text(
                        'Change Photo',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.canopyDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFE2E8F0)),
              const SizedBox(height: 14),

              Text('${context.tr('fullName')} *', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                readOnly: !_isEditingPersonal,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingPersonal ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingPersonal ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingPersonal ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              const SizedBox(height: 14),

              Text('Mobile Number (Read-only)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _emailController,
                readOnly: true,
                style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF1E293B)),
                decoration: InputDecoration(
                  fillColor: const Color(0xFFF8FAFC),
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                ),
              ),
              const SizedBox(height: 2),
              Text('Mobile number is tied to login credentials and cannot be changed.', style: GoogleFonts.manrope(fontSize: 10.5, color: const Color(0xFF8B9689))),
              const SizedBox(height: 14),

              Text('${context.tr('location')} (Optional)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _locationController,
                readOnly: !_isEditingPersonal,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingPersonal ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingPersonal ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingPersonal ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              const SizedBox(height: 14),

              Text('${context.tr('fullAddress')} (Optional)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _addressController,
                readOnly: !_isEditingPersonal,
                maxLines: 3,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingPersonal ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingPersonal ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingPersonal ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              if (_isEditingPersonal) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (!_savingPersonal && _isPersonalDirty) ? AppColors.canopyDeep : const Color(0xFFCBD5E1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: (!_savingPersonal && _isPersonalDirty) ? _handleSavePersonal : null,
                    child: _savingPersonal
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(context.tr('saveChanges'), style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // 2. Agricultural Details Sub-view
  Widget _buildAgriDetailsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(
          context.tr('agriDetails'),
          showEdit: true,
          isEditing: _isEditingAgri,
          onEditTap: () => setState(() {
            if (_isEditingAgri) {
              _landSizeController.text = _origLandSize;
              _soilType = _origSoilType;
              _irrigationType = _origIrrigationType;
              _primaryCropController.text = _origPrimaryCrop;
              _secondaryCropController.text = _origSecondaryCrop;
            }
            _isEditingAgri = !_isEditingAgri;
          }),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${context.tr('landSize')} *', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _landSizeController,
                readOnly: !_isEditingAgri,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingAgri ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingAgri ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingAgri ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              const SizedBox(height: 14),

              Text(context.tr('soilType'), style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: !_isEditingAgri ? const Color(0xFFF8FAFC) : Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _soilType,
                    isExpanded: true,
                    disabledHint: Text(_soilType, style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF334155))),
                    style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
                    items: const [
                      DropdownMenuItem(value: 'Black Cotton Soil', child: Text('Black Cotton Soil')),
                      DropdownMenuItem(value: 'Red Soil', child: Text('Red Soil')),
                      DropdownMenuItem(value: 'Alluvial Soil', child: Text('Alluvial Soil')),
                      DropdownMenuItem(value: 'Laterite Soil', child: Text('Laterite Soil')),
                      DropdownMenuItem(value: 'Sandy Loam', child: Text('Sandy Loam')),
                    ],
                    onChanged: _isEditingAgri
                        ? (val) {
                            if (val != null) setState(() => _soilType = val);
                          }
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Text(context.tr('irrigationType'), style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: !_isEditingAgri ? const Color(0xFFF8FAFC) : Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _irrigationType,
                    isExpanded: true,
                    disabledHint: Text(_irrigationType, style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF334155))),
                    style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
                    items: const [
                      DropdownMenuItem(value: 'Drip Irrigation', child: Text('Drip Irrigation')),
                      DropdownMenuItem(value: 'Sprinkler', child: Text('Sprinkler')),
                      DropdownMenuItem(value: 'Rainfed', child: Text('Rainfed')),
                      DropdownMenuItem(value: 'Canal', child: Text('Canal')),
                      DropdownMenuItem(value: 'Borewell', child: Text('Borewell')),
                    ],
                    onChanged: _isEditingAgri
                        ? (val) {
                            if (val != null) setState(() => _irrigationType = val);
                          }
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Text('${context.tr('primaryCrop')} (Optional)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _primaryCropController,
                readOnly: !_isEditingAgri,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingAgri ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingAgri ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingAgri ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              const SizedBox(height: 14),

              Text('${context.tr('secondaryCrop')} (Optional)', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689))),
              const SizedBox(height: 6),
              TextField(
                controller: _secondaryCropController,
                readOnly: !_isEditingAgri,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !_isEditingAgri ? const Color(0xFF334155) : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  fillColor: !_isEditingAgri ? const Color(0xFFF8FAFC) : Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: !_isEditingAgri ? const Color(0xFFE2E8F0) : AppColors.canopy)),
                ),
              ),
              if (_isEditingAgri) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (!_savingAgri && _isAgriDirty) ? AppColors.canopyDeep : const Color(0xFFCBD5E1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: (!_savingAgri && _isAgriDirty) ? _handleSaveAgri : null,
                    child: _savingAgri
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(context.tr('saveChanges'), style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.manrope(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  // 3. Bank Details Sub-view
  Widget _buildBankDetailsView() {
    final pendingReq = _profile?['pending_bank_request'] as Map<String, dynamic>?;
    final pendingStatus = (pendingReq?['status'] as String? ?? '').toLowerCase();
    final isPending = pendingStatus == 'pending';
    final isRejected = pendingStatus == 'rejected';

    final activeBankName = _profile?['bank_name'] as String?;
    final activeAccountRaw = _profile?['bank_account_number'] as String? ?? '';
    final hasActiveBank = activeAccountRaw.trim().isNotEmpty &&
        activeBankName != null &&
        activeBankName.trim().isNotEmpty;

    String formattedActiveAccount = 'Not Linked';
    if (hasActiveBank) {
      final last4 = activeAccountRaw.length >= 4
          ? activeAccountRaw.substring(activeAccountRaw.length - 4)
          : activeAccountRaw;
      formattedActiveAccount = '•••• •••• $last4';
    }
    final activeIfsc = _profile?['bank_ifsc'] as String? ?? '';
    final activeUpi = _profile?['upi_id'] as String? ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(context.tr('bankDetails')),
        const SizedBox(height: 16),

        // 1. Pending Request Banner (Amber)
        if (isPending) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.hourglass_top_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasActiveBank ? 'Bank Change Request Under Review' : 'Bank Details Under Verification',
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFFB45309)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'PENDING',
                        style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hasActiveBank
                      ? 'Your requested change to ${pendingReq?['bank_name'] ?? 'bank'} (${pendingReq?['masked_account_number'] ?? 'account'}) is currently being verified by Sri Siva Sai Seeds administration. Existing details remain active until approved.'
                      : 'Your bank details for ${pendingReq?['bank_name'] ?? 'bank'} (${pendingReq?['masked_account_number'] ?? 'account'}) have been submitted and are being verified by Sri Siva Sai Seeds administration. Payouts will be enabled once approved.',
                  style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w500, color: const Color(0xFF92400E), height: 1.4),
                ),
                if (pendingReq?['requested_at'] != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Submitted: ${pendingReq!['requested_at'].toString().split('T').first}',
                    style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFFB45309)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else if (isRejected) ...[
          // 2. Rejected Request Banner (Red)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.alert, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.alert, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasActiveBank ? 'Previous Request Rejected' : 'Bank Details Verification Rejected',
                        style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF991B1B)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.alert,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'REJECTED',
                        style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  pendingReq?['admin_notes'] != null && pendingReq!['admin_notes'].toString().isNotEmpty
                      ? 'Admin Reason: ${pendingReq['admin_notes']}'
                      : (hasActiveBank
                          ? 'Your previous bank change request was not approved. Active bank details remain unchanged. Please verify your details and submit a new request.'
                          : 'Your bank details submission was not approved. Please verify your account number and IFSC code and re-submit.'),
                  style: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w500, color: const Color(0xFF7F1D1D), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 3. Main Bank Card (Active Approved vs Empty State for New Farmer)
        if (hasActiveBank) ...[
          // Active Approved Bank Details Card (Read-Only)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.canopy.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.verified_user_rounded, color: AppColors.canopy, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Active Bank Account',
                          style: GoogleFonts.fraunces(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.forest,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 14),
                          SizedBox(width: 4),
                          Text(
                            'APPROVED',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF15803D)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                _buildDetailItem(context.tr('bankName'), activeBankName, Icons.account_balance_outlined),
                const SizedBox(height: 12),
                _buildDetailItem(context.tr('accountNumber'), formattedActiveAccount, Icons.credit_card_rounded),
                const SizedBox(height: 12),
                _buildDetailItem(context.tr('ifscCode'), activeIfsc.isNotEmpty ? activeIfsc : '—', Icons.tag_rounded),
                const SizedBox(height: 12),
                _buildDetailItem(context.tr('upiId'), activeUpi.isNotEmpty ? activeUpi : 'None', Icons.alternate_email_rounded),

                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined, size: 16, color: Color(0xFF64748B)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Seed purchases, sales payouts, and credits are securely linked to this account.',
                          style: GoogleFonts.manrope(fontSize: 11, color: const Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Request Bank Change Action Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: Icon(
                isPending ? Icons.lock_clock_rounded : Icons.edit_note_rounded,
                size: 20,
                color: Colors.white,
              ),
              label: Text(
                isPending ? 'Bank Change In Review' : 'Request Bank Change',
                style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPending ? const Color(0xFF94A3B8) : AppColors.canopyDeep,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: isPending ? 0 : 2,
              ),
              onPressed: isPending ? null : () => _showRequestBankChangeSheet(isInitialSetup: false),
            ),
          ),
        ] else ...[
          // Brand New Farmer: No Active Bank Account Linked
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.canopy.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.account_balance_outlined, color: AppColors.canopy, size: 28),
                ),
                const SizedBox(height: 14),
                Text(
                  'No Bank Account Linked',
                  style: GoogleFonts.fraunces(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Link your bank account to receive direct deposits for your seed harvests, crop sales payouts, and company advances.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.verified_outlined, size: 16, color: Color(0xFF16A34A)),
                      const SizedBox(width: 8),
                      Text(
                        'Direct Payouts • 256-bit Secure • Admin Verified',
                        style: GoogleFonts.manrope(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF475569)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Add Bank Details Action Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: Icon(
                isPending ? Icons.lock_clock_rounded : Icons.add_rounded,
                size: 20,
                color: Colors.white,
              ),
              label: Text(
                isPending
                    ? 'Verification In Progress'
                    : (isRejected ? 'Add Bank Details Again' : 'Add Bank Details'),
                style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPending ? const Color(0xFF94A3B8) : AppColors.canopyDeep,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: isPending ? 0 : 2,
              ),
              onPressed: isPending ? null : () => _showRequestBankChangeSheet(isInitialSetup: true),
            ),
          ),
        ],
      ],
    );
  }

  // 4. Required Documents Sub-view
  Widget _buildDocumentsView() {
    Widget buildDocSlot({
      required String title,
      required String subtitle,
      required String? url,
      required String docType,
    }) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B))),
            const SizedBox(height: 4),
            Text(subtitle, style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF657268))),
            const SizedBox(height: 14),
            Row(
              children: [
                if (url != null && url.isNotEmpty) ...[
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surfaceAlt,
                      foregroundColor: AppColors.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFE2E8F0))),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onPressed: () => _showDocumentPreview(title, url, docType: docType),
                    child: Text(context.tr('viewDocument'), style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => _handleDocumentUpload(docType),
                    child: Text(context.tr('update'), style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.canopyDeep)),
                  ),
                ] else ...[
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surfaceAlt,
                      foregroundColor: AppColors.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    ),
                    onPressed: () => _handleDocumentUpload(docType),
                    child: Text(context.tr('uploadFile'), style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(context.tr('requiredDocs')),
        const SizedBox(height: 16),
        buildDocSlot(
          title: context.tr('aadhaarCopy'),
          subtitle: 'For identity verification (Max 5 MB)',
          url: _aadhaarUrl,
          docType: 'aadhaar',
        ),
        const SizedBox(height: 14),
        buildDocSlot(
          title: context.tr('bankPassbookCopy'),
          subtitle: 'For payment processing (Max 5 MB)',
          url: _passbookUrl,
          docType: 'passbook',
        ),
        const SizedBox(height: 14),
        buildDocSlot(
          title: context.tr('landProof'),
          subtitle: '1B or Pattadar Passbook (Max 5 MB)',
          url: _landProofUrl,
          docType: 'land',
        ),
      ],
    );
  }

  Widget _buildTransactionsView() {
    final filtered = _transactions.where((t) {
      if (_searchTx.trim().isEmpty) return true;
      final q = _searchTx.toLowerCase();
      final desc = (t['description'] as String? ?? '').toLowerCase();
      final id = (t['id'] as String? ?? '').toLowerCase();
      final dir = (t['direction'] as String? ?? t['type'] as String? ?? '').toLowerCase();
      final refType = (t['reference_type'] as String? ?? '').toLowerCase();
      final inv = (t['invoice_number'] as String? ?? '').toLowerCase();
      return desc.contains(q) || id.contains(q) || dir.contains(q) || refType.contains(q) || inv.contains(q);
    }).toList();

    bool isCreditTx(Map<String, dynamic> t) {
      final dir = (t['direction'] as String? ?? t['type'] as String? ?? '').toLowerCase();
      return dir == 'credit';
    }

    final totalEarned = _transactions.where((t) => isCreditTx(t)).fold<double>(
      0.0,
      (acc, t) => acc + ((t['amount'] as num?)?.toDouble() ?? 0.0),
    );

    final totalSpent = _transactions.where((t) => !isCreditTx(t)).fold<double>(
      0.0,
      (acc, t) => acc + ((t['amount'] as num?)?.toDouble() ?? 0.0),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InkWell(
              onTap: () => setState(() => _subView = 'main'),
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF1E293B)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'History',
                style: GoogleFonts.fraunces(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Summary Stat Cards
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text(context.tr('totalEarned'), style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${NumberFormat('#,##,###').format(totalEarned.round())}',
                      style: GoogleFonts.fraunces(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.forest),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text(context.tr('totalSpent'), style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${NumberFormat('#,##,###').format(totalSpent.round())}',
                      style: GoogleFonts.fraunces(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.alert),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text('Transactions', style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                    const SizedBox(height: 4),
                    Text(
                      '${_transactions.length}',
                      style: GoogleFonts.fraunces(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Date Range Filter Row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.date_range_rounded, size: 18, color: AppColors.forest),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _startDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _startDate = picked);
                      _loadTransactions();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      _startDate != null ? DateFormat('yyyy-MM-dd').format(_startDate!) : 'From Date',
                      style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF334155)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('to', style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF64748B))),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _endDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _endDate = picked);
                      _loadTransactions();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      _endDate != null ? DateFormat('yyyy-MM-dd').format(_endDate!) : 'To Date',
                      style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF334155)),
                    ),
                  ),
                ),
              ),
              if (_startDate != null || _endDate != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18, color: AppColors.alert),
                  tooltip: 'Clear Date Filter',
                  onPressed: () {
                    setState(() {
                      _startDate = null;
                      _endDate = null;
                    });
                    _loadTransactions();
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Search & Export (PDF + CSV)
        Row(
          children: [
            Expanded(
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: TextField(
                  controller: _searchTxController,
                  onChanged: (val) => setState(() => _searchTx = val),
                  style: GoogleFonts.manrope(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: context.tr('searchTransactions'),
                    hintStyle: GoogleFonts.manrope(color: const Color(0xFF8B9689), fontSize: 13),
                    prefixIcon: const Icon(Icons.search, size: 16, color: Color(0xFF8B9689)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              onPressed: _handleExportPDF,
              child: const Text('PDF', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 6),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.canopyDeep,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              onPressed: _handleExportCSV,
              child: const Text('CSV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_loadingTx)
          const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(color: AppColors.canopy)))
        else if (_txHasError)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.alert.withAlpha(80)),
            ),
            child: Column(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.alert, size: 36),
                const SizedBox(height: 10),
                Text(
                  'Failed to load transaction history',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF1E293B)),
                ),
                const SizedBox(height: 6),
                Text(
                  _txErrorMessage ?? 'Failed to retrieve records. Please try again.',
                  style: GoogleFonts.manrope(color: const Color(0xFF657268), fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _loadTransactions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          )
        else if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Center(
              child: Text(
                context.tr('noTransactionsFound'),
                style: GoogleFonts.manrope(color: const Color(0xFF657268), fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (ctx, idx) {
              final tx = filtered[idx];
              final isCredit = isCreditTx(tx);
              final amt = (tx['amount'] as num?)?.toDouble() ?? 0.0;

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (dCtx) => Dialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Transaction Details', style: GoogleFonts.fraunces(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.forest)),
                                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => Navigator.pop(dCtx)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(tx['description'] as String? ?? 'Transaction', style: GoogleFonts.manrope(fontSize: 13, color: const Color(0xFF657268))),
                            const SizedBox(height: 4),
                            Text(
                              '${isCredit ? '+' : '-'} ₹${NumberFormat('#,##,###').format(amt.round())}',
                              style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w900, color: isCredit ? AppColors.forest : AppColors.alert),
                            ),
                            const SizedBox(height: 4),
                            Text('● ${tx['status'] ?? 'Completed'}', style: GoogleFonts.manrope(fontSize: 11, color: AppColors.forest, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
                              child: Column(
                                children: [
                                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                    Text('Date:', style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF657268))),
                                    Text(tx['created_at'] != null ? tx['created_at'].toString().split('T').first : 'N/A', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700)),
                                  ]),
                                  const SizedBox(height: 6),
                                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                    Text('Txn ID:', style: GoogleFonts.manrope(fontSize: 12, color: const Color(0xFF657268))),
                                    Text(tx['id']?.toString() ?? 'TXN-000', style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700)),
                                  ]),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.canopyDeep, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                onPressed: () => Navigator.pop(dCtx),
                                child: const Text('Close'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              tx['description'] as String? ?? 'Transaction',
                              style: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 14, color: const Color(0xFF1E293B)),
                            ),
                          ),
                          Text(
                            '${isCredit ? '+' : '-'} ₹${NumberFormat('#,##,###').format(amt.round())}',
                            style: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 15, color: isCredit ? AppColors.forest : AppColors.alert),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Date: ${tx['created_at'] != null ? tx['created_at'].toString().split('T').first : 'N/A'}', style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF657268))),
                          Text(tx['status'] as String? ?? 'Success', style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.forest)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  // 6. Terms and Services Sub-view
  Widget _buildTermsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(context.tr('termsServices'), showEdit: false),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Text(
            'By using AgriFlow Farmer App, you agree to the Terms of Service. These terms cover your use of the platform, data sharing for agricultural advisories, seed ordering, warehouse slot bookings, and our liability limitations.',
            style: GoogleFonts.manrope(fontSize: 13.5, height: 1.6, color: const Color(0xFF657268)),
          ),
        ),
      ],
    );
  }

  // 7. Privacy Policy Sub-view
  Widget _buildPrivacyView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(context.tr('privacyPolicy'), showEdit: false),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Text(
            'Your privacy is important to us. We securely store your farm data, order histories, and banking information using encrypted connections. We never sell your personal information to third parties without your explicit consent.',
            style: GoogleFonts.manrope(fontSize: 13.5, height: 1.6, color: const Color(0xFF657268)),
          ),
        ),
      ],
    );
  }

  // 8. Help & Support Sub-view
  Widget _buildHelpView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubHeader(context.tr('helpSupport'), showEdit: false),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Contact Support', style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B))),
              const SizedBox(height: 8),
              Text(
                'Call us at +91 9502662924 for any assistance with your account, seed orders, crop registrations, or warehouse drop-off slots.',
                style: GoogleFonts.manrope(fontSize: 13, color: const Color(0xFF657268), height: 1.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => launchUrl(Uri.parse('tel:+919502662924')),
                  child: Text(context.tr('callUsNow'), style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 0. Main Profile Menu Screen
  Widget _buildMainProfileView() {
    final farmerName = _nameController.text.isNotEmpty ? _nameController.text : 'Asha Rani';
    final location = _locationController.text.isNotEmpty ? _locationController.text : 'Kurnool';
    final initials = farmerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join().toUpperCase();

    Widget buildMenuItem({
      required String emoji,
      required String title,
      required VoidCallback onTap,
      Widget? trailing,
      Color? titleColor,
    }) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: titleColor ?? const Color(0xFF1E293B),
                  ),
                ),
              ),
              trailing ?? const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF8B9689)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('profile'),
          style: GoogleFonts.fraunces(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 16),

        // Header Profile Card with Avatar Click Action
        InkWell(
          onTap: _openAvatarEditSheet,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    if (_localAvatarFile != null)
                      ClipOval(
                        child: Image.file(
                          _localAvatarFile!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      )
                    else if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                      ClipOval(
                        child: Image.network(
                          _avatarUrl!,
                          key: ValueKey(_avatarUrl),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.forestSoft,
                            child: Text(initials, style: const TextStyle(color: Color(0xFFEFF6E8), fontSize: 19, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      )
                    else
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.forestSoft,
                        child: Text(initials, style: const TextStyle(color: Color(0xFFEFF6E8), fontSize: 19, fontWeight: FontWeight.w600)),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.canopyDeep,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        farmerName,
                        style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$location Farm · Member since ${_getMemberSinceYear()}',
                        style: GoogleFonts.manrope(fontSize: 11.5, color: const Color(0xFF657268)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Dynamic Stats Row
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text('$_fieldsCount', style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 2),
                    Text(context.tr('fields'), style: GoogleFonts.manrope(fontSize: 10.5, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text(_totalAcres.toStringAsFixed(1), style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 2),
                    Text(context.tr('totalAcres'), style: GoogleFonts.manrope(fontSize: 10.5, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text(_seasonYield, style: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 2),
                    Text(context.tr('seasonYield'), style: GoogleFonts.manrope(fontSize: 10.5, fontWeight: FontWeight.w700, color: const Color(0xFF657268))),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 10 Navigation Items
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              buildMenuItem(
                emoji: '👤',
                title: context.tr('personalInfo'),
                onTap: () => setState(() {
                  _isEditingPersonal = false;
                  _subView = 'personal';
                }),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '🌾',
                title: context.tr('agriDetails'),
                onTap: () => setState(() {
                  _isEditingAgri = false;
                  _subView = 'agri';
                }),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '🏦',
                title: context.tr('bankDetails'),
                onTap: () => setState(() => _subView = 'bank'),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '📄',
                title: context.tr('requiredDocs'),
                onTap: () => setState(() => _subView = 'documents'),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '💳',
                title: context.tr('transactionHistory'),
                onTap: () {
                  setState(() => _subView = 'transactions');
                  _loadTransactions();
                },
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '📜',
                title: context.tr('termsServices'),
                onTap: () => setState(() => _subView = 'terms'),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '🔒',
                title: context.tr('privacyPolicy'),
                onTap: () => setState(() => _subView = 'privacy'),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '❓',
                title: context.tr('helpSupport'),
                onTap: () => setState(() => _subView = 'help'),
              ),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              buildMenuItem(
                emoji: '🚪',
                title: context.tr('logOut'),
                titleColor: AppColors.alert,
                trailing: const SizedBox.shrink(),
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: const Text('Log out'),
                      content: const Text('Are you sure you want to log out of Sri Siva Sai Seeds?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Cancel')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.alert, foregroundColor: Colors.white),
                          onPressed: () => Navigator.pop(dCtx, true),
                          child: const Text('Log out'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    final currentToken = NotificationService().currentToken;
                    await _repository.signOut(fcmToken: currentToken);
                    if (mounted) context.go('/login');
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            context.tr('poweredByVPD'),
            style: GoogleFonts.manrope(fontSize: 10.5, fontWeight: FontWeight.w700, color: const Color(0xFF8B9689)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _subView == 'main',
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _subView != 'main') {
          setState(() => _subView = 'main');
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAF7),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.canopy))
            : RefreshIndicator(
                color: AppColors.canopy,
                onRefresh: _subView == 'transactions' ? _loadTransactions : _loadFarmerAccountData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  child: _subView == 'personal'
                      ? _buildPersonalInfoView()
                      : _subView == 'agri'
                          ? _buildAgriDetailsView()
                          : _subView == 'bank'
                              ? _buildBankDetailsView()
                              : _subView == 'documents'
                                  ? _buildDocumentsView()
                                  : _subView == 'transactions'
                                      ? _buildTransactionsView()
                                      : _subView == 'terms'
                                          ? _buildTermsView()
                                          : _subView == 'privacy'
                                              ? _buildPrivacyView()
                                              : _subView == 'help'
                                                  ? _buildHelpView()
                                                  : _buildMainProfileView(),
                ),
              ),
      ),
    );
  }
}
