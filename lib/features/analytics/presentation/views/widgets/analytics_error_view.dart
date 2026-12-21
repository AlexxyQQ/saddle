import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class AnalyticsErrorView extends StatelessWidget {
  const AnalyticsErrorView({
    required this.message,
    required this.retryId,
    required this.onRetry,
    super.key,
  });

  final String? message;
  final String retryId;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SaddleStateView.error(
            title: message ?? LocaleKeys.common_errors_somethingWentWrong.tr(),
          ),
          Semantics(
            identifier: retryId,
            child: SaddleButton(
              key: Key(retryId),
              label: LocaleKeys.common_words_retry.tr(),
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          ),
          const SizedBox(height: SaddleSpacing.xxxl),
        ],
      ),
    ),
  );
}
