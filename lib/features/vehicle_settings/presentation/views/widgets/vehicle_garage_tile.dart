import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../../../core/services/vehicle/domain/entities/garage_bike.dart';
import '../../bloc/garage_bloc.dart';
import '../../enums/garage_action.dart';
import 'vehicle_profile_sheet.dart';

class VehicleGarageTile extends StatelessWidget {
  const VehicleGarageTile({required this.state, required this.bike, super.key});

  static const double _detailsIndent = SaddleSpacing.lg + 40 + SaddleSpacing.md;

  final GarageState state;
  final GarageBike bike;

  Future<void> _act(BuildContext context, GarageAction action) async {
    final bloc = context.read<GarageBloc>();
    switch (action) {
      case GarageAction.details:
        await VehicleProfileSheet.show(context: context, bike: bike);
      case GarageAction.rename:
        final name = await ModalService.showPopup<String>(
          context: context,
          builder: (_) => AppTextInputDialog(
            title: LocaleKeys.features_vehicleSettings_garage_rename.tr(),
            label: LocaleKeys.features_vehicleSettings_garage_renameHint.tr(),
            fieldId: 'garage_rename_field',
            initialText: bike.name,
          ),
        );
        if (name != null && name.isNotEmpty) {
          bloc.add(GarageBikeRenamed(bike.address, name));
        }
      case GarageAction.remove:
        final confirmed = await ModalService.showPopup<bool>(
          context: context,
          builder: (_) => AppConfirmDialog(
            title: LocaleKeys.features_vehicleSettings_garage_remove.tr(),
            message: LocaleKeys.features_vehicleSettings_garage_removeConfirm
                .tr(args: [bike.name]),
            confirmLabel: LocaleKeys.features_vehicleSettings_garage_remove
                .tr(),
            confirmId: 'garage_remove_confirm',
            destructive: true,
          ),
        );
        if (confirmed ?? false) {
          bloc.add(GarageBikeRemoved(bike.address));
        }
    }
  }

  Future<void> _menu(BuildContext context, String id) async {
    final button = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final position = RelativeRect.fromRect(
      topLeft & button.size,
      Offset.zero & overlay.size,
    );
    final action = await showMenu<GarageAction>(
      context: context,
      position: position,
      items: [
        for (final action in GarageAction.values)
          PopupMenuItem(
            key: Key('${id}_${action.name}'),
            value: action,
            child: Text(action.label),
          ),
      ],
    );
    if (action != null && context.mounted) {
      await _act(context, action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = state.tileId(bike: bike);
    final selected = state.isSelected(bike: bike);
    final incomplete = state.needsDetails(bike: bike);
    final badgeLabel = LocaleKeys.features_vehicleSettings_profile_completeBadge
        .tr();
    void openDetails() =>
        unawaited(VehicleProfileSheet.show(context: context, bike: bike));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          identifier: id,
          selected: selected,
          onTapHint: selected ? null : state.useHint(bike: bike),
          child: SaddleListTile(
            key: Key(id),
            icon: selected
                ? Icons.radio_button_checked
                : Icons.radio_button_off,
            tone: selected ? SaddleTone.accent : SaddleTone.neutral,
            title: bike.name,
            subtitle: state.subtitle(bike: bike),
            onTap: selected
                ? null
                : () {
                    unawaited(Haptics.play(SaddleHaptic.selection));
                    context.read<GarageBloc>().add(
                      GarageBikeSelected(bike.address),
                    );
                  },
            trailing: Builder(
              builder: (menuContext) => Semantics(
                container: true,
                child: SaddleIconButton(
                  key: Key('${id}_menu'),
                  variant: SaddleIconButtonVariant.plain,
                  icon: Icons.more_vert_rounded,
                  semanticLabel: LocaleKeys
                      .features_vehicleSettings_garage_actions
                      .tr(args: [bike.name]),
                  onPressed: () => unawaited(_menu(menuContext, id)),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _detailsIndent,
            0,
            SaddleSpacing.lg,
            SaddleSpacing.sm,
          ),
          child: Wrap(
            spacing: SaddleSpacing.sm,
            runSpacing: SaddleSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (incomplete)
                Semantics(
                  identifier: '${id}_incomplete',
                  container: true,
                  child: Pressable(
                    key: Key('${id}_incomplete'),
                    onTap: openDetails,
                    haptic: SaddleHaptic.selection,
                    semanticLabel: badgeLabel,
                    focusBorderRadius: SaddleRadii.pillAll,
                    child: ExcludeSemantics(
                      child: SaddleStatusBadge(
                        label: badgeLabel,
                        tone: SaddleTone.warning,
                        icon: Icons.edit_note_rounded,
                      ),
                    ),
                  ),
                ),
              Semantics(
                identifier: '${id}_details_button',
                container: true,
                child: SaddleButton(
                  key: Key('${id}_details_button'),
                  variant: SaddleButtonVariant.ghost,
                  size: SaddleButtonSize.compact,
                  icon: Icons.tune_rounded,
                  label: LocaleKeys.features_vehicleSettings_profile_title.tr(),
                  onPressed: openDetails,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
