import 'package:bloc_test/bloc_test.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_bloc.dart';

class MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}
