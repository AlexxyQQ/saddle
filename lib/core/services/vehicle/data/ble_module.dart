import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:injectable/injectable.dart';

import '../domain/text_hold.dart';
import '../domain/vehicle_link.dart';

@module
abstract class BleModule {
  @lazySingleton
  FlutterReactiveBle get reactiveBle => FlutterReactiveBle();

  @lazySingleton
  ITextHold textHold(IVehicleLink link) => link as ITextHold;
}
