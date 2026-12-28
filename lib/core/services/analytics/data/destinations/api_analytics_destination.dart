import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../domain/analytics_destination.dart';
import '../../domain/analytics_event.dart';
import '../../domain/analytics_rejected_exception.dart';
import '../analytics_event_json.dart';
import '../helpers/analytics_names.dart';

@lazySingleton
class ApiAnalyticsDestination implements IAnalyticsDestination {
  ApiAnalyticsDestination({
    @Named(AnalyticsNames.apiDio) required Dio dio,
    @Named(AnalyticsNames.apiUrl) required String endpoint,
  }) : _dio = dio,
       _endpoint = endpoint;

  static const String destinationId = 'api';

  final Dio _dio;
  final String _endpoint;

  @override
  String get id => destinationId;

  @override
  Future<void> setUserId({required String? userId}) async {}

  @override
  Future<void> send({required List<AnalyticsEvent> events}) async {
    if (events.isEmpty) {
      return;
    }
    try {
      await _dio.post<void>(
        _endpoint,
        data: {
          'sent_at': DateTime.now().toUtc().toIso8601String(),
          'events': [
            for (final event in events)
              AnalyticsEventJson.encodeEvent(event: event),
          ],
        },
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null &&
          status >= 400 &&
          status < 500 &&
          status != 408 &&
          status != 429) {
        throw AnalyticsRejectedException(statusCode: status);
      }
      rethrow;
    }
  }
}
