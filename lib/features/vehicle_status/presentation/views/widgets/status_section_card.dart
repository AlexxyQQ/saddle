import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class StatusSectionCard extends StatelessWidget {
  const StatusSectionCard({
    required this.identifier,
    required this.title,
    required this.child,
    super.key,
  });

  final String identifier;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'vehicle_status_$identifier',
    container: true,
    child: KeyedSubtree(
      key: Key('vehicle_status_$identifier'),
      child: SaddleSection(
        title: title,
        child: SaddleCard(child: child),
      ),
    ),
  );
}
