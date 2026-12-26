import 'package:flutter/widgets.dart';

import '../../features/app_settings/presentation/views/widgets/widgets_exports.dart';
import 'crash_alert_slot.dart';

class AppRowsSlot extends StatelessWidget {
  const AppRowsSlot({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [LanguageTile(), CrashAlertSlot()],
  );
}
