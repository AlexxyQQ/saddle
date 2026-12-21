import 'package:freezed_annotation/freezed_annotation.dart';

part 'service_milestone.freezed.dart';

@freezed
abstract class ServiceMilestone with _$ServiceMilestone {
  const factory ServiceMilestone({required int km, required int months}) =
      _ServiceMilestone;
}
