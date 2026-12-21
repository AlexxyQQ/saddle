import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/data/helpers/ride_filter_sql.dart';
import 'package:saddle/features/analytics/domain/enums/ride_period.dart';
import 'package:saddle/features/analytics/domain/enums/ride_sort.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';

void main() {
  final today = DateTime.utc(2026, 11, 10);
  (String?, List<Object>) where(
    RideFilter f, {
    RideZone zone = RideZone.universal,
  }) => RideFilterSql.where(filter: f, today: today, zone: zone);
  test('default and blank queries omit WHERE', () {
    for (final f in [const RideFilter(), const RideFilter(query: '  ')]) {
      final (sql, args) = where(f);
      expect(sql, isNull);
      expect(args, isEmpty);
      expect(f.advancedCount, 0);
    }
  });
  test('all clauses and bound arguments remain in matching order', () {
    const filter = RideFilter(
      bike: 'AA:BB',
      period: RidePeriod.week,
      starred: true,
      navigated: true,
      query: '50%_off',
      minKm: 2.5,
      maxKm: 10,
      minTopSpeedKmh: 60,
      samples: false,
    );
    final (sql, args) = where(filter);
    expect(
      sql,
      r"(bike IS NULL OR bike = ?) AND start >= ? AND starred = 1 AND nav_s > 0 AND (name LIKE ? ESCAPE '\' OR from_place LIKE ? ESCAPE '\' OR to_place LIKE ? ESCAPE '\') AND distance_m >= ? AND distance_m <= ? AND max_speed >= ? AND demo = 0",
    );
    expect(args, [
      'AA:BB',
      DateTime.utc(2026, 11, 4).millisecondsSinceEpoch,
      ...List.filled(3, r'%50\%\_off%'),
      2500,
      10000,
      60,
    ]);
    expect('?'.allMatches(sql!).length, args.length);
    expect(filter.advancedCount, 3);
  });
  test('sorts consistently break ties by id', () {
    expect(
      [for (final sort in RideSort.values) RideFilterSql.orderBy(sort: sort)],
      [
        'start DESC, id DESC',
        'start ASC, id ASC',
        'distance_m DESC, id DESC',
        'max_speed DESC, id DESC',
        'moving_s DESC, id DESC',
      ],
    );
  });
  test('month and year start at midnight on the first included date', () {
    for (final (period, days) in [
      (RidePeriod.month, 29),
      (RidePeriod.year, 364),
    ]) {
      final (sql, args) = where(RideFilter(period: period));
      expect(sql, 'start >= ?');
      expect(args, [
        today.subtract(Duration(days: days)).millisecondsSinceEpoch,
      ]);
    }
  });
  test('local period starts at local midnight', () {
    expect(
      where(const RideFilter(period: RidePeriod.week), zone: RideZone.local).$2,
      [DateTime(2026, 11, 4).millisecondsSinceEpoch],
    );
  });
  test('distance ranges independently accept zero', () {
    for (final (filter, clause, value) in [
      (const RideFilter(minKm: 1), 'distance_m >= ?', 1000),
      (const RideFilter(maxKm: 0), 'distance_m <= ?', 0),
    ]) {
      final (sql, args) = where(filter);
      expect(sql, clause);
      expect(args, [value]);
      expect(filter.advancedCount, 1);
    }
  });
  test('LIKE escapes backslash and both wildcards', () {
    expect(
      where(const RideFilter(query: r'  a\b%c_d ')).$2,
      List.filled(3, r'%a\\b\%c\_d%'),
    );
  });
  test('filter combines speed and demo exclusion', () {
    final (sql, args) = where(
      const RideFilter(samples: false, minTopSpeedKmh: 80),
    );
    expect(sql, 'max_speed >= ? AND demo = 0');
    expect(args, [80]);
  });
  test('advanced count combines limits and excludes basic filters', () {
    expect(const RideFilter(sort: RideSort.fastest).advancedCount, 1);
    expect(const RideFilter(minKm: 1, maxKm: 5).advancedCount, 1);
    expect(
      const RideFilter(
        starred: true,
        navigated: true,
        period: RidePeriod.week,
      ).advancedCount,
      0,
    );
  });
}
