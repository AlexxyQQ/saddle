import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_toggle_row.dart';

class VehicleMusicTile extends StatelessWidget {
  const VehicleMusicTile({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
    child: SaddleCard(
      padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
      child: VehicleToggleRow(
        id: 'vehicle_settings_native_music_switch',
        icon: Icons.music_note_outlined,
        title: LocaleKeys.features_vehicleSettings_nativeMusic.tr(),
        subtitle: state.nativeMusicHint,
        value: state.nativeMusic && state.nativeMusicSupported,
        onChanged: state.nativeMusicSupported
            ? (value) => context.read<VehicleSettingsBloc>().add(
                VehicleSettingsNativeMusicToggled(value),
              )
            : null,
      ),
    ),
  );
}
