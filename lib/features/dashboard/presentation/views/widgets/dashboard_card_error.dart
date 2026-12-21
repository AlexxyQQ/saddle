import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class DashboardCardError extends StatelessWidget {
  const DashboardCardError({
    required this.label,
    required this.detail,
    required this.retryId,
    required this.onRetry,
    this.icon = Icons.error_outline_rounded,
    super.key,
  });

  final String label;
  final String detail;

  final String retryId;
  final VoidCallback onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return SaddleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: SaddleTone.danger.soft(c),
                  shape: SaddleRadii.shape(SaddleRadii.md),
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    icon,
                    size: 22,
                    color: SaddleTone.danger.foreground(c),
                  ),
                ),
              ),
              const SizedBox(width: SaddleSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.bodyStrong.copyWith(color: c.ink)),
                    const SizedBox(height: SaddleSpacing.xxs),
                    Text(
                      detail,
                      style: t.footnote.copyWith(color: c.inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SaddleSpacing.md),
          Semantics(
            identifier: retryId,
            container: true,
            child: SaddleButton(
              key: Key(retryId),
              label: LocaleKeys.common_words_retry.tr(),
              icon: Icons.refresh_rounded,
              variant: SaddleButtonVariant.tonal,
              size: SaddleButtonSize.compact,
              onPressed: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}
