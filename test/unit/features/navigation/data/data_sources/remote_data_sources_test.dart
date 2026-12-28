import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/config/constants/api/api_constants.dart';
import 'package:saddle/core/network/api_client.dart';
import 'package:saddle/features/navigation/data/data_sources/remote/photon_place_search_data_source.dart';
import 'package:saddle/features/navigation/data/data_sources/remote/valhalla_routing_data_source.dart';
import 'package:saddle/features/navigation/data/helpers/request_pacer.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';

import '../../support/polyline_encoder.dart';

class _Client implements IApiClient {
  _Client(this.response);

  final Object? response;
  String? path;
  Object? body;
  Map<String, Object?>? query;
  int calls = 0;

  Future<T> _answer<T>(JsonDecoder<T> decode) async {
    calls++;
    return decode(response);
  }

  @override
  Future<T> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) {
    this.path = path;
    this.query = query;
    return _answer(decode);
  }

  @override
  Future<T> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) {
    this.path = path;
    this.body = body;
    this.query = query;
    return _answer(decode);
  }

  @override
  Future<T> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<T> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<T> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();
}

void main() {
  test(
    'the services are public https hosts and the client has no personal data',
    () {
      expect(ApiConstants.valhallaBaseUrl, startsWith('https://'));
      expect(ApiConstants.photonBaseUrl, startsWith('https://'));
      expect(ApiConstants.clientName, 'Saddle');
      expect(ApiConstants.clientName, isNot(contains('@')));
      expect(ApiConstants.clientId, 'saddle');
    },
  );

  group('ValhallaRoutingDataSource', () {
    final response = {
      'trip': {
        'summary': {'length': 1.0, 'time': 60.0},
        'legs': [
          {
            'shape': PolylineEncoder.encode(
              points: const [
                GeoPoint(latitude: 27.7, longitude: 85.3),
                GeoPoint(latitude: 27.71, longitude: 85.3),
              ],
            ),
            'maneuvers': <Object>[],
          },
        ],
      },
    };

    test('asks for a scooter route with only the two points', () async {
      final client = _Client(response);
      final source = ValhallaRoutingDataSource(client: client);
      final model = await source.route(
        from: const GeoPoint(latitude: 27.7048123456, longitude: 85.3071987654),
        to: const GeoPoint(latitude: 27.6728, longitude: 85.325),
      );
      expect(client.path, 'route');
      expect(client.body, {
        'locations': [
          {'lat': 27.70481, 'lon': 85.3072, 'type': 'break'},
          {'lat': 27.6728, 'lon': 85.325, 'type': 'break'},
        ],
        'costing': 'motor_scooter',
        'directions_options': {'units': 'kilometers', 'language': 'en-US'},
      });
      expect(model.lengthKm, 1);
    });

    test('never sends two requests within a second', () {
      fakeAsync((async) {
        final client = _Client(response);
        final source = ValhallaRoutingDataSource(
          client: client,
          pacer: RequestPacer(
            gap: const Duration(seconds: 1),
            clock: () => DateTime(2026).add(async.elapsed),
          ),
        );
        const point = GeoPoint(latitude: 27, longitude: 85);
        unawaited(source.route(from: point, to: point));
        unawaited(source.route(from: point, to: point));
        async.flushMicrotasks();
        expect(client.calls, 1);
        async.elapse(const Duration(seconds: 1));
        expect(client.calls, 2);
      });
    });
  });

  group('PhotonPlaceSearchDataSource', () {
    final response = {
      'features': [
        {
          'properties': {'name': 'Boudha'},
          'geometry': {
            'coordinates': [85.36, 27.72],
          },
        },
      ],
    };

    test('sends the words, a small limit and no location', () async {
      final client = _Client(response);
      final source = PhotonPlaceSearchDataSource(client: client);
      final places = await source.search(query: 'Boudha', languageCode: 'en');
      expect(client.path, 'api/');
      expect(client.query, {'q': 'Boudha', 'limit': 6, 'lang': 'en'});
      expect(places.single.name, 'Boudha');
    });

    test('leaves out a language the service does not support', () async {
      final client = _Client(response);
      final source = PhotonPlaceSearchDataSource(client: client);
      await source.search(query: 'Boudha', languageCode: 'ne');
      expect(client.query, {'q': 'Boudha', 'limit': 6});
    });
  });
}
