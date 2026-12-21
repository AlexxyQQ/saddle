// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';

import '../components/components_feedback.dart';
import '../tokens/tokens.dart';
import 'design_gallery_switcher_demo.dart';

class DesignGalleryFeedback extends StatelessWidget {
  const DesignGalleryFeedback({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(
        top: SaddleSpacing.xxl,
        bottom: SaddleSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: t.overline.copyWith(color: c.inkTertiary),
      ),
    );

    return SaddleLargeTitleScaffold(
      title: 'Feedback',
      onRefresh: () => Future<void>.delayed(const Duration(seconds: 1)),
      children: [
        Padding(
          padding: SaddleSpacing.screenInsets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label('Status badges'),
              const Wrap(
                spacing: SaddleSpacing.sm,
                runSpacing: SaddleSpacing.sm,
                children: [
                  SaddleStatusBadge(label: 'Neutral'),
                  SaddleStatusBadge(label: 'Accent', tone: SaddleTone.accent),
                  SaddleStatusBadge(
                    label: 'Connected',
                    tone: SaddleTone.success,
                    dot: true,
                    pulse: true,
                  ),
                  SaddleStatusBadge(
                    label: 'Service due',
                    tone: SaddleTone.warning,
                    icon: Icons.build_rounded,
                  ),
                  SaddleStatusBadge(
                    label: 'BLE lost',
                    tone: SaddleTone.danger,
                    dot: true,
                  ),
                ],
              ),
              label('Skeletons'),
              const Row(
                children: [
                  SaddleSkeleton.circle(),
                  SizedBox(width: SaddleSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SaddleSkeleton.line(width: 180, height: 14),
                        SizedBox(height: SaddleSpacing.sm),
                        SaddleSkeleton.line(width: 110),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SaddleSpacing.md),
              const SaddleSkeleton.block(),
              const SizedBox(height: SaddleSpacing.md),
              const SaddleSkeletonList(itemCount: 2, padding: EdgeInsets.zero),
              label('Async switcher'),
              const DesignGallerySwitcherDemo(),
              label('State views'),
              SaddleStateView.empty(
                title: 'No rides yet',
                message: 'Start a ride and it will show up here.',
                primaryLabel: 'Start ride',
                onPrimary: () {},
              ),
              SaddleStateView.error(
                title: 'Could not load',
                message: 'Something went wrong. Try again.',
                primaryLabel: 'Retry',
                onPrimary: () {},
                secondaryLabel: 'Details',
                onSecondary: () {},
              ),
              SaddleStateView.offline(
                title: 'You are offline',
                message: 'Reconnect to sync your rides.',
                primaryLabel: 'Retry',
                onPrimary: () {},
              ),
              label('Overlays'),
              Wrap(
                spacing: SaddleSpacing.sm,
                runSpacing: SaddleSpacing.sm,
                children: [
                  FilledButton(
                    onPressed: () => showSaddleSheet<void>(
                      context: context,
                      builder: (_) => const Padding(
                        padding: EdgeInsets.all(SaddleSpacing.xxl),
                        child: Text('Fit-content sheet'),
                      ),
                    ),
                    child: const Text('Sheet'),
                  ),
                  FilledButton(
                    onPressed: () => showSaddleSheet<void>(
                      context: context,
                      expandable: true,
                      builder: (_) => const SizedBox(
                        height: 220,
                        child: Center(child: Text('Drag up to expand')),
                      ),
                    ),
                    child: const Text('Expandable sheet'),
                  ),
                  FilledButton(
                    onPressed: () => showSaddleDialog<void>(
                      context: context,
                      builder: (ctx) => SaddleDialog(
                        title: 'Delete ride?',
                        message: 'This cannot be undone.',
                        actions: [
                          SaddleDialog.button(
                            label: 'Cancel',
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                          SaddleDialog.button(
                            label: 'Delete',
                            destructive: true,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                    ),
                    child: const Text('Dialog'),
                  ),
                  for (final tone in SaddleTone.values)
                    OutlinedButton(
                      onPressed: () => SaddleToast.show(
                        context,
                        message: 'A ${tone.name} toast',
                        tone: tone,
                      ),
                      child: Text('Toast ${tone.name}'),
                    ),
                ],
              ),
              const SizedBox(height: SaddleSpacing.xxxl),
            ],
          ),
        ),
      ],
    );
  }
}
