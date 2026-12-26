import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/crash_alert_settings.dart';
import '../../bloc/crash_alert_cubit.dart';
import 'crash_add_contact_dialog.dart';
import 'crash_contact_tile.dart';
import 'crash_explain_dialog.dart';

class CrashAlertCard extends StatelessWidget {
  const CrashAlertCard({this.extras = const [], super.key});

  static const String switchId = 'crash_alert_switch';

  final List<Widget> extras;

  Future<void> _toggle(BuildContext context, {required bool android}) async {
    final cubit = context.read<CrashAlertCubit>();
    if (cubit.state.enabled) {
      await cubit.setEnabled(enabled: false);
      return;
    }
    final agreed = await CrashExplainDialog.show(
      context: context,
      android: android,
    );
    if (agreed ?? false) {
      await cubit.setEnabled(enabled: true);
    }
  }

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<CrashAlertCubit>();
    final entry = await CrashAddContactDialog.show(context: context);
    if (entry != null) {
      await cubit.addContact(name: entry.name, number: entry.number);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final android = Theme.of(context).platform != TargetPlatform.iOS;
    return BlocBuilder<CrashAlertCubit, CrashAlertState>(
      builder: (context, state) => Padding(
        padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
        child: SaddleSection(
          title: LocaleKeys.features_crashAlert_section.tr(),
          bottomGap: 0,
          child: SaddleCard(
            padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
            child: state.loading
                ? const Padding(
                    padding: SaddleSpacing.cardInsets,
                    child: SaddleSkeleton.line(width: 160),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        identifier: switchId,
                        toggled: state.enabled,
                        child: SaddleListTile(
                          key: const Key(switchId),
                          icon: Icons.car_crash_outlined,
                          tone: state.enabled
                              ? SaddleTone.accent
                              : SaddleTone.neutral,
                          title: LocaleKeys.features_crashAlert_title.tr(),
                          subtitle: android
                              ? LocaleKeys.features_crashAlert_hintAndroid.tr()
                              : LocaleKeys.features_crashAlert_hintIos.tr(),
                          onTap: state.saving
                              ? null
                              : () => unawaited(
                                  _toggle(context, android: android),
                                ),
                          trailing: ExcludeSemantics(
                            child: IgnorePointer(
                              child: SaddleSwitch(
                                value: state.enabled,
                                onChanged: state.saving ? null : (_) {},
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (state.enabled) ..._enabledRows(context, state),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  List<Widget> _enabledRows(BuildContext context, CrashAlertState state) {
    final cubit = context.read<CrashAlertCubit>();
    final settings = state.settings;
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return [
      ...extras,
      Padding(
        padding: const EdgeInsets.fromLTRB(
          SaddleSpacing.lg,
          SaddleSpacing.md,
          SaddleSpacing.lg,
          SaddleSpacing.xs,
        ),
        child: Text(
          LocaleKeys.features_crashAlert_contacts.tr(
            namedArgs: {
              'count': '${settings.contacts.length}',
              'max': '${CrashAlertSettings.maxContacts}',
            },
          ),
          style: t.callout.copyWith(color: c.inkSecondary),
        ),
      ),
      if (!settings.hasContacts)
        Padding(
          key: const Key('crash_alert_empty'),
          padding: const EdgeInsets.symmetric(
            horizontal: SaddleSpacing.lg,
            vertical: SaddleSpacing.sm,
          ),
          child: Text(
            LocaleKeys.features_crashAlert_contactsEmpty.tr(),
            style: t.body.copyWith(color: c.inkTertiary),
          ),
        ),
      for (final contact in settings.contacts)
        CrashContactTile(
          contact: contact,
          onRemove: () => unawaited(cubit.removeContact(id: contact.id)),
        ),
      if (state.errorText != null)
        Padding(
          key: const Key('crash_alert_error'),
          padding: const EdgeInsets.symmetric(
            horizontal: SaddleSpacing.lg,
            vertical: SaddleSpacing.sm,
          ),
          child: Text(
            state.errorText!,
            style: t.callout.copyWith(color: c.danger),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          SaddleSpacing.lg,
          SaddleSpacing.sm,
          SaddleSpacing.lg,
          SaddleSpacing.xs,
        ),
        child: Wrap(
          spacing: SaddleSpacing.sm,
          runSpacing: SaddleSpacing.sm,
          children: [
            if (settings.canAddContact)
              Semantics(
                identifier: 'crash_alert_add',
                child: SaddleButton(
                  key: const Key('crash_alert_add'),
                  variant: SaddleButtonVariant.tonal,
                  size: SaddleButtonSize.compact,
                  icon: Icons.add_rounded,
                  label: LocaleKeys.features_crashAlert_addContact.tr(),
                  onPressed: state.saving
                      ? null
                      : () => unawaited(_add(context)),
                ),
              ),
            Semantics(
              identifier: 'crash_alert_test',
              child: SaddleButton(
                key: const Key('crash_alert_test'),
                variant: SaddleButtonVariant.secondary,
                size: SaddleButtonSize.compact,
                icon: Icons.play_arrow_rounded,
                label: LocaleKeys.features_crashAlert_test.tr(),
                onPressed: state.canTest ? () => unawaited(cubit.test()) : null,
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.lg,
          vertical: SaddleSpacing.xs,
        ),
        child: Text(
          LocaleKeys.features_crashAlert_testHint.tr(),
          style: t.footnote.copyWith(color: c.inkTertiary),
        ),
      ),
    ];
  }
}
