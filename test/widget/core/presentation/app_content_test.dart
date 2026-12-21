import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/app_content.dart';

void main() {
  const contentKey = Key('content');

  testWidgets('content fits a compact phone and is capped on a tablet', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final viewport in [const Size(320, 480), const Size(1024, 768)]) {
      await tester.binding.setSurfaceSize(viewport);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppContent(child: SizedBox(key: contentKey, height: 80)),
          ),
        ),
      );

      final rect = tester.getRect(find.byKey(contentKey));
      expect(rect.width, viewport.width > 720 ? 720 : viewport.width);
      expect(rect.center.dx, viewport.width / 2);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('content stays inside one pane when a hinge divides the screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(840, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(840, 620),
              displayFeatures: const [
                DisplayFeature(
                  bounds: Rect.fromLTWH(410, 0, 20, 620),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: const Scaffold(
              body: AppContent(child: SizedBox(key: contentKey, height: 80)),
            ),
          ),
        ),
      ),
    );

    expect(tester.getRect(find.byKey(contentKey)).right, 410);
    expect(tester.takeException(), isNull);
  });
}
