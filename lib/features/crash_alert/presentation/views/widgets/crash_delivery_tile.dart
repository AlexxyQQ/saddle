import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/contact_delivery.dart';
import '../../enums/sms_delivery_status_content.dart';

class CrashDeliveryTile extends StatelessWidget {
  const CrashDeliveryTile({required this.delivery, super.key});

  final ContactDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final contact = delivery.contact;
    return Semantics(
      identifier: 'crash_alert_delivery_${contact.id}',
      liveRegion: true,
      child: SaddleListTile(
        key: Key('crash_alert_delivery_${contact.id}'),
        icon: delivery.status.icon,
        tone: delivery.status.tone,
        title: contact.name,
        subtitle: delivery.status.label,
      ),
    );
  }
}
