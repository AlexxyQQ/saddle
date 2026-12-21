import 'package:easy_localization/easy_localization.dart';

import '../error/failure.dart';

extension FailureText on Failure {
  String get displayText => serverMessage ?? messageKey.tr();
}
