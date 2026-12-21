import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/analytics/domain/entities/map_tile_source.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_basemap_cubit.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_raster_layer.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_tile_layer.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../../../../helpers/mock_ride_basemap_cubit.dart';

void main() {
  const source = MapTileSource(
    urlTemplate: 'https://tiles.test/{z}/{x}/{y}.pbf',
    minZoom: 0,
    maxZoom: 14,
  );

  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late Directory temp;

  void answerPaths(String? path) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(paths, (_) async => path);

  setUp(() {
    temp = Directory.systemTemp.createTempSync('ride_map');
    imageCache
      ..clear()
      ..clearLiveImages();
    answerPaths(temp.path);
  });

  tearDown(() {
    answerPaths(null);
    temp.deleteSync(recursive: true);
  });

  Future<MockRideBasemapCubit> pump(
    WidgetTester tester, {
    required RideBasemapState state,
    required ThemeData theme,
  }) async {
    final cubit = MockRideBasemapCubit();
    whenListen(
      cubit,
      const Stream<RideBasemapState>.empty(),
      initialState: state,
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: BlocProvider<RideBasemapCubit>.value(
            value: cubit,
            child: const FlutterMap(
              options: MapOptions(initialCenter: LatLng(27.7, 85.3)),
              children: [RideTileLayer()],
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    return cubit;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  for (final (theme, id) in [
    (AppTheme.light, 'positron'),
    (AppTheme.dark, 'dark-matter'),
  ]) {
    testWidgets('draws the $id style for its theme', (tester) async {
      await pump(
        tester,
        state: const RideBasemapState(source: source),
        theme: theme,
      );

      final layer = tester.widget<VectorTileLayer>(
        find.byType(VectorTileLayer),
      );
      expect(layer.theme.id, id);
      expect(layer.theme.tileSources, {'openmaptiles'});
      expect(find.byType(RideRasterLayer), findsNothing);
      await settle(tester);
    });
  }

  testWidgets('reports tiles that cannot be loaded', (tester) async {
    final cubit = await pump(
      tester,
      state: const RideBasemapState(source: source),
      theme: AppTheme.light,
    );

    verify(cubit.tilesFailed).called(greaterThan(0));
    await settle(tester);
  });

  testWidgets('reports a cache that cannot be written', (tester) async {
    answerPaths('${temp.path}/file');
    File('${temp.path}/file').writeAsStringSync('');

    final cubit = await pump(
      tester,
      state: const RideBasemapState(source: source),
      theme: AppTheme.light,
    );

    expect(find.byType(VectorTileLayer), findsNothing);
    verify(cubit.tilesFailed).called(1);
    await settle(tester);
  });

  for (final (theme, dark) in [
    (AppTheme.light, false),
    (AppTheme.dark, true),
  ]) {
    testWidgets('backs up with OpenStreetMap, dark: $dark', (tester) async {
      await pump(
        tester,
        state: const RideBasemapState(source: source, backup: true),
        theme: theme,
      );

      final raster = tester.widget<TileLayer>(
        find.descendant(
          of: find.byType(RideRasterLayer),
          matching: find.byType(TileLayer),
        ),
      );
      expect(raster.urlTemplate, RideRasterLayer.urlTemplate);
      expect(raster.tileBuilder, dark ? isNotNull : isNull);
      expect(find.byType(VectorTileLayer), findsOneWidget);
      await settle(tester);
    });
  }
}
