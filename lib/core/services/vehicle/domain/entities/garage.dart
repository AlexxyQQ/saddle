import 'package:freezed_annotation/freezed_annotation.dart';

import 'garage_bike.dart';

part 'garage.freezed.dart';

@freezed
abstract class Garage with _$Garage {
  const Garage._();

  const factory Garage({
    @Default(<GarageBike>[]) List<GarageBike> bikes,
    String? selectedAddress,
  }) = _Garage;

  GarageBike? get selected =>
      bikes.where((bike) => bike.address == selectedAddress).firstOrNull;

  bool get isEmpty => bikes.isEmpty;

  Set<String> get addresses => {for (final bike in bikes) bike.address};
}
