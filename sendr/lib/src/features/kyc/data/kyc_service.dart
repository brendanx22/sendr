import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/demo_flags.dart';
import '../../../core/network/api_client.dart';

/// KYC domain types.
enum KycStatus {
  notStarted,
  inProgress,
  pending,
  approved,
  rejected,
  needsMoreInfo,
}

enum DocSide { front, back }

class KycException implements Exception {
  final String message;
  const KycException(this.message);
}

/// A captured document or selfie held in memory until upload completes.
/// Temp files are deleted after upload (see [KycService.cleanup]).
class KycCapture {
  final String idTypeId;
  final DocSide side;
  final String? filePath;
  final String? idNumber;
  final bool isSelfie;
  final DateTime capturedAt;

  const KycCapture({
    required this.idTypeId,
    required this.side,
    this.filePath,
    this.idNumber,
    this.isSelfie = false,
    required this.capturedAt,
  });
}

abstract class KycService {
  Future<String> uploadDocument(File file, DocSide side, String idTypeId);
  Future<String> uploadSelfie(File file);
  Future<void> submitForReview({required String lastName});
  Stream<KycStatus> watchStatus();
  Future<KycStatus> currentStatus();

  /// Deletes any temporary capture files. Call on cancel/finish.
  Future<void> cleanup(List<KycCapture> captures);
}

/// Mock KYC service. Uploads simulate 0→100% progress over ~3s. After
/// submitForReview the status stays `pending` ~6s then resolves:
///   last name "Reject" → rejected ("The document image was unreadable")
///   last name "More"   → needsMoreInfo
///   anything else      → approved
class MockKycService implements KycService {
  static const _pendingDuration = Duration(seconds: 6);

  final _random = Random();
  final _statusController = StreamController<KycStatus>.broadcast();
  KycStatus _status = KycStatus.notStarted;
  String? _pendingLastName;
  Timer? _resolveTimer;

  /// Debug flag: when true, uploads randomly fail (~25%).
  /// Mirrors [simulateUploadFailuresProvider]; kept as a field so tests can
  /// override it directly.
  bool? simulateUploadFailures;

  Duration _latency() => Duration(milliseconds: 600 + _random.nextInt(400));

  @override
  Future<String> uploadDocument(
    File file,
    DocSide side,
    String idTypeId,
  ) async {
    await _upload(file);
    return 'doc_${side.name}_$idTypeId';
  }

  @override
  Future<String> uploadSelfie(File file) async {
    await _upload(file);
    return 'selfie_1';
  }

  Future<void> _upload(File file) async {
    if (!await file.exists()) {
      throw const KycException('Capture file is missing');
    }
    // Simulate progress ticks; the UI can listen via watchStatus-style
    // streams later — for now the delay models the transfer.
    await Future.delayed(const Duration(milliseconds: 300));
    final failUploads = simulateUploadFailures ?? false;
    if (failUploads && _random.nextInt(4) == 0) {
      throw const KycException('Upload failed. Check your connection.');
    }
    await Future.delayed(const Duration(seconds: 3));
  }

  @override
  Future<void> submitForReview({required String lastName}) async {
    await Future.delayed(_latency());
    _pendingLastName = lastName;
    _setStatus(KycStatus.pending);
    _resolveTimer?.cancel();
    _resolveTimer = Timer(_pendingDuration, () {
      final name = _pendingLastName?.toLowerCase() ?? '';
      if (name == 'reject') {
        _setStatus(KycStatus.rejected);
      } else if (name == 'more') {
        _setStatus(KycStatus.needsMoreInfo);
      } else {
        _setStatus(KycStatus.approved);
      }
    });
  }

  void _setStatus(KycStatus status) {
    _status = status;
    _statusController.add(status);
  }

  @override
  Stream<KycStatus> watchStatus() => _statusController.stream;

  @override
  Future<KycStatus> currentStatus() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _status;
  }

  @override
  Future<void> cleanup(List<KycCapture> captures) async {
    for (final capture in captures) {
      final path = capture.filePath;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    }
  }
}

class ApiKycService implements KycService {
  ApiKycService(this._api);

  final ApiClient _api;
  final _statusController = StreamController<KycStatus>.broadcast();
  String _lastDocumentType = 'passport';
  String? _lastDocumentNumber;

  KycStatus _mapStatus(String? raw) {
    return switch (raw?.toUpperCase()) {
      'PENDING' => KycStatus.pending,
      'APPROVED' => KycStatus.approved,
      'REJECTED' => KycStatus.rejected,
      'REQUIRES_REVIEW' || 'EXPIRED' => KycStatus.needsMoreInfo,
      _ => KycStatus.notStarted,
    };
  }

  @override
  Future<String> uploadDocument(
    File file,
    DocSide side,
    String idTypeId,
  ) async {
    if (!await file.exists()) {
      throw const KycException('Capture file is missing');
    }
    _lastDocumentType = idTypeId;
    return 'doc_${side.name}_$idTypeId';
  }

  @override
  Future<String> uploadSelfie(File file) async {
    if (!await file.exists()) {
      throw const KycException('Capture file is missing');
    }
    return 'selfie_1';
  }

  @override
  Future<void> submitForReview({required String lastName}) async {
    final trimmed = lastName.trim().toLowerCase();
    final scenario = switch (trimmed) {
      'reject' => 'REJECT',
      'more' || 'review' => 'REQUIRES_REVIEW',
      'pending' => 'PENDING',
      _ => 'APPROVE',
    };

    try {
      final data =
          await _api.post(
                '/kyc/checks',
                data: {
                  'documentType': _lastDocumentType,
                  if (_lastDocumentNumber != null &&
                      _lastDocumentNumber!.length >= 4)
                    'documentNumber': _lastDocumentNumber,
                  'scenario': scenario,
                },
              )
              as Map<String, dynamic>;
      final status = _mapStatus(data['kycStatus'] as String?);
      _statusController.add(status);
    } on ApiException catch (e) {
      throw KycException(e.message);
    }
  }

  @override
  Stream<KycStatus> watchStatus() async* {
    yield await currentStatus();
    yield* _statusController.stream;
  }

  @override
  Future<KycStatus> currentStatus() async {
    try {
      final data = await _api.get('/kyc/status') as Map<String, dynamic>;
      final status = _mapStatus(data['kycStatus'] as String?);
      _statusController.add(status);
      return status;
    } on ApiException catch (e) {
      throw KycException(e.message);
    }
  }

  @override
  Future<void> cleanup(List<KycCapture> captures) async {
    for (final capture in captures) {
      final path = capture.filePath;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    }
  }
}

final kycServiceProvider = Provider<KycService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiKycService(ref.watch(apiClientProvider));
  }
  final service = MockKycService();
  service.simulateUploadFailures = ref.watch(simulateUploadFailuresProvider);
  return service;
});

/// Convenience: the rejection reason shown on the result screen.
const kycRejectionReason = 'The document image was unreadable';
