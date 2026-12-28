import 'package:dio/dio.dart';

HttpClientAdapter? createDevHttpClientAdapter({
  required String baseUrl,
  bool isDebug = false,
  String proxy = '',
  bool trustSelfSigned = false,
}) => null;

bool matchesDevCertificateHost({
  required String baseUrl,
  required String host,
  required int port,
}) => false;
