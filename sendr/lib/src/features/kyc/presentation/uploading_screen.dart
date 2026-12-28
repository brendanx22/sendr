import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider, personalDetailsProvider;
import '../data/kyc_service.dart';

/// Uploads every capture, then submits for review. Keeps captures on failure
/// so Retry doesn't force recapture. Warns before leaving mid-upload.
class UploadingScreen extends ConsumerStatefulWidget {
  const UploadingScreen({super.key});

  @override
  ConsumerState<UploadingScreen> createState() => _UploadingScreenState();
}

class _UploadingScreenState extends ConsumerState<UploadingScreen> {
  double _progress = 0;
  bool _failed = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _uploadAll());
  }

  Future<void> _uploadAll() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _failed = false;
      _error = null;
      _progress = 0;
    });

    final kyc = ref.read(kycServiceProvider);
    final captures = List.of(ref.read(kycDraftProvider));
    final total = captures.isEmpty ? 1 : captures.length;

    try {
      for (var i = 0; i < captures.length; i++) {
        final capture = captures[i];
        final file = File(capture.filePath!);
        if (capture.isSelfie) {
          await kyc.uploadSelfie(file);
        } else {
          await kyc.uploadDocument(file, capture.side, capture.idTypeId);
        }
        if (!mounted) return;
        setState(() => _progress = (i + 1) / total);
      }

      final lastName = ref.read(personalDetailsProvider).lastName;
      await kyc.submitForReview(lastName: lastName);
      if (!mounted) return;
      // Hand off to the pending screen; it watches status and routes onward.
      context.go('/kyc/pending');
    } on KycException catch (e) {
      if (mounted) {
        setState(() {
          _failed = true;
          _error = e.message;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool> _confirmLeave() async {
    if (!_submitting) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload in progress'),
        content: const Text(
          'Leaving now may interrupt the upload. Leave anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) {
          context.pop();
        }
      },
      child: AppScaffold(
        showAppBar: false,
        body: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        strokeWidth: 8,
                        backgroundColor: AppColors.surfaceMuted,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${(_progress * 100).round()}%',
                      style: AppText.heading,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxl),
              Text(
                _failed
                    ? AppStrings.kycUploadFailed
                    : AppStrings.kycUploadingTitle,
                style: AppText.heading,
                textAlign: TextAlign.center,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpace.sm),
                Text(_error!, style: AppText.bodySmall),
              ],
              const Spacer(),
              if (_failed)
                AppButton(
                  label: AppStrings.kycUploadRetry,
                  onPressed: _uploadAll,
                )
              else
                Text('Please keep the app open.', style: AppText.bodySmall),
              const SizedBox(height: AppSpace.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
