part of 'care_bloc.dart';

sealed class CareEvent extends Equatable {
  const CareEvent();

  @override
  List<Object?> get props => [];
}

final class CareStarted extends CareEvent {
  const CareStarted();
}

final class CareFillAdded extends CareEvent {
  const CareFillAdded(this.params);

  final AddFillParams params;

  @override
  List<Object?> get props => [params];
}

final class CareFillUpdated extends CareEvent {
  const CareFillUpdated(this.fill);

  final Fill fill;

  @override
  List<Object?> get props => [fill];
}

final class CareFillDeleted extends CareEvent {
  const CareFillDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class CareItemDone extends CareEvent {
  const CareItemDone(this.item);

  final CareItem item;

  @override
  List<Object?> get props => [item];
}

final class CareRecordSaved extends CareEvent {
  const CareRecordSaved(this.record);

  final CareRecord record;

  @override
  List<Object?> get props => [record];
}

final class CareDueDateSet extends CareEvent {
  const CareDueDateSet(this.item, this.due);

  final CareItem item;
  final DateTime due;

  @override
  List<Object?> get props => [item, due];
}

final class CareServiceDone extends CareEvent {
  const CareServiceDone(this.entry);

  final ServiceEntry entry;

  @override
  List<Object?> get props => [entry];
}

final class CareSettingsChanged extends CareEvent {
  const CareSettingsChanged(this.settings);

  final CareSettings settings;

  @override
  List<Object?> get props => [settings];
}
