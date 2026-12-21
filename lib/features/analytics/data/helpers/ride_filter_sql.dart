import '../../domain/enums/ride_sort.dart';
import '../../domain/helpers/ride_zone.dart';
import '../../domain/params/ride_filter.dart';

abstract final class RideFilterSql {
  static String orderBy({required RideSort sort}) => switch (sort) {
    RideSort.newest => 'start DESC, id DESC',
    RideSort.oldest => 'start ASC, id ASC',
    RideSort.longest => 'distance_m DESC, id DESC',
    RideSort.fastest => 'max_speed DESC, id DESC',
    RideSort.longestTime => 'moving_s DESC, id DESC',
  };

  static (String?, List<Object>) where({
    required RideFilter filter,
    required DateTime today,
    required RideZone zone,
  }) {
    final clauses = <String>[];
    final args = <Object>[];
    final bike = filter.bike;
    if (bike != null) {
      clauses.add('(bike IS NULL OR bike = ?)');
      args.add(bike);
    }
    final days = filter.period.days;
    if (days != null) {
      clauses.add('start >= ?');
      args.add(
        zone.startOfDay(
          day: RideZone.addDays(day: today, days: -(days - 1)),
        ),
      );
    }
    if (filter.starred) {
      clauses.add('starred = 1');
    }
    if (filter.navigated) {
      clauses.add('nav_s > 0');
    }
    final query = filter.query.trim();
    if (query.isNotEmpty) {
      clauses.add(
        r"(name LIKE ? ESCAPE '\' OR from_place LIKE ? ESCAPE '\' OR to_place LIKE ? ESCAPE '\')",
      );
      final like =
          '%${query.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
      args.addAll([like, like, like]);
    }
    final minKm = filter.minKm;
    if (minKm != null) {
      clauses.add('distance_m >= ?');
      args.add((minKm * 1000).toInt());
    }
    final maxKm = filter.maxKm;
    if (maxKm != null) {
      clauses.add('distance_m <= ?');
      args.add((maxKm * 1000).toInt());
    }
    final minTop = filter.minTopSpeedKmh;
    if (minTop != null) {
      clauses.add('max_speed >= ?');
      args.add(minTop);
    }
    if (!filter.samples) {
      clauses.add('demo = 0');
    }
    return (clauses.isEmpty ? null : clauses.join(' AND '), args);
  }
}
