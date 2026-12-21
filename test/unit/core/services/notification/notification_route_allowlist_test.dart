import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/config/constants/paths/app_path.dart';
import 'package:saddle/core/services/notification/data/notification_route_allowlist.dart';

void main() {
  const allowlist = NotificationRouteAllowlist.custom({
    'home': AppPaths.dashboard,
    'order': '/orders',
  });

  test('resolves a known type', () {
    expect(allowlist.resolve({'type': 'order'}), '/orders');
  });

  test('falls back to the route key', () {
    expect(allowlist.resolve({'route': 'home'}), AppPaths.dashboard);
  });

  test('default home destination is the registered home path', () {
    expect(
      NotificationRouteAllowlist().resolve({'type': 'home'}),
      AppPaths.dashboard,
    );
  });

  test('ignores unknown values and raw paths', () {
    expect(allowlist.resolve({'type': '/debug/secret'}), isNull);
    expect(allowlist.resolve({'route': '/orders'}), isNull);
    expect(allowlist.resolve({'redirect_url': '/orders'}), isNull);
    expect(allowlist.resolve({'type': 42}), isNull);
    expect(allowlist.resolve({}), isNull);
  });

  test('hasRoutingKey', () {
    expect(allowlist.hasRoutingKey({'type': 'x'}), isTrue);
    expect(allowlist.hasRoutingKey({'foo': 'x'}), isFalse);
  });
}
