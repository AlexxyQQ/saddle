import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import 'care_alerts_card.dart';
import 'care_fuel_card.dart';
import 'care_guide_section.dart';
import 'care_hero.dart';
import 'care_mileage_card.dart';
import 'care_pending_refuel_card.dart';
import 'care_services_card.dart';

class CareContent extends StatelessWidget {
  const CareContent({required this.state, super.key});

  static const double wideWidth = 760;

  final CareState state;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final guide = CareGuideSection(state: state);
      final services = CareServicesCard(state: state);
      final fuel = CareFuelCard(state: state);
      final alerts = CareAlertsCard(state: state);
      final wide = box.maxWidth >= wideWidth;
      final pending = state.pendingRefuel;
      final pendingText = state.pendingRefuelText;
      final hero = <Widget>[
        if (!state.ev) CareMileageCard(state: state),
        if (!state.ev && pending != null && pendingText != null)
          CarePendingRefuelCard(fill: pending, text: pendingText),
      ];
      final sections = wide
          ? <Widget>[
              guide,
              if (hero.isNotEmpty) CareHero(children: hero),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: SaddleSpacing.lg,
                children: [
                  Expanded(child: Column(children: [services, alerts])),
                  Expanded(child: fuel),
                ],
              ),
            ]
          : <Widget>[
              guide,
              if (hero.isNotEmpty) CareHero(children: hero),
              services,
              fuel,
              alerts,
            ];
      return Padding(
        key: const Key('care_content'),
        padding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.screenGutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: EntranceStagger.wrap(children: sections),
        ),
      );
    },
  );
}
