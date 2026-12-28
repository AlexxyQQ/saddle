import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import '../../config/env/app_env.dart';

HttpClientAdapter? createDevHttpClientAdapter({
  required String baseUrl,
  @visibleForTesting bool isDebug = kDebugMode,
  @visibleForTesting String proxy = AppEnv.devProxy,
  @visibleForTesting bool trustSelfSigned = AppEnv.devTrustSelfSignedCerts,
}) {
  if (!isDebug) {
    return null;
  }
  if (proxy.isEmpty && !trustSelfSigned) {
    return null;
  }
  final apiUri = Uri.tryParse(baseUrl);
  final canTrustCert =
      trustSelfSigned && apiUri != null && apiUri.host.isNotEmpty;

  return IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      if (proxy.isNotEmpty) {
        client.findProxy = (_) => 'PROXY $proxy';
      }
      if (canTrustCert) {
        client.badCertificateCallback = (cert, host, port) =>
            matchesDevCertificateHost(baseUrl: baseUrl, host: host, port: port);
      }
      return client;
    },
  );
}

bool matchesDevCertificateHost({
  required String baseUrl,
  required String host,
  required int port,
}) {
  final apiUri = Uri.tryParse(baseUrl);
  if (apiUri == null || apiUri.host.isEmpty) {
    return false;
  }
  return host.toLowerCase() == apiUri.host.toLowerCase() && port == apiUri.port;
}
