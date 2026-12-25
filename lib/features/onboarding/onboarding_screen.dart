// onboarding_screen.dart
//
// Single-page welcome. Marks `onboarding_seen` and routes to setup or shell.

import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../data/repositories/settings_repository.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              AspectRatio(
                aspectRatio: 1,
                child: Image.asset(
                  'assets/illustrations/onboarding_1.png',
                  fit: BoxFit.contain,
                  // ignore: unnecessary_underscores
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.water_drop,
                    size: 140,
                    color: theme.colorScheme.primary.withValues(alpha: 0.8),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'Welcome to App',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Run your water delivery business from one simple app.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    await SettingsRepository.instance.markOnboardingSeen();
                    if (!context.mounted) return;
                    if (SettingsRepository.instance.hasCompany()) {
                      Navigator.of(context)
                          .pushReplacementNamed(AppRouter.shell);
                    } else {
                      Navigator.of(context)
                          .pushReplacementNamed(AppRouter.companySetup);
                    }
                  },
                  child: const Text('Get started'),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
