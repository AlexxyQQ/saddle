import 'package:injectable/injectable.dart';

import '../domain/local_notifier.dart';
import 'helpers/notification_display_helper.dart';

@LazySingleton(as: ILocalNotifier)
class AwesomeLocalNotifier implements ILocalNotifier {
  const AwesomeLocalNotifier({required NotificationDisplayHelper display})
    : _display = display;

  final NotificationDisplayHelper _display;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) => _display.showLocal(id: id, title: title, body: body);
}
