import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/ui/sendr_ui.dart';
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
  }

  void _nextStep() {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identity verification'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: List.generate(KycStep.values.length, (index) {
                  final isActive = index <= _currentStep.index;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(
                        right: index == KycStep.values.length - 1 ? 0 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.primaryColor
                            : AppTheme.borderColor,
                        borderRadius: BorderRadius.circular(999),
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Row(
                children: [
                  if (_currentStep != KycStep.personalInfo) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _previousStep,
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _nextStep,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              _currentStep == KycStep.review
                                  ? 'Submit for review'
                                  : 'Continue',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInfoStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        Text(
          'Tell us about yourself',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'We only ask for what is needed to verify your account and unlock the full platform.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        SendrSurfaceCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(labelText: 'First name'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(labelText: 'Last name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _dobController,
                decoration: const InputDecoration(
                  labelText: 'Date of birth',
                  hintText: 'MM/DD/YYYY',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Residential address',
                  prefixIcon: Icon(Icons.home_work_outlined),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cityController,
                      decoration: const InputDecoration(labelText: 'City'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _stateController,
                      decoration: const InputDecoration(labelText: 'State'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _zipController,
                decoration: const InputDecoration(labelText: 'ZIP code'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIdCheckStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        Text(
          'Upload your ID',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Choose a document type and upload clear images. This demo simulates the upload state.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        SendrSurfaceCard(
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _idType,
                decoration: const InputDecoration(
                  labelText: 'ID type',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'Passport', child: Text('Passport')),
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
              const SizedBox(height: 20),
              _UploadTile(
                title: 'Front of ID',
                subtitle: _frontUploaded ? 'Uploaded successfully' : 'Tap to upload',
                complete: _frontUploaded,
                onTap: () => setState(() => _frontUploaded = true),
              ),
              const SizedBox(height: 12),
              _UploadTile(
                title: 'Back of ID',
                subtitle: _backUploaded ? 'Uploaded successfully' : 'Tap to upload',
                complete: _backUploaded,
                onTap: () => setState(() => _backUploaded = true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelfieStep(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        Text(
          'Take a quick selfie',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'A selfie helps us match your ID to the person opening the account.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        SendrSurfaceCard(
          child: Column(
            children: [
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _selfieCaptured
                      ? Icons.check_circle_rounded
                      : Icons.camera_alt_outlined,
                  color: _selfieCaptured
                      ? AppTheme.successColor
                      : AppTheme.primaryColor,
                  size: 72,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _selfieCaptured
                    ? 'Selfie captured'
                    : 'No selfie captured yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Center your face, look straight ahead, and remove hats or dark glasses.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => setState(() => _selfieCaptured = true),
                icon: Icon(
                  _selfieCaptured
                      ? Icons.refresh_rounded
                      : Icons.camera_alt_outlined,
                ),
                label: Text(
                  _selfieCaptured ? 'Retake selfie' : 'Capture selfie',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    final fullName =
        '${_firstNameController.text} ${_lastNameController.text}'.trim();
    final uploads = <String>[
      if (_frontUploaded) 'Front ID',
      if (_backUploaded) 'Back ID',
      if (_selfieCaptured) 'Selfie',
    ].join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        Text(
          'Review your details',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Everything looks ready. Submit and we’ll verify your account in the background.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        SendrSurfaceCard(
          child: Column(
            children: [
              SendrInfoRow(
                label: 'Name',
                value: fullName.isEmpty ? 'Not provided' : fullName,
              ),
              const SizedBox(height: 14),
              SendrInfoRow(
                label: 'Date of birth',
                value: _dobController.text.isEmpty
                    ? 'Not provided'
                    : _dobController.text,
              ),
              const SizedBox(height: 14),
              SendrInfoRow(
                label: 'Address',
                value: _addressController.text.isEmpty
                    ? 'Not provided'
                    : _addressController.text,
              ),
              const SizedBox(height: 14),
              SendrInfoRow(label: 'ID type', value: _idType),
              const SizedBox(height: 14),
              SendrInfoRow(
                label: 'Uploads',
                value: uploads.isEmpty ? 'Missing files' : uploads,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SendrSurfaceCard(
          color: AppTheme.primarySoft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Most checks complete in a few minutes. While we review, your app stays ready and the home screen will unlock automatically.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UploadTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool complete;
  final VoidCallback onTap;

  const _UploadTile({
    required this.title,
    required this.subtitle,
    required this.complete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: complete ? const Color(0xFFEFFAF5) : AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: complete ? const Color(0xFFBCE9D5) : AppTheme.borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: complete ? Colors.white : AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                complete
                    ? Icons.check_circle_rounded
                    : Icons.upload_file_rounded,
                color:
                    complete ? AppTheme.successColor : AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
