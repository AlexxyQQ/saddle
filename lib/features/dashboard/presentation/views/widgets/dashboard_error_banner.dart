import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_bloc.dart';

class DashboardErrorBanner extends StatelessWidget {
  const DashboardErrorBanner({required this.message, super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Semantics(
      liveRegion: true,
      child: SaddleCard(
        tone: SaddleTone.danger,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 22,
                  color: SaddleTone.danger.foreground(c),
                ),
                const SizedBox(width: SaddleSpacing.md),
                Expanded(
                  child: Text(message, style: t.body.copyWith(color: c.ink)),
                ),
              ],
            ),
            const SizedBox(height: SaddleSpacing.md),
            Semantics(
              identifier: 'dashboard_retry',
              container: true,
              child: SaddleButton(
                key: const Key('dashboard_retry'),
                label: LocaleKeys.common_words_retry.tr(),
                icon: Icons.refresh_rounded,
                variant: SaddleButtonVariant.tonal,
                size: SaddleButtonSize.compact,
                onPressed: () =>
                    context.read<DashboardBloc>().add(const DashboardStarted()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
