import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

abstract final class SmartXonnectProtocol {
  static final Uuid service = Uuid.parse(
    '5456534d-5647-5341-5342-454e544f5251',
  );
  static final Uuid write = Uuid.parse('00005352-0000-1000-8000-00805f9b34fb');
  static final Uuid notify = Uuid.parse('00005354-0000-1000-8000-00805f9b34fb');
  static const int mtu = 512;
  static const String clusterKeyword = 'TVS';
  static const String excludedKeyword = 'HUD';

  static bool isClusterName({required String name}) {
    final upper = name.toUpperCase();
    return upper.contains(clusterKeyword) && !upper.contains(excludedKeyword);
  }

  static bool sameId({required Uuid a, required Uuid b}) =>
      a.expanded == b.expanded;

  static Service? clusterService({required List<Service> services}) {
    for (final candidate in services) {
      if (sameId(a: candidate.id, b: service)) {
        return candidate;
      }
    }
    for (final candidate in services) {
      final ids = candidate.characteristics.map((c) => c.id);
      if (ids.any((id) => sameId(a: id, b: write)) &&
          ids.any((id) => sameId(a: id, b: notify))) {
        return candidate;
      }
    }
    return null;
  }

  static bool isWritable({required Service? service}) =>
      service?.characteristics.any(
        (c) =>
            sameId(a: c.id, b: write) &&
            (c.isWritableWithResponse || c.isWritableWithoutResponse),
      ) ??
      false;
}
