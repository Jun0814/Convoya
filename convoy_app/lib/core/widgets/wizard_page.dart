import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';

// Full-screen step used by club and event creation.
// [step] is 1-based. The bars fill up to the current step.
class WizardPage extends StatelessWidget {
  const WizardPage({
    super.key,
    required this.title,
    required this.step,
    required this.stepCount,
    required this.child,
    this.subtitle,
    this.onBack,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.isLoading = false,
  });

  final String title;
  final String? subtitle;
  final int step;
  final int stepCount;
  final Widget child;
  final VoidCallback? onBack;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: onBack == null
                        ? null
                        : IconButton(
                            onPressed: onBack,
                            icon: const Icon(CupertinoIcons.back),
                          ),
                  ),
                  Expanded(
                    child: _StepBars(step: step, count: stepCount),
                  ),
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.headlineMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(subtitle!, style: textTheme.bodyMedium),
                    ],
                    const SizedBox(height: 20),
                    child,
                  ],
                ),
              ),
            ),
            if (primaryLabel != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: secondaryLabel == null
                    ? PrimaryButton(
                        label: primaryLabel!,
                        isLoading: isLoading,
                        onPressed: onPrimary,
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: SecondaryButton(
                              label: secondaryLabel!,
                              onPressed: onSecondary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryButton(
                              label: primaryLabel!,
                              isLoading: isLoading,
                              onPressed: onPrimary,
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

class _StepBars extends StatelessWidget {
  const _StepBars({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _StepBar(filled: i < step)),
        ],
      ],
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF3A3A3C)),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: filled ? 1 : 0),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value,
                    heightFactor: 1,
                    child: child,
                  ),
                );
              },
              child: const ColoredBox(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
