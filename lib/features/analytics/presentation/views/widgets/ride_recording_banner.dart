import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/ride_actions_bloc.dart';
import '../../enums/ride_location_content.dart';
import '../../formatters/ride_format.dart';

class RideRecordingBanner extends StatelessWidget {
  const RideRecordingBanner({
    required this.state,
    required this.locale,
    super.key,
  });

  final RideActionsState state;
  final String locale;

  @override
  Widget build(BuildContext context) => SaddleAsyncSwitcher(
    stateKey: state.recording,
    child: state.recording
        ? Padding(
            padding: const EdgeInsets.only(bottom: SaddleSpacing.md),
            child: Semantics(
              liveRegion: true,
              child: SaddleCard(
                tone: SaddleTone.danger,
                padding: const EdgeInsets.all(SaddleSpacing.xs),
                child: SaddleListTile(
                  key: const Key('ride_history_recording'),
                  icon: Icons.fiber_manual_record,
                  tone: SaddleTone.danger,
                  title: LocaleKeys.features_analytics_recording.tr(),
                  subtitle: [
                    RideFormat.km(
                      value: state.recordingDistanceKm,
                      locale: locale,
                    ),
                    ?state.location.label,
                  ].join(' · '),
                ),
              ),
            ),
          )
        : const SizedBox(width: double.infinity),
  );
}
