import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/router/app_router.dart';

void main() {
  List<String>? names(String path) {
    final matches = AppRouter().matcher.match(path, includePrefixMatches: true);
    return matches
        ?.expand(
          (match) => [
            match.name,
            ...?match.children?.map((child) => child.name),
          ],
        )
        .toList();
  }

  for (final path in ['/analytics', '/rides', '/dashboard/analytics']) {
    test('$path lands on the ride list', () {
      expect(
        names(path),
        containsAll([DashboardRoute.name, AnalyticsRoute.name]),
      );
    });
  }

  test('the stats and ride links keep their own screens', () {
    expect(names('/analytics/summary')?.last, AnalyticsSummaryRoute.name);
    expect(names('/rides/7')?.last, RideDetailRoute.name);
  });
}
