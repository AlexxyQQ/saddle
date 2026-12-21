import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/entities/missed_ride.dart';
import '../../enums/missed_ride_choice.dart';
import '../../formatters/ride_format.dart';

class MissedRideDialog extends StatelessWidget {
  const MissedRideDialog({required this.ride, required this.locale, super.key});

  final MissedRide ride;
  final String locale;

  @override
  Widget build(BuildContext context) => AppPopupDialog(
    key: const Key('missed_ride_dialog'),
    title: LocaleKeys.features_analytics_missed_title.tr(),
    content: Text(
      LocaleKeys.features_analytics_missed_message.tr(
        args: [
          RideFormat.km(value: ride.distanceKm, locale: locale),
          RideFormat.since(ms: ride.fromT, locale: locale),
        ],
      ),
      style: SaddleType.of(
        context,
      ).body.copyWith(color: SaddleColors.of(context).inkSecondary),
    ),
    actions: [
      Semantics(
        identifier: 'missed_ride_dialog_discard',
        child: SaddleDialog.button(
          key: const Key('missed_ride_dialog_discard'),
          label: LocaleKeys.features_analytics_missed_discard.tr(),
          onPressed: () => Navigator.of(context).pop(MissedRideChoice.discard),
        ),
      ),
      Semantics(
        identifier: 'missed_ride_dialog_later',
        child: SaddleDialog.button(
          key: const Key('missed_ride_dialog_later'),
          label: LocaleKeys.features_analytics_missed_later.tr(),
          onPressed: () => Navigator.of(context).pop(MissedRideChoice.later),
        ),
      ),
      Semantics(
        identifier: 'missed_ride_dialog_save',
        child: SaddleDialog.button(
          key: const Key('missed_ride_dialog_save'),
          label: LocaleKeys.features_analytics_missed_save.tr(),
          primary: true,
          onPressed: () => Navigator.of(context).pop(MissedRideChoice.save),
        ),
      ),
    ],
  );
}
