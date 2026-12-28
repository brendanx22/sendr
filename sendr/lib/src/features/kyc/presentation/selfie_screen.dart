import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider;
import '../data/kyc_service.dart';

/// Mock selfie capture with a liveness prompt placeholder. Swap the capture
/// body for the front camera + liveness SDK in production.
class SelfieScreen extends ConsumerStatefulWidget {
  const SelfieScreen({super.key});

  @override
  ConsumerState<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends ConsumerState<SelfieScreen> {
  bool _countingDown = false;
  int _count = 3;
  bool _capturing = false;

  Future<void> _startCapture() async {
    setState(() {
      _countingDown = true;
      _count = 3;
    });
    // Liveness placeholder: prompt, then countdown, then capture.
    for (var i = 3; i > 0; i--) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() => _count = i - 1);
    }
    if (!mounted) return;
    setState(() {
      _countingDown = false;
      _capturing = true;
    });
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final dir = await Directory.systemTemp.createTemp('sendr_selfie');
    final file = File(
      '${dir.path}/selfie_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(List<int>.generate(2048, (i) => i % 256));

    final docType = ref.read(kycDraftProvider.notifier).selectedDoc;
    ref
        .read(kycDraftProvider.notifier)
        .addCapture(
          KycCapture(
            idTypeId: docType?.id ?? 'passport',
            side: DocSide.front,
            filePath: file.path,
            isSelfie: true,
            capturedAt: DateTime.now(),
          ),
        );
    if (mounted) context.go('/kyc/review');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.md,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Selfie verification',
                      style: TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 220,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(110),
                        border: Border.all(color: Colors.white70, width: 2),
                      ),
                      child: _capturing
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.face_retouching_natural,
                              color: Colors.white38,
                              size: 72,
                            ),
                    ),
                    const SizedBox(height: AppSpace.xxl),
                    Text(
                      _countingDown ? '$_count' : AppStrings.kycSelfieLiveness,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: _countingDown
                            ? AppFontSize.f48
                            : AppFontSize.f18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      AppStrings.kycSelfieInstruction,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xxl),
              child: GestureDetector(
                onTap: (_countingDown || _capturing) ? null : _startCapture,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
