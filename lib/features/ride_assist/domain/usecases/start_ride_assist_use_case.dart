import 'package:injectable/injectable.dart';

import '../services/call_session.dart';
import '../services/caller_sharing.dart';
import '../services/navigation_session.dart';

@lazySingleton
class StartRideAssistUseCase {
  const StartRideAssistUseCase({
    required INavigationSession navigation,
    required ICallSession calls,
    required ICallerSharing sharing,
  }) : _navigation = navigation,
       _calls = calls,
       _sharing = sharing;

  final INavigationSession _navigation;
  final ICallSession _calls;
  final ICallerSharing _sharing;

  void call() {
    _navigation.start();
    _calls.start();
    _sharing.start();
  }
}
