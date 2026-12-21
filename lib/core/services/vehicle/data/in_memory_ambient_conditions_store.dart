import 'package:injectable/injectable.dart';

import '../domain/ambient_conditions_store.dart';
import '../domain/entities/ambient_conditions.dart';

@LazySingleton(as: IAmbientConditionsStore)
class InMemoryAmbientConditionsStore implements IAmbientConditionsStore {
  AmbientConditions _current = const AmbientConditions();

  @override
  AmbientConditions get current => _current;

  @override
  void update({required AmbientConditions conditions}) => _current = conditions;
}
