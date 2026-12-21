import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../../../core/services/vehicle/domain/entities/garage_bike.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../bloc/garage_bloc.dart';
import '../../forms/vehicle_profile_form_controller.dart';
import 'vehicle_profile_fields.dart';

class VehicleProfileSheet extends StatefulWidget {
  const VehicleProfileSheet({required this.bike, super.key});

  final GarageBike bike;

  static Future<void> show({
    required BuildContext context,
    required GarageBike bike,
  }) {
    final bloc = context.read<GarageBloc>();
    return showSaddleSheet<void>(
      context: context,
      expandable: true,
      isDismissible: false,
      builder: (_) => BlocProvider<GarageBloc>.value(
        value: bloc,
        child: VehicleProfileSheet(bike: bike),
      ),
    );
  }

  @override
  State<VehicleProfileSheet> createState() => _VehicleProfileSheetState();
}

class _VehicleProfileSheetState extends State<VehicleProfileSheet> {
  late final VehicleProfileFormController _form = VehicleProfileFormController(
    profile: widget.bike.profile,
    model: widget.bike.model ?? VehicleModel.fallback,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.validate()) {
      unawaited(Haptics.play(SaddleHaptic.warning));
      return;
    }
    context.read<GarageBloc>().add(
      GarageProfileSaveRequested(widget.bike.address, _form.toProfile()),
    );
  }

  Future<void> _close() async {
    final navigator = Navigator.of(context);
    if (!_form.isDirty) {
      navigator.pop();
      return;
    }
    final discard = await ModalService.showPopup<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: LocaleKeys.features_vehicleSettings_profile_discardTitle.tr(),
        message: LocaleKeys.features_vehicleSettings_profile_discardMessage
            .tr(),
        confirmLabel: LocaleKeys.features_vehicleSettings_profile_discard.tr(),
        confirmId: 'vehicle_profile_discard',
        destructive: true,
      ),
    );
    if ((discard ?? false) && mounted) {
      navigator.pop();
    }
  }

  void _onSaveStatus(BuildContext context, GarageState state) {
    if (state.profileSave.isSaved) {
      unawaited(Haptics.play(SaddleHaptic.success));
      SaddleToast.show(
        context,
        message: LocaleKeys.features_vehicleSettings_profile_saved.tr(),
        tone: SaddleTone.success,
        icon: Icons.check_circle_outline_rounded,
      );
      Navigator.of(context).pop();
    } else if (state.profileSave.isFailed) {
      unawaited(Haptics.play(SaddleHaptic.error));
      SaddleToast.show(
        context,
        message:
            state.profileErrorText ??
            LocaleKeys.common_errors_somethingWentWrong.tr(),
        tone: SaddleTone.danger,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_close());
        }
      },
      child: BlocListener<GarageBloc, GarageState>(
        listenWhen: (previous, current) =>
            previous.profileSave != current.profileSave,
        listener: _onSaveStatus,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaddleSpacing.xl,
                0,
                SaddleSpacing.md,
                SaddleSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      container: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocaleKeys.features_vehicleSettings_profile_title
                                .tr(),
                            style: t.title2.copyWith(color: c.ink),
                          ),
                          Text(
                            widget.bike.name,
                            style: t.footnote.copyWith(color: c.inkSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Semantics(
                    identifier: 'vehicle_profile_close',
                    container: true,
                    child: SaddleIconButton(
                      key: const Key('vehicle_profile_close'),
                      variant: SaddleIconButtonVariant.plain,
                      icon: Icons.close_rounded,
                      semanticLabel: LocaleKeys
                          .features_vehicleSettings_profile_close
                          .tr(),
                      onPressed: () => unawaited(_close()),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                key: const Key('vehicle_profile_scroll'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  SaddleSpacing.screenGutter,
                  SaddleSpacing.sm,
                  SaddleSpacing.screenGutter,
                  SaddleSpacing.lg,
                ),
                child: VehicleProfileFields(form: _form),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaddleSpacing.screenGutter,
                SaddleSpacing.sm,
                SaddleSpacing.screenGutter,
                SaddleSpacing.lg,
              ),
              child: BlocBuilder<GarageBloc, GarageState>(
                buildWhen: (previous, current) =>
                    previous.profileSave != current.profileSave,
                builder: (context, state) => Semantics(
                  identifier: 'vehicle_profile_save',
                  container: true,
                  child: SaddleButton(
                    key: const Key('vehicle_profile_save'),
                    expand: true,
                    label: LocaleKeys.features_vehicleSettings_profile_save
                        .tr(),
                    loading: state.profileSave.isSaving,
                    onPressed: state.profileSave.isSaving ? null : _save,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
