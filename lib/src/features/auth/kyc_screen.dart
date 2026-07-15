import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_service.dart';

class KycScreen extends ConsumerWidget {
  const KycScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Identity Verification')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (authState.kycStatus == KycStatus.none) ...[
              const Text('Verify your identity to start sending money.'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => ref.read(authServiceProvider.notifier).startKyc(),
                child: const Text('Start KYC'),
              ),
            ] else if (authState.kycStatus == KycStatus.pending) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              const Text('Verifying your identity...'),
            ] else if (authState.kycStatus == KycStatus.approved) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 64),
              const SizedBox(height: 20),
              const Text('Identity Verified!'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  // Navigate to home or bank link
                },
                child: const Text('Continue'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
