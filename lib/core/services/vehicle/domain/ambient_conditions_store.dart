import 'entities/ambient_conditions.dart';

abstract interface class IAmbientConditionsStore {
  AmbientConditions get current;

  void update({required AmbientConditions conditions});
}
