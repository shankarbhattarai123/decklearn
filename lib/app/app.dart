import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../features/onboarding/onboarding_screen.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class DeckLearnApp extends ConsumerWidget {
  const DeckLearnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settingsAsync = ref.watch(appSettingsProvider);
    final persistedSettings = settingsAsync.value;

    // Wait until the lightweight settings read completes before starting the
    // heavy first-launch A1/A2 seed transaction, so SQLite doesn't queue
    // settings behind thousands of inserts.
    if (!settingsAsync.isLoading) {
      ref.watch(seedInitProvider);
    }

    final overrideThemeMode = ref.watch(themeModeProvider);
    final themeMode = persistedSettings == null
        ? overrideThemeMode
        : switch (persistedSettings.darkMode) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          };

    final onboardingOverride = ref.watch(onboardingOverrideProvider);
    final sessionOnboarding = ref.watch(onboardingSessionProvider);
    final bool? onboardingCompleted = onboardingOverride ??
        sessionOnboarding ??
        (settingsAsync.hasError
            ? true
            : persistedSettings?.hasCompletedOnboarding);

    return MaterialApp.router(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final mq = MediaQuery.of(context);
        final clampedScaler = mq.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.55,
        );

        final isWide = mq.size.width > 760;
        Widget wrapResponsive(Widget inner) {
          if (!isWide) return inner;
          return ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: inner,
              ),
            ),
          );
        }

        // Always keep GoRouter's `child` mounted so its Navigator/Overlay stay
        // intact, and layer the onboarding or brief loading cover cleanly above.
        final Widget body = Stack(
          fit: StackFit.expand,
          children: [
            wrapResponsive(child),
            if (onboardingCompleted == null)
              Positioned.fill(
                child: _StartupCover(
                  brand: Theme.of(context).extension<DeckBrandColors>() ??
                      DeckBrandColors.light,
                ),
              )
            else if (!onboardingCompleted)
              Positioned.fill(
                child: wrapResponsive(
                  OnboardingScreen(
                    onFinished: () {
                      ref.read(onboardingSessionProvider.notifier).complete();
                    },
                  ),
                ),
              ),
          ],
        );

        return MediaQuery(
          data: mq.copyWith(textScaler: clampedScaler),
          child: body,
        );
      },
    );
  }
}

class _StartupCover extends StatelessWidget {
  const _StartupCover({required this.brand});

  final DeckBrandColors brand;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: brand.canvas,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: brand.heroPurple,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.style_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              kAppName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brand.ink,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
