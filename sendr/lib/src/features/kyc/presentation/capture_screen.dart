import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider;
import '../data/kyc_service.dart';

/// Mock camera capture for document sides. Simulates the viewfinder,
/// permission flow and quality checks without the camera plugin — swap the
/// `_capture()` body for a real camera implementation later.
class CaptureScreen extends ConsumerStatefulWidget {
  final DocSide side;

  const CaptureScreen({super.key, required this.side});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  bool _permissionDenied = false;
  bool _checkingQuality = false;
  String? _qualityError;
  bool _torch = false;

  String get _sideName => widget.side == DocSide.front ? 'front' : 'back';

  Future<void> _requestPermission() async {
    // Mock permission prompt.
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _permissionDenied = false);
  }

  Future<void> _capture() async {
    setState(() {
      _checkingQuality = true;
      _qualityError = null;
    });
    // Mock quality check — disabled by default for demos; enable via the
    // debug routes screen when you want to exercise retake flows.
    final simulateFailures = ref.read(simulateCaptureFailuresProvider);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final roll = simulateFailures ? Random().nextInt(5) : 4;
    if (roll == 0) {
      setState(() {
        _checkingQuality = false;
        _qualityError = 'The photo is too dark. Move to better lighting.';
      });
      return;
    }
    if (roll == 1) {
      setState(() {
        _checkingQuality = false;
        _qualityError = 'The image is blurry. Hold the camera steady.';
      });
      return;
    }
    if (roll == 2) {
      setState(() {
        _checkingQuality = false;
        _qualityError = 'Glare detected. Tilt the camera slightly.';
      });
      return;
    }
    if (roll == 3) {
      setState(() {
        _checkingQuality = false;
        _qualityError = 'Document not fully in frame. Align all four corners.';
      });
      return;
    }

    final file = await _writeMockCapture();
    if (!mounted) return;
    setState(() => _checkingQuality = false);

    final draft = ref.read(kycDraftProvider.notifier);
    final docType = draft.selectedDoc;
    final capture = KycCapture(
      idTypeId: docType?.id ?? 'passport',
      side: widget.side,
      filePath: file.path,
      idNumber: draft.idNumber,
      capturedAt: DateTime.now(),
    );
    // Replace an existing capture for this side (retake flow).
    final existing = ref
        .read(kycDraftProvider)
        .where((c) => c.side == widget.side && !c.isSelfie)
        .toList();
    for (final old in existing) {
      draft.replaceCapture(old, capture);
    }
    if (existing.isEmpty) draft.addCapture(capture);

    _advance();
  }

  Future<File> _writeMockCapture() async {
    final dir = await Directory.systemTemp.createTemp('sendr_kyc');
    final file = File(
      '${dir.path}/capture_${_sideName}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    // Mock JPEG bytes — real impl writes camera output here.
    await file.writeAsBytes(List<int>.generate(2048, (i) => i % 256));
    return file;
  }

  void _advance() {
    final docType = ref.read(kycDraftProvider.notifier).selectedDoc;
    final needsBack = docType?.requiresBack ?? false;
    if (widget.side == DocSide.front && needsBack) {
      context.go('/kyc/capture/back');
    } else {
      context.go('/kyc/selfie');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionDenied) {
      return AppScaffold(
        title: 'Camera access needed',
        body: Column(
          children: [
            const Spacer(),
            const Icon(Icons.no_photography_outlined, size: 64),
            const SizedBox(height: AppSpace.xl),
            Text(
              'SendR needs camera access to photograph your document. '
              'Photos are encrypted and only used for verification.',
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            AppButton(
              label: 'Open settings',
              onPressed: () async {
                // Mock: user grants in settings → retry permission.
                await _requestPermission();
              },
            ),
            const SizedBox(height: AppSpace.md),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Not now'),
            ),
            const SizedBox(height: AppSpace.xl),
          ],
        ),
      );
    }

    final docType = ref.watch(kycDraftProvider.notifier).selectedDoc;
    final instruction = AppStrings.kycCaptureInstruction.replaceAll(
      '{document}',
      docType?.label.toLowerCase() ?? 'document',
    );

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
                  Expanded(
                    child: Text(
                      widget.side == DocSide.front
                          ? 'Front of ${docType?.label ?? 'document'}'
                          : 'Back of ${docType?.label ?? 'document'}',
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () => setState(() => _torch = !_torch),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1.586, // ID-1 card ratio
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpace.huge,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white70, width: 2),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: _checkingQuality
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.document_scanner_outlined,
                                color: Colors.white38,
                                size: 48,
                              ),
                              const SizedBox(height: AppSpace.lg),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.xl,
                                ),
                                child: Text(
                                  _qualityError ?? instruction,
                                  style: TextStyle(
                                    color: _qualityError != null
                                        ? AppColors.danger
                                        : Colors.white70,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xxl),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _capture,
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
                  const SizedBox(height: AppSpace.lg),
                  TextButton(
                    onPressed: () {
                      // Mock gallery pick → same capture path.
                      _capture();
                    },
                    child: const Text(
                      'Upload from gallery',
                      style: TextStyle(color: Colors.white70),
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
}
