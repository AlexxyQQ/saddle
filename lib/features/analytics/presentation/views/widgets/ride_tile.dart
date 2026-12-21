import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/ride_record.dart';
import '../../formatters/ride_format.dart';

class RideTile extends StatelessWidget {
  const RideTile({
    required this.ride,
    required this.locale,
    this.trailing,
    this.detail,
    this.showDate = true,
    super.key,
  });

  final RideRecord ride;
  final String locale;
  final Widget? trailing;
  final String? detail;
  final bool showDate;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'ride_tile_${ride.id}',
    child: SaddleListTile(
      key: Key('ride_tile_${ride.id}'),
      icon: ride.starred
          ? Icons.star_rounded
          : ride.unconnected
          ? Icons.link_off_rounded
          : Icons.two_wheeler_rounded,
      tone: ride.starred ? SaddleTone.warning : SaddleTone.accent,
      title: RideFormat.title(ride: ride, locale: locale),
      subtitle: [
        RideFormat.listMeta(ride: ride, locale: locale, withDate: showDate),
        ?detail,
        if (ride.unconnected && (ride.name?.isNotEmpty ?? false))
          LocaleKeys.features_analytics_unconnectedRide.tr(),
        if (ride.demo) LocaleKeys.features_analytics_sample.tr(),
      ].join(' · '),
      trailing: trailing,
      showChevron: trailing == null,
      onTap: () =>
          unawaited(context.router.root.push(RideDetailRoute(id: ride.id))),
    ),
  );
}
