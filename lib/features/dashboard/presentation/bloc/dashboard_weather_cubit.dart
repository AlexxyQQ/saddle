import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../weather/domain/usecases/get_weather_report_use_case.dart';
import '../enums/dashboard_weather_status.dart';
import 'dashboard_weather_state.dart';

export 'dashboard_weather_state.dart';

@injectable
class DashboardWeatherCubit extends Cubit<DashboardWeatherState> {
  DashboardWeatherCubit({required GetWeatherReportUseCase getWeatherReport})
    : _getWeatherReport = getWeatherReport,
      super(const DashboardWeatherState());

  final GetWeatherReportUseCase _getWeatherReport;

  Future<void> load() async {
    emit(state.copyWith(status: DashboardWeatherStatus.loading, failure: null));
    final result = await _getWeatherReport(weather: true, place: true);
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: DashboardWeatherStatus.failure,
          failure: failure,
        ),
        (report) => state.copyWith(
          status: report.isEmpty
              ? DashboardWeatherStatus.empty
              : DashboardWeatherStatus.ready,
          report: report,
        ),
      ),
    );
  }
}
