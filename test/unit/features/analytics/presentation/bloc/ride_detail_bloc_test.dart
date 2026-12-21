import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/usecases/delete_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/get_ride_detail_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/rename_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/star_ride_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_detail_bloc.dart';

class _GetRideDetail extends Mock implements GetRideDetailUseCase {}

class _RenameRide extends Mock implements RenameRideUseCase {}

class _StarRide extends Mock implements StarRideUseCase {}

class _DeleteRide extends Mock implements DeleteRideUseCase {}

void main() {
  final getDetail = _GetRideDetail();
  final renameRide = _RenameRide();
  final starRide = _StarRide();
  final deleteRide = _DeleteRide();
  blocTest<RideDetailBloc, RideDetailState>(
    'missing detail exposes failure',
    build: () {
      when(
        () => getDetail(id: 8),
      ).thenAnswer((_) async => const Left(Failure.unknown()));
      return RideDetailBloc(
        getDetail: getDetail,
        renameRide: renameRide,
        starRide: starRide,
        deleteRide: deleteRide,
      );
    },
    act: (bloc) => bloc.add(const RideDetailStarted(8)),
    expect: () => [
      isA<RideDetailState>().having((s) => s.id, 'requested id', 8),
      isA<RideDetailState>().having(
        (s) => s.failure,
        'load failure',
        const Failure.unknown(),
      ),
    ],
  );
}
