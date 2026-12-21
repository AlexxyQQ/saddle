import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_auth_data_source.dart';

class FakeDriveAuth implements IDriveAuthDataSource {
  bool configured = true;
  String account = 'rider@example.com';
  AppException? connectError;
  int issued = 0;
  int restores = 0;
  int signOuts = 0;
  final List<String> cleared = [];
  final List<({bool interactive, String account})> tokenRequests = [];

  @override
  bool get isConfigured => configured;

  @override
  String? email;

  @override
  Future<String?> restore() async {
    restores++;
    return email;
  }

  @override
  Future<String> connect() async {
    if (connectError case final error?) {
      throw error;
    }
    return email = account;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    email = null;
  }

  @override
  Future<String> accessToken({
    required bool interactive,
    required String account,
  }) async {
    tokenRequests.add((interactive: interactive, account: account));
    return 'token${issued++}';
  }

  @override
  Future<void> clearToken({required String token}) async => cleared.add(token);
}
