import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/core/routing.dart';
import 'src/features/auth/auth_service.dart';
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
  bool _splashComplete = false;
  bool _sessionRestored = false;

  bool get _showSplash => !(_splashComplete && _sessionRestored);

  @override
  void initState() {
    super.initState();
    Future.microtask(_restoreSession);
  }

  Future<void> _restoreSession() async {
    try {
      await ref.read(authServiceProvider.notifier).restoreSession();
    } catch (_) {
      // Never block splash dismissal if session restoration fails unexpectedly.
    } finally {
      if (mounted) {
        setState(() => _sessionRestored = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'SendR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 650),
          switchInCurve: Curves.easeOutQuart,
          switchOutCurve: Curves.easeInQuart,
          transitionBuilder: (currentChild, animation) {
            final isSplash = currentChild.key == const ValueKey('sendr_splash');
            if (isSplash) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 1.04, end: 1.0).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: currentChild,
                ),
              );
            }
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
              ),
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0.0, 0.04),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.98, end: 1.0).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: currentChild,
                ),
              ),
            );
          },
          child: _showSplash
              ? SendrSplashScreen(
                  key: const ValueKey('sendr_splash'),
                  onComplete: () {
                    setState(() {
                      _splashComplete = true;
                    });
                  },
                )
              : KeyedSubtree(
                  key: const ValueKey('sendr_app_content'),
                  child: child!,
                ),
        );
      },
    );
  }
}
