import '../../../../core/generic/presentation/bloc/paged_state.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/params/ride_filter.dart';
import '../enums/ride_sort_content.dart';
import '../formatters/ride_format.dart';

typedef RideHistoryState = PagedState<RideRecord, RideFilter>;

extension RideHistoryView on RideHistoryState {
  bool get isFiltered => query != const RideFilter();

  bool get groupsByDay => query.sort.groupsByDay;

  bool startsDay({required int index}) =>
      groupsByDay &&
      (index == 0 ||
          !RideFormat.sameDay(
            a: items[index - 1].summary.start,
            b: items[index].summary.start,
          ));
}
