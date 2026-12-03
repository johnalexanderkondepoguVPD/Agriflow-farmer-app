import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/form_validators.dart';
import '../../../data/repositories/farmer_repository.dart';
import '../../../platform/credentials/credential_manager_service.dart';

class LoginScreen extends StatefulWidget {
  final FarmerRepository? repository;

  const LoginScreen({super.key, this.repository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 'form' | 'new' (Get access view)
  String _currentView = 'form';

  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  late final FarmerRepository _repository = widget.repository ?? FarmerRepository();

  bool _showPassword = false;
  bool _isLoading = false;
  bool _submittedOnce = false;
  bool _phoneTouched = false;
  bool _passwordTouched = false;
  String? _phoneError;
  String? _passwordError;
  String _errorMsg = '';

  @override
  void initState() {
    super.initState();
    _requestNativeCredentials();
  }

  Future<void> _requestNativeCredentials() async {
    final creds = await CredentialManagerService.getSavedCredential();
    if (creds != null && creds['username'] != null && creds['password'] != null) {
      if (mounted) {
        setState(() {
          _phoneController.text = creds['username']!;
          _passwordController.text = creds['password']!;
        });
      }
    }
  }

  Future<void> _handleLogin() async {
    final normalizedPhone = FormValidators.normalizeMobileInput(_phoneController.text);
    final password = _passwordController.text;

    final phoneErr = FormValidators.validateLoginMobile(_phoneController.text);
    final passErr = FormValidators.validateLoginPassword(password);

    if (phoneErr != null || passErr != null) {
      setState(() {
        _submittedOnce = true;
        _phoneError = phoneErr;
        _passwordError = passErr;
        _errorMsg = phoneErr ?? passErr!;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMsg = '';
      _phoneError = null;
      _passwordError = null;
    });

    try {
      final res = await _repository.signInWithMobileOrEmail(normalizedPhone, password);

      if (res.user != null) {
        // Offer to store credentials in Google Password Manager / Android Credential Manager
        await CredentialManagerService.saveCredential(
          username: normalizedPhone,
          password: password,
        );

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(AppConstants.keyOnboardingComplete, true);
        } catch (_) {}

        if (mounted) {
          final targetRoute = NotificationService().consumePendingRoute() ?? '/home';
          context.go(targetRoute);
        }
      } else {
        setState(() {
          _errorMsg = 'Login failed. Please check your credentials.';
        });
      }
    } catch (e) {
      final errStr = e.toString();
      setState(() {
        if (errStr.contains('Invalid login credentials') ||
            errStr.contains('invalid_credentials') ||
            errStr.contains('Invalid phone number or password') ||
            errStr.contains('UNAUTHORIZED') ||
            errStr.contains('401')) {
          _errorMsg = 'Invalid mobile number or password. Please verify your registered credentials.';
        } else {
          _errorMsg = errStr
              .replaceAll('Exception: ', '')
              .replaceAll('AuthApiException(message: ', '')
              .replaceAll(')', '');
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _launchPhone() async {
    final uri = Uri.parse('tel:+919502662924');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchMaps() async {
    final uri = Uri.parse('https://maps.google.com/?q=Sri+Siva+Sai+Seeds,+Kurnool,+Andhra+Pradesh,+518004');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }


  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_currentView == 'new') {
      return _buildNewView();
    }
    return _buildFormView();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // VIEW 1: "New to Sri Siva Sai Seeds?" (Contact Team / Mandi view)
  // Exact match to FarmerLogin.jsx lines 84-304
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildNewView() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _currentView = 'form';
                    });
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.arrow_back, size: 20, color: AppColors.forest),
                  label: Text(
                    'Back',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 120px Circular Logo Container
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/image.png',
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        'assets/images/logo.jpeg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title (Fraunces 26px, 800, forest)
              Text(
                context.tr('cardBTitle'),
                style: GoogleFonts.fraunces(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forest,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Subtitle (Manrope 14px, textMuted)
              Text(
                context.tr('cardBDesc'),
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Contact Info Card (Radius 20, white, border var(--line))
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forest.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Phone Icon in #CFE1F4 container
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCFE1F4),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.phone,
                        size: 22,
                        color: Color(0xFF2F6FB0),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      context.tr('contactTeamTitle'),
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('contactTeamDesc'),
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // Call Us Row (#F0F6FF)
                    InkWell(
                      onTap: _launchPhone,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F6FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD6E4FF)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFCFE1F4),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.phone, size: 18, color: Color(0xFF2F6FB0)),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('callUs'),
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E40AF),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '+91 9502662924',
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMain,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Visit Us Row (#FEF3C7)
                    InkWell(
                      onTap: _launchMaps,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.amberSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.location_on, size: 18, color: Color(0xFF8A5C15)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr('visitUs'),
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF92400E),
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    context.tr('visitAddress'),
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMain,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // VIEW 2: Real Login Form View
  // Exact match to FarmerLogin.jsx lines 308-601
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildFormView() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),

              // 110px Circular Logo + Welcome Header (Exact match: lines 332-362)
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.canopyLight, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.forest.withValues(alpha: 0.25),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/image.png',
                          width: 110,
                          height: 110,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            'assets/images/logo.jpeg',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      context.tr('welcomeBack'),
                      style: GoogleFonts.fraunces(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('loginFormSub'),
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Error Message Banner (Exact match: lines 364-379)
              if (_errorMsg.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _errorMsg,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF991B1B),
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // AutofillGroup for Google Password Manager & Credential Autofill
              AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Field 1: Mobile Number with +91 Prefix (Exact match: lines 389-432)
                    Text(
                      context.tr('mobileLabel'),
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _phoneError != null ? const Color(0xFFDC2626) : AppColors.line,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 14, right: 6),
                            child: Text(
                              '+91',
                              style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              maxLength: 12,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                                AutofillHints.username,
                              ],
                              onChanged: (val) {
                                final err = (_submittedOnce || _phoneTouched)
                                    ? FormValidators.validateLoginMobile(val)
                                    : null;
                                setState(() {
                                  _phoneTouched = true;
                                  _phoneError = err;
                                  if (_errorMsg.isNotEmpty) _errorMsg = '';
                                });
                              },
                              style: GoogleFonts.manrope(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMain,
                              ),
                              decoration: const InputDecoration(
                                counterText: '',
                                hintText: '98765 43210',
                                hintStyle: TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_phoneError != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        _phoneError!,
                        style: GoogleFonts.manrope(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Field 2: Password with Eye Toggle (Exact match: lines 434-493)
                    Text(
                      context.tr('passwordLabel'),
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _passwordError != null ? const Color(0xFFDC2626) : AppColors.line,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _passwordController,
                              obscureText: !_showPassword,
                              autofillHints: const [AutofillHints.password],
                              onChanged: (val) {
                                final err = (_submittedOnce || _passwordTouched)
                                    ? FormValidators.validateLoginPassword(val)
                                    : null;
                                setState(() {
                                  _passwordTouched = true;
                                  _passwordError = err;
                                  if (_errorMsg.isNotEmpty) _errorMsg = '';
                                });
                              },
                              style: GoogleFonts.manrope(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMain,
                              ),
                              decoration: const InputDecoration(
                                hintText: '••••••••',
                                hintStyle: TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _showPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () {
                              setState(() {
                                _showPassword = !_showPassword;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_passwordError != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        _passwordError!,
                        style: GoogleFonts.manrope(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Forgot Password link (Exact match: lines 495-507)
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _openForgotPasswordSheet,
                  child: Text(
                    context.tr('forgotPassword'),
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.canopyDeep,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Primary "Log in" Button (Exact match: lines 509-530)
              SizedBox(
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.canopyDeep.withValues(alpha: 0.30),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.canopyDeep,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                context.tr('loggingIn'),
                                style: GoogleFonts.manrope(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            context.tr('loginBtn'),
                            style: GoogleFonts.manrope(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // "No credentials? Get access" Button — polished, clear, high-contrast onboarding action
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _currentView = 'new';
                    });
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF166534).withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF166534).withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.help_outline_rounded,
                          size: 19,
                          color: Color(0xFF166534),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'No credentials? Get access',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _openRegisterSheet,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18, color: AppColors.canopyDeep),
                label: Text(
                  'New Farmer? Register Farm',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.canopyDeep,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: AppColors.canopyDeep),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openForgotPasswordSheet() async {
    final phoneCtrl = TextEditingController(text: _phoneController.text.trim());
    final otpCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    int step = 1;
    bool busy = false;
    String? err;
    String? info;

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
                  'Reset Password',
                  style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.forest),
                ),
                const SizedBox(height: 6),
                Text(
                  step == 1
                      ? 'Enter your 10-digit registered mobile number to receive an OTP.'
                      : 'Enter the OTP code and choose a new password (min 8 chars, 1 letter & 1 digit).',
                  style: GoogleFonts.manrope(fontSize: 12.5, color: const Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                if (err != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                    child: Text(err!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                if (info != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(10)),
                    child: Text(info!, style: const TextStyle(color: Color(0xFF166534), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                if (step == 1) ...[
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Mobile Number', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final clean = FormValidators.normalizeMobileInput(phoneCtrl.text);
                            if (!RegExp(r'^\d{10}$').hasMatch(clean)) {
                              setSheetState(() => err = 'Please enter a valid 10-digit mobile number.');
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              final res = await _repository.forgotPasswordSendOtp(clean);
                              final code = res['code']?.toString();
                              if (code != null && code.isNotEmpty) otpCtrl.text = code;
                              setSheetState(() {
                                busy = false;
                                step = 2;
                                info = 'OTP sent to +91 $clean';
                              });
                            } catch (e) {
                              setSheetState(() {
                                busy = false;
                                err = e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.canopyDeep, foregroundColor: Colors.white),
                    child: Text(busy ? 'Sending...' : 'Send Reset OTP'),
                  ),
                ] else ...[
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'OTP Code', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'New Password', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm Password', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final clean = FormValidators.normalizeMobileInput(phoneCtrl.text);
                            final pw = passCtrl.text;
                            if (otpCtrl.text.trim().length < 4) {
                              setSheetState(() => err = 'Enter the OTP code.');
                              return;
                            }
                            if (pw.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(pw) || !RegExp(r'\d').hasMatch(pw)) {
                              setSheetState(() => err = 'Password must be 8+ chars with a letter and a number.');
                              return;
                            }
                            if (pw != confirmCtrl.text) {
                              setSheetState(() => err = 'Passwords do not match.');
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              await _repository.forgotPasswordReset(
                                phone: clean,
                                code: otpCtrl.text.trim(),
                                newPassword: pw,
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Password reset successful! You can now log in.'), backgroundColor: AppColors.canopy),
                                );
                              }
                            } catch (e) {
                              setSheetState(() {
                                busy = false;
                                err = e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.canopyDeep, foregroundColor: Colors.white),
                    child: Text(busy ? 'Updating...' : 'Update Password'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    phoneCtrl.dispose();
    otpCtrl.dispose();
    passCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _openRegisterSheet() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    int step = 1;
    bool busy = false;
    String? err;
    String? info;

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
                  'Register New Farmer',
                  style: GoogleFonts.fraunces(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.forest),
                ),
                const SizedBox(height: 6),
                Text(
                  step == 1
                      ? 'Submit your details to verify your mobile number via OTP.'
                      : 'Enter the verification OTP to submit your registration for approval.',
                  style: GoogleFonts.manrope(fontSize: 12.5, color: const Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                if (err != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                    child: Text(err!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                if (info != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(10)),
                    child: Text(info!, style: const TextStyle(color: Color(0xFF166534), fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                if (step == 1) ...[
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: '10-Digit Mobile Number', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (Optional)', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password (min 8 chars)', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: confirmCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm Password', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final clean = FormValidators.normalizeMobileInput(phoneCtrl.text);
                            if (nameCtrl.text.trim().length < 2) {
                              setSheetState(() => err = 'Enter your full name (at least 2 characters).');
                              return;
                            }
                            if (!RegExp(r'^\d{10}$').hasMatch(clean)) {
                              setSheetState(() => err = 'Enter a valid 10-digit mobile number.');
                              return;
                            }
                            if (passCtrl.text.length < 8) {
                              setSheetState(() => err = 'Password must be at least 8 characters.');
                              return;
                            }
                            if (passCtrl.text != confirmCtrl.text) {
                              setSheetState(() => err = 'Passwords do not match.');
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              final res = await _repository.sendOtp(clean, purpose: 'registration');
                              final code = res['code']?.toString();
                              if (code != null && code.isNotEmpty) otpCtrl.text = code;
                              setSheetState(() {
                                busy = false;
                                step = 2;
                                info = 'OTP sent to +91 $clean';
                              });
                            } catch (e) {
                              setSheetState(() {
                                busy = false;
                                err = e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.canopyDeep, foregroundColor: Colors.white),
                    child: Text(busy ? 'Sending OTP...' : 'Send Verification OTP'),
                  ),
                ] else ...[
                  TextField(controller: otpCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Verification OTP', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final clean = FormValidators.normalizeMobileInput(phoneCtrl.text);
                            if (otpCtrl.text.trim().length < 4) {
                              setSheetState(() => err = 'Enter the verification OTP.');
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              err = null;
                            });
                            try {
                              await _repository.verifyOtp(clean, otpCtrl.text.trim(), purpose: 'registration');
                              await _repository.registerFarmer(
                                name: nameCtrl.text.trim(),
                                phone: clean,
                                email: emailCtrl.text.trim(),
                                password: passCtrl.text,
                                otp: otpCtrl.text.trim(),
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Registration submitted! Pending admin approval before first sign in.'),
                                    backgroundColor: AppColors.canopy,
                                  ),
                                );
                              }
                            } catch (e) {
                              setSheetState(() {
                                busy = false;
                                err = e.toString().replaceFirst('Exception: ', '');
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.canopyDeep, foregroundColor: Colors.white),
                    child: Text(busy ? 'Submitting...' : 'Verify & Register'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    confirmCtrl.dispose();
    otpCtrl.dispose();
  }
}
