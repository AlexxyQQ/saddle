import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/caller_sharing_cubit.dart';

class CallerSharingTile extends StatelessWidget {
  const CallerSharingTile({super.key});

  static const String switchId = 'caller_sharing_switch';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<CallerSharingCubit, CallerSharingState>(
      builder: (context, state) {
        final toggle = state.saving
            ? null
            : () {
                unawaited(Haptics.play(SaddleHaptic.selection));
                unawaited(context.read<CallerSharingCubit>().toggle());
              };
        return Semantics(
          identifier: switchId,
          toggled: state.enabled,
          child: SaddleListTile(
            key: const Key(switchId),
            icon: Icons.contact_phone_outlined,
            tone: toggle == null ? SaddleTone.neutral : SaddleTone.accent,
            title: LocaleKeys.features_callerSharing_title.tr(),
            subtitle: state.hint,
            onTap: toggle,
            trailing: ExcludeSemantics(
              child: IgnorePointer(
                child: SaddleSwitch(
                  value: state.enabled,
                  onChanged: toggle == null ? null : (_) => toggle(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
