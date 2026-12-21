import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../../../../core/services/vehicle/domain/entities/garage_bike.dart';
import '../enums/profile_save_status.dart';
import '../enums/vehicle_model_content.dart';
import '../formatters/vehicle_profile_format.dart';

part 'garage_state.freezed.dart';

@freezed
abstract class GarageState with _$GarageState {
  const GarageState._();

  const factory GarageState({
    @Default(Garage()) Garage garage,
    @Default(false) bool loaded,
    Failure? failure,
    @Default(ProfileSaveStatus.idle) ProfileSaveStatus profileSave,
    Failure? profileFailure,
  }) = _GarageState;

  String? get errorText => failure?.displayText;

  String? get profileErrorText => profileFailure?.displayText;

  List<GarageBike> get bikes => garage.bikes;

  String? get selectedAddress => garage.selectedAddress;

  GarageBike? get selectedBike => bikeAt(address: selectedAddress);

  bool get selectedNeedsDetails {
    final bike = selectedBike;
    return bike != null && needsDetails(bike: bike);
  }

  bool get showsEmpty => loaded && garage.isEmpty;

  GarageBike? bikeAt({required String? address}) {
    for (final bike in garage.bikes) {
      if (bike.address == address) {
        return bike;
      }
    }
    return null;
  }

  bool isSelected({required GarageBike bike}) =>
      bike.address == garage.selectedAddress;

  bool needsDetails({required GarageBike bike}) =>
      !bike.profile.isComplete(ev: bike.model?.ev ?? false);

  String tileId({required GarageBike bike}) =>
      'garage_bike_${bike.address.replaceAll(':', '')}';

  String detail({required GarageBike bike}) => [
    ?bike.profile.registration,
    bike.address,
    ?bike.model?.title,
    if (isSelected(bike: bike))
      LocaleKeys.features_vehicleSettings_garage_selected.tr(),
  ].join(' · ');

  String? profileSummary({required GarageBike bike}) =>
      VehicleProfileFormat.summary(profile: bike.profile, model: bike.model);

  String subtitle({required GarageBike bike}) =>
      [detail(bike: bike), ?profileSummary(bike: bike)].join('\n');

  String useHint({required GarageBike bike}) =>
      LocaleKeys.features_vehicleSettings_garage_use.tr(args: [bike.name]);
}
