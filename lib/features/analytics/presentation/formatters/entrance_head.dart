import 'package:flutter/widgets.dart';

import '../../../../core/presentation/design/design.dart';

abstract final class EntranceHead {
  static List<Widget> wrap({required List<Widget> items, required int count}) {
    final head = items.take(count).toList();
    return [...EntranceStagger.wrap(children: head), ...items.skip(count)];
  }
}
