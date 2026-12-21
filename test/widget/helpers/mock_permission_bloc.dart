import 'package:bloc_test/bloc_test.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';

class MockPermissionBloc extends MockBloc<PermissionEvent, PermissionState>
    implements PermissionBloc {}
