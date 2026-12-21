import 'package:saddle/core/services/analytics/data/helpers/analytics_id_generator.dart';

class SequentialIdGenerator extends AnalyticsIdGenerator {
  int _next = 0;

  @override
  String next() => 'id-${++_next}';
}
