import 'package:flutter/material.dart';

import '../motion/entrance.dart';
import '../tokens/tokens.dart';
import 'saddle_button.dart';

class SaddleStateView extends StatelessWidget {
  const SaddleStateView({
    required this.icon,
    required this.title,
    super.key,
    this.message,
    this.tone = SaddleTone.neutral,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.primaryId = 'saddle_state_primary',
    this.secondaryId = 'saddle_state_secondary',
  });

  const SaddleStateView.empty({
    required String title,
    Key? key,
    String? message,
    IconData icon = Icons.inbox_outlined,
    String? primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
    String primaryId = 'saddle_state_primary',
    String secondaryId = 'saddle_state_secondary',
  }) : this(
         key: key,
         icon: icon,
         title: title,
         message: message,
         tone: SaddleTone.accent,
         primaryLabel: primaryLabel,
         onPrimary: onPrimary,
         secondaryLabel: secondaryLabel,
         onSecondary: onSecondary,
         primaryId: primaryId,
         secondaryId: secondaryId,
       );

  const SaddleStateView.error({
    required String title,
    Key? key,
    String? message,
    IconData icon = Icons.error_outline_rounded,
    String? primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
    String primaryId = 'saddle_state_primary',
    String secondaryId = 'saddle_state_secondary',
  }) : this(
         key: key,
         icon: icon,
         title: title,
         message: message,
         tone: SaddleTone.danger,
         primaryLabel: primaryLabel,
         onPrimary: onPrimary,
         secondaryLabel: secondaryLabel,
         onSecondary: onSecondary,
         primaryId: primaryId,
         secondaryId: secondaryId,
       );

  const SaddleStateView.offline({
    required String title,
    Key? key,
    String? message,
    IconData icon = Icons.wifi_off_rounded,
    String? primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
    String primaryId = 'saddle_state_primary',
    String secondaryId = 'saddle_state_secondary',
  }) : this(
         key: key,
         icon: icon,
         title: title,
         message: message,
         tone: SaddleTone.warning,
         primaryLabel: primaryLabel,
         onPrimary: onPrimary,
         secondaryLabel: secondaryLabel,
         onSecondary: onSecondary,
         primaryId: primaryId,
         secondaryId: secondaryId,
       );

  final IconData icon;
  final String title;
  final String? message;
  final SaddleTone tone;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final String primaryId;

  final String secondaryId;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SaddleSpacing.xxxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Entrance(
            child: Semantics(
              container: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: tone.soft(c),
                      shape: SaddleRadii.shape(SaddleRadii.lg),
                    ),
                    child: SizedBox.square(
                      dimension: 72,
                      child: Icon(icon, size: 32, color: tone.foreground(c)),
                    ),
                  ),
                  const SizedBox(height: SaddleSpacing.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: t.title2.copyWith(color: c.ink),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: SaddleSpacing.sm),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: t.body.copyWith(color: c.inkSecondary),
                    ),
                  ],
                  if (primaryLabel != null || secondaryLabel != null)
                    const SizedBox(height: SaddleSpacing.xxl),
                  if (primaryLabel != null)
                    Semantics(
                      identifier: primaryId,
                      child: SaddleButton(
                        key: Key(primaryId),
                        label: primaryLabel!,
                        onPressed: onPrimary,
                        variant: tone == SaddleTone.danger
                            ? SaddleButtonVariant.secondary
                            : SaddleButtonVariant.primary,
                      ),
                    ),
                  if (primaryLabel != null && secondaryLabel != null)
                    const SizedBox(height: SaddleSpacing.sm),
                  if (secondaryLabel != null)
                    Semantics(
                      identifier: secondaryId,
                      child: SaddleButton(
                        key: Key(secondaryId),
                        label: secondaryLabel!,
                        onPressed: onSecondary,
                        variant: SaddleButtonVariant.ghost,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
