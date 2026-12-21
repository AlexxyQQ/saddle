import 'package:easy_localization/easy_localization.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../features/care/domain/entities/care_status.dart';
import '../../features/care/domain/helpers/care_math.dart';
import '../../features/care/presentation/bloc/care_state.dart';
import '../../features/care/presentation/enums/care_urgency_content.dart';
import '../../features/care/presentation/formatters/care_format.dart';

class CareSummary {
  const CareSummary({required this.state});

  final CareState state;

  CareStatus? get status => state.status.isReady
      ? CareMath.mostUrgent(statuses: state.statuses)
      : null;

  String get value {
    final current = status;
    if (current == null) {
      return LocaleKeys.features_dashboard_careNotLogged.tr();
    }
    return current.urgency.isDue
        ? current.urgency.label
        : LocaleKeys.features_dashboard_careAllGood.tr();
  }

  String get detail {
    final current = status;
    return current == null ? '' : CareFormat.summary(status: current);
  }
}
