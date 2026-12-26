import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/emergency_contact.dart';

class CrashContactTile extends StatelessWidget {
  const CrashContactTile({
    required this.contact,
    required this.onRemove,
    super.key,
  });

  final EmergencyContact contact;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return Semantics(
      identifier: 'crash_alert_contact_${contact.id}',
      child: SaddleListTile(
        key: Key('crash_alert_contact_${contact.id}'),
        icon: Icons.person_outline_rounded,
        tone: SaddleTone.neutral,
        title: contact.name,
        subtitle: contact.number,
        trailing: Semantics(
          identifier: 'crash_alert_remove_${contact.id}',
          child: SaddleIconButton(
            key: Key('crash_alert_remove_${contact.id}'),
            icon: Icons.close_rounded,
            variant: SaddleIconButtonVariant.plain,
            semanticLabel: LocaleKeys.features_crashAlert_removeContact.tr(
              namedArgs: {'name': contact.name},
            ),
            onPressed: () {
              unawaited(Haptics.play(SaddleHaptic.selection));
              onRemove();
            },
          ),
        ),
      ),
    );
  }
}
