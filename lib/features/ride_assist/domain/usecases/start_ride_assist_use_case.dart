import 'package:injectable/injectable.dart';

import '../services/call_session.dart';
import '../services/caller_sharing.dart';
import '../services/message_session.dart';
import '../services/navigation_session.dart';

@lazySingleton
class StartRideAssistUseCase {
  const StartRideAssistUseCase({
    required INavigationSession navigation,
    required ICallSession calls,
    required ICallerSharing sharing,
    required IMessageSession messages,
  }) : _navigation = navigation,
       _calls = calls,
       _sharing = sharing,
       _messages = messages;

  final INavigationSession _navigation;
  final ICallSession _calls;
  final ICallerSharing _sharing;
  final IMessageSession _messages;

  void call() {
    _navigation.start();
    _calls.start();
    _sharing.start();
    _messages.start();
  }
}
