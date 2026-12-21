import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../domain/entities/paired_vehicle.dart';
import 'helpers/smart_xonnect_protocol.dart';

@lazySingleton
class ConnectedDevicesSource {
  ConnectedDevicesSource({
    @ignoreParam MethodChannel channel = const MethodChannel(channelName),
  }) : _channel = channel;

  static const String channelName = 'saddle/bluetooth';

  final MethodChannel _channel;

  Future<List<PairedVehicle>> connectedClusters() async {
    if (kIsWeb ||
        !const {
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return const [];
    }
    try {
      final devices =
          await _channel.invokeListMethod<Map<Object?, Object?>>(
            'connectedDevices',
          ) ??
          const [];
      return [
        for (final device in devices)
          if (device['address'] case final String address)
            if (device['name'] case final String name
                when SmartXonnectProtocol.isClusterName(name: name))
              PairedVehicle(address: address, name: name, bleName: name),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}
