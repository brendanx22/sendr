import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'src/core/routing.dart';
import 'src/shared/theme/app_theme.dart';
import 'src/shared/splash/sendr_splash_screen.dart';

void main() {
  runApp(const ProviderScope(child: SendRApp()));
}

class SendRApp extends ConsumerStatefulWidget {
  const SendRApp({super.key});

  @override
  ConsumerState<SendRApp> createState() => _SendRAppState();
}

class _SendRAppState extends ConsumerState<SendRApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'SendR',
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        if (_showSplash) {
          return SendrSplashScreen(
            onComplete: () {
              setState(() {
                _showSplash = false;
              });
            },
          );
        }
        return child!;
      },
    );
  }
}
