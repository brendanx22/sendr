import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'auth_service.dart';

enum KycStep { personalInfo, idCheck, selfie, review }

class KycFlowScreen extends ConsumerStatefulWidget {
  const KycFlowScreen({super.key});

  @override
  ConsumerState<KycFlowScreen> createState() => _KycFlowScreenState();
}

class _KycFlowScreenState extends ConsumerState<KycFlowScreen> {
  final PageController _pageController = PageController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();

  KycStep _currentStep = KycStep.personalInfo;
  String _idType = 'Passport';
  bool _frontUploaded = false;
  bool _backUploaded = false;
  bool _selfieCaptured = false;
  bool _isSubmitting = false;
  bool _frontUploading = false;
  bool _backUploading = false;
  String? _frontFileName;
  String? _backFileName;

  @override
  void initState() {
    super.initState();
    // Prefill name from signup so the user doesn't retype it.
    final fullName = ref.read(authServiceProvider).fullName ?? '';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isNotEmpty) _firstNameController.text = parts.first;
    if (parts.length > 1) {
      _lastNameController.text = parts.sublist(1).join(' ');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    super.dispose();
  }

  Future<void> _submitKyc() async {
    setState(() {
      _isSubmitting = true;
    });
    await ref.read(authServiceProvider.notifier).startKyc();
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
    if (mounted) context.go('/kyc-status');
  }

  bool _personalInfoComplete() {
    final missing = <String>[
      if (_firstNameController.text.trim().isEmpty) 'first name',
      if (_lastNameController.text.trim().isEmpty) 'last name',
      if (_dobController.text.trim().isEmpty) 'date of birth',
      if (_addressController.text.trim().isEmpty) 'address',
      if (_cityController.text.trim().isEmpty) 'city',
      if (_stateController.text.trim().isEmpty) 'state',
      if (_zipController.text.trim().isEmpty) 'ZIP code',
    ];
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please complete: ${missing.join(', ')}'),
        ),
      );
      return false;
    }
    final dob = _dobController.text.trim();
    if (!RegExp(r'^\d{1,2}/\d{1,2}/\d{4}$').hasMatch(dob)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your date of birth as MM/DD/YYYY')),
      );
      return false;
    }
    return true;
  }

  bool _idUploadsComplete() {
    // Passports have no back side.
    final backRequired = _idType != 'Passport';
    if (_frontUploaded && (!backRequired || _backUploaded)) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Upload clear photos of your ID to continue'),
      ),
    );
    return false;
  }

  void _simulateUpload({required bool front}) {
    setState(() {
      if (front) {
        _frontUploading = true;
        _frontUploaded = false;
      } else {
        _backUploading = true;
        _backUploaded = false;
      }
    });
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        if (front) {
          _frontUploading = false;
          _frontUploaded = true;
          _frontFileName = 'id_front.jpg';
        } else {
          _backUploading = false;
          _backUploaded = true;
          _backFileName = 'id_back.jpg';
        }
      });
    });
  }

  void _nextStep() {
    if (_currentStep == KycStep.personalInfo && !_personalInfoComplete()) {
      return;
    }
    if (_currentStep == KycStep.idCheck && !_idUploadsComplete()) {
      return;
    }
    if (_currentStep == KycStep.selfie && !_selfieCaptured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Capture a selfie to continue')),
      );
      return;
    }
    if (_currentStep == KycStep.review) {
      _submitKyc();
      return;
    }

    setState(() {
      _currentStep = KycStep.values[_currentStep.index + 1];
    });
    _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _previousStep() {
    if (_currentStep == KycStep.personalInfo) return;

    setState(() {
      _currentStep = KycStep.values[_currentStep.index - 1];
    });
    _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Identity verification',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f18,
        fontWeight: FontWeight.w800,
      ),
      showBackButton: false,
      padding: EdgeInsets.zero,
      body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.lg),
              child: Row(
                children: List.generate(KycStep.values.length, (index) {
                  final isActive = index <= _currentStep.index;
                  return Expanded(
                    child: Container(
                      height: AppSpace.xs,
                      margin: EdgeInsets.only(
                        right: index == KycStep.values.length - 1 ? 0 : AppSpace.sm,
                      ),
                      decoration: BoxDecoration(
                        gradient: isActive
                            ? const LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryDark,
                                ],
                              )
                            : null,
                        color: isActive ? null : AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildPersonalInfoStep(context),
                  _buildIdCheckStep(context),
                  _buildSelfieStep(context),
                  _buildReviewStep(context),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.lg, AppSpace.xxl, AppSpace.xxxl),
              child: Row(
                children: [
                  if (_currentStep != KycStep.personalInfo) ...[
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                          ),
                          onPressed: _previousStep,
                          child: const Text(
                            'Back',
                            style: TextStyle(
                              fontSize: AppFontSize.f16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                  ],
                  Expanded(
                    child: AppButton(
                      label: _currentStep == KycStep.review
                          ? 'Submit for review'
                          : 'Continue',
                      isLoading: _isSubmitting,
                      height: 56,
                      onPressed: _nextStep,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }

  Widget _buildPersonalInfoStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.sm),
      children: [
        const Text(
          'Tell us about yourself',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'We only ask for what is needed to verify your account and unlock the full platform.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppCard(
          child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _firstNameController,
                        style: const TextStyle(
                          fontSize: AppFontSize.f15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: 'First name',
                          labelStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: TextField(
                        controller: _lastNameController,
                        style: const TextStyle(
                          fontSize: AppFontSize.f15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Last name',
                          labelStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                TextField(
                  controller: _dobController,
                  style: const TextStyle(
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Date of birth',
                    hintText: 'MM/DD/YYYY',
                    labelStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                TextField(
                  controller: _addressController,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Residential address',
                    labelStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.home_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cityController,
                        style: const TextStyle(
                          fontSize: AppFontSize.f15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: 'City',
                          labelStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: TextField(
                        controller: _stateController,
                        style: const TextStyle(
                          fontSize: AppFontSize.f15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: 'State',
                          labelStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                TextField(
                  controller: _zipController,
                  style: const TextStyle(
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'ZIP code',
                    labelStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
        ),
      ],
    );
  }

  Widget _buildIdCheckStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.sm),
      children: [
        const Text(
          'Upload your ID',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'Choose a document type and upload clear images. This demo simulates the upload state.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppCard(
          child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _idType,
                  style: const TextStyle(
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'ID type',
                    labelStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.badge_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: AppColors.primary),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Passport',
                      child: Text('Passport'),
                    ),
                    DropdownMenuItem(
                      value: "Driver's License",
                      child: Text("Driver's License"),
                    ),
                    DropdownMenuItem(
                      value: 'National ID',
                      child: Text('National ID'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _idType = value;
                    });
                  },
                ),
                const SizedBox(height: AppSpace.xl),
                _UploadTile(
                  title: 'Front of ID',
                  subtitle: _frontUploading
                      ? 'Uploading…'
                      : _frontUploaded
                      ? (_frontFileName ?? 'Uploaded')
                      : 'Tap to upload',
                  complete: _frontUploaded,
                  uploading: _frontUploading,
                  onTap: () => _simulateUpload(front: true),
                ),
                const SizedBox(height: AppSpace.md),
                _UploadTile(
                  title: 'Back of ID',
                  subtitle: _backUploading
                      ? 'Uploading…'
                      : _backUploaded
                      ? (_backFileName ?? 'Uploaded')
                      : _idType == 'Passport'
                      ? 'Not required for passports'
                      : 'Tap to upload',
                  complete: _backUploaded,
                  uploading: _backUploading,
                  enabled: _idType != 'Passport' || _backUploaded,
                  onTap: () => _simulateUpload(front: false),
                ),
                if (_idType == 'Passport') ...[
                  const SizedBox(height: AppSpace.md),
                  const Text(
                    'Passports don\'t have a back side — only the photo page is needed.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
        ),
      ],
    );
  }

  Widget _buildSelfieStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.sm),
      children: [
        const Text(
          'Take a quick selfie',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'A selfie helps us match your ID to the person opening the account.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppCard(
          padding: const EdgeInsets.all(AppSpace.xxl),
          child: Column(
              children: [
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _selfieCaptured
                          ? [
                              AppColors.success.withValues(alpha: 0.1),
                              AppColors.success.withValues(alpha: 0.05),
                            ]
                          : [
                              AppColors.primarySoft,
                              AppColors.primary.withValues(alpha: 0.05),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _selfieCaptured
                        ? Icons.check_circle_rounded
                        : Icons.camera_alt_rounded,
                    color: _selfieCaptured
                        ? AppColors.success
                        : AppColors.primary,
                    size: 64,
                  ),
                ),
                const SizedBox(height: AppSpace.xxl),
                Text(
                  _selfieCaptured
                      ? 'Selfie captured'
                      : 'No selfie captured yet',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                const Text(
                  'Center your face, look straight ahead, and remove hats or dark glasses.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.xxl),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                    ),
                    onPressed: () => setState(() => _selfieCaptured = true),
                    icon: Icon(
                      _selfieCaptured
                          ? Icons.refresh_rounded
                          : Icons.camera_alt_rounded,
                      size: 20,
                    ),
                    label: Text(
                      _selfieCaptured ? 'Retake selfie' : 'Capture selfie',
                      style: const TextStyle(
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    final fullName = '${_firstNameController.text} ${_lastNameController.text}'
        .trim();
    final uploads = <String>[
      if (_frontUploaded) 'Front ID',
      if (_backUploaded) 'Back ID',
      if (_selfieCaptured) 'Selfie',
    ].join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.sm),
      children: [
        const Text(
          'Review your details',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          "Everything looks ready. Submit and we'll verify your account in the background.",
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppCard(
          child: Column(
              children: [
                _InfoRow(
                  label: 'Name',
                  value: fullName.isEmpty ? 'Not provided' : fullName,
                ),
                const SizedBox(height: AppSpace.lg),
                _InfoRow(
                  label: 'Date of birth',
                  value: _dobController.text.isEmpty
                      ? 'Not provided'
                      : _dobController.text,
                ),
                const SizedBox(height: AppSpace.lg),
                _InfoRow(
                  label: 'Address',
                  value: _addressController.text.isEmpty
                      ? 'Not provided'
                      : _addressController.text,
                ),
                const SizedBox(height: AppSpace.lg),
                _InfoRow(label: 'ID type', value: _idType),
                const SizedBox(height: AppSpace.lg),
                _InfoRow(
                  label: 'Uploads',
                  value: uploads.isEmpty ? 'Missing files' : uploads,
                ),
              ],
            ),
        ),
        const SizedBox(height: AppSpace.xl),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSpace.thirtysix,
              height: AppSpace.thirtysix,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                "Most checks complete in a few minutes. You'll be taken into the app as soon as review is approved.",
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _UploadTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool complete;
  final bool uploading;
  final bool enabled;
  final VoidCallback onTap;

  const _UploadTile({
    required this.title,
    required this.subtitle,
    required this.complete,
    required this.onTap,
    this.uploading = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: InkWell(
        onTap: enabled && !uploading ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: complete ? AppColors.successSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: complete ? AppColors.successBorder : AppColors.borderStrong,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: complete ? AppColors.card : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: uploading
                    ? const Padding(
                        padding: EdgeInsets.all(AppSpace.sm),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      )
                    : Icon(
                        complete
                            ? Icons.check_circle_rounded
                            : Icons.upload_file_rounded,
                        color: complete ? AppColors.success : AppColors.primary,
                      ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpace.xxs),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(
                complete || uploading
                    ? Icons.check_rounded
                    : Icons.chevron_right_rounded,
                color: complete
                    ? AppColors.success
                    : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
