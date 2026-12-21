import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_basemap_cubit.dart';
import 'package:saddle/features/analytics/presentation/enums/ride_basemap.dart';
import 'package:saddle/features/analytics/presentation/enums/ride_map_credit.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_route_map.dart';

import '../../../../../helpers/mock_ride_basemap_cubit.dart';
import '../../../../../helpers/test_app.dart';

void main() {
  const route = [
    RoutePoint(t: 0, latitude: 27.70, longitude: 85.30, speedKmh: 20),
    RoutePoint(t: 60000, latitude: 27.71, longitude: 85.31, speedKmh: 40),
  ];

  late MockRideBasemapCubit basemap;

  setUpAll(loadTestTranslations);

  setUp(() {
    basemap = MockRideBasemapCubit();
    whenListen(
      basemap,
      const Stream<RideBasemapState>.empty(),
      initialState: const RideBasemapState(backup: true),
    );
  });

  Future<void> pump(
    WidgetTester tester, {
    List<RoutePoint> points = route,
    ThemeData? theme,
    bool reducedMotion = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider<RideBasemapCubit>.value(
              value: basemap,
              child: RideRouteMap(
                route: points,
                locale: 'en_GB',
                playback: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final toggle = find.byKey(const Key('ride_playback_toggle'));
  final marker = find.byKey(const Key('ride_replay_marker'));
  String time(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('ride_playback_time'))).data!;
  MapOptions options(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap)).options;

  testWidgets('plays, pauses and offers a restart at the end', (tester) async {
    await pump(tester);
    expect(marker, findsNothing);
    expect(time(tester), '0:00 of 1:00');

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(marker, findsOneWidget);
    expect(find.byKey(const Key('ride_replay_path')), findsOneWidget);
    expect(time(tester), '0:05 of 1:00');
    expect(find.byKey(const Key('ride_replay_readout')), findsOneWidget);

    await tester.tap(toggle);
    await tester.pump(const Duration(seconds: 1));
    expect(time(tester), '0:05 of 1:00');

    await tester.tap(toggle);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(time(tester), '1:00 of 1:00');
    expect(find.byIcon(Icons.replay), findsOneWidget);

    await tester.tap(toggle);
    await tester.pump();
    expect(time(tester), '0:00 of 1:00');
    await tester.tap(toggle);
    await tester.pump();
  });

  testWidgets('changes the playback speed', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('ride_playback_speed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_playback_speed_x2')));
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(time(tester), '0:02 of 1:00');
    await tester.tap(toggle);
    await tester.pump();
  });

  testWidgets('scrubs through the ride', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('ride_playback_scrubber')));
    await tester.pump();

    expect(time(tester), '0:30 of 1:00');
    expect(marker, findsOneWidget);
  });

  testWidgets('follows the marker when asked to', (tester) async {
    await pump(tester);
    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;

    await tester.tap(find.byKey(const Key('ride_playback_follow')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ride_playback_scrubber')));
    await tester.pump();

    expect(controller.camera.center.latitude, closeTo(27.705, 1e-6));
    expect(controller.camera.center.longitude, closeTo(85.305, 1e-6));
  });

  testWidgets('steps once a second when motion is reduced', (tester) async {
    await pump(tester, reducedMotion: true);

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(time(tester), '0:00 of 1:00');
    await tester.pump(const Duration(milliseconds: 500));
    expect(time(tester), '0:10 of 1:00');
    await tester.tap(toggle);
    await tester.pump();
  });

  testWidgets('limits how far the map can move and zoom out', (tester) async {
    await pump(tester);
    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;

    controller.move(controller.camera.center, 2);
    expect(controller.camera.zoom, options(tester).minZoom);
    expect(options(tester).minZoom, greaterThan(10));
    controller.move(const LatLng(0, 0), controller.camera.zoom);
    expect(controller.camera.center.latitude, closeTo(27.673, 0.001));
  });

  testWidgets('the map background follows the theme', (tester) async {
    await pump(tester);
    expect(options(tester).backgroundColor, RideBasemap.positron.background);

    await pump(tester, theme: AppTheme.dark);

    expect(options(tester).backgroundColor, RideBasemap.darkMatter.background);
  });

  testWidgets('credits every map source', (tester) async {
    await pump(tester);

    for (final credit in RideMapCredit.values) {
      expect(find.text(credit.label), findsOneWidget);
    }
  });

  testWidgets('keeps the route without any tiles', (tester) async {
    when(() => basemap.state).thenReturn(const RideBasemapState());
    await pump(tester);

    expect(find.byType(TileLayer), findsNothing);
    expect(find.byKey(const Key('ride_route_line')), findsOneWidget);
  });

  testWidgets('hides replay controls without a playable route', (tester) async {
    await pump(tester, points: [route.first]);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(toggle, findsNothing);

    await pump(tester, points: const []);
    expect(find.byType(FlutterMap), findsNothing);
    expect(toggle, findsNothing);
  });
}
