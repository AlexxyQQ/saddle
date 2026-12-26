import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/navigation/domain/entities/guidance_snapshot.dart';
import 'package:saddle/features/navigation/domain/enums/guidance_status.dart';
import 'package:saddle/features/navigation/domain/usecases/stop_guidance_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/watch_guidance_use_case.dart';
import 'package:saddle/features/navigation/presentation/bloc/navigation_card_cubit.dart';

class _Watch extends Mock implements WatchGuidanceUseCase {}

class _Stop extends Mock implements StopGuidanceUseCase {}

void main() {
  late _Watch watch;
  late _Stop stop;
  late StreamController<GuidanceSnapshot> snapshots;

  setUp(() {
    watch = _Watch();
    stop = _Stop();
    snapshots = StreamController<GuidanceSnapshot>.broadcast();
    when(() => watch()).thenAnswer((_) => snapshots.stream);
    when(() => stop()).thenAnswer((_) async {});
  });

  tearDown(() => snapshots.close());

  test('follows guidance and stops it on request', () async {
    final cubit = NavigationCardCubit(watchGuidance: watch, stopGuidance: stop)
      ..watch();
    expect(cubit.state.guidance.active, isFalse);
    snapshots.add(const GuidanceSnapshot(status: GuidanceStatus.guiding));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.guidance.status, GuidanceStatus.guiding);
    await cubit.stop();
    verify(() => stop()).called(1);
    await cubit.close();
  });

  test('watching twice keeps one subscription', () async {
    final cubit = NavigationCardCubit(watchGuidance: watch, stopGuidance: stop)
      ..watch()
      ..watch();
    snapshots.add(const GuidanceSnapshot(status: GuidanceStatus.rerouting));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.guidance.status, GuidanceStatus.rerouting);
    expect(snapshots.hasListener, isTrue);
    await cubit.close();
    expect(snapshots.hasListener, isFalse);
  });
}
