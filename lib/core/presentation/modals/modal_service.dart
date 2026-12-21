import 'package:flutter/material.dart';

import '../design/components/saddle_dialog.dart';
import '../design/components/saddle_sheet.dart';

abstract final class ModalService {
  static Future<T?> showSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isDismissible = true,
    bool isScrollControlled = true,
    bool showDragHandle = true,
  }) {
    return showSaddleSheet<T>(
      context: context,
      isDismissible: isDismissible,
      enableDrag: isDismissible,
      showDragHandle: isDismissible && showDragHandle,
      builder: builder,
    );
  }

  static Future<T?> showPopup<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showSaddleDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: builder,
    );
  }
}
