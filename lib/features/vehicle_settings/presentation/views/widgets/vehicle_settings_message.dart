import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class VehicleSettingsMessage extends StatelessWidget {
  const VehicleSettingsMessage({
    required this.message,
    this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return Semantics(
      liveRegion: true,
      child: SizedBox(
        height: retry == null ? 280 : 420,
        child: KeyedSubtree(
          key: const Key('vehicle_settings_message'),
          child: retry == null
              ? SaddleStateView.empty(
                  title: message,
                  icon: Icons.two_wheeler_rounded,
                )
              : SaddleStateView.error(
                  title: message,
                  primaryLabel: LocaleKeys.common_words_retry.tr(),
                  onPrimary: retry,
                ),
        ),
      ),
    );
  }
}
