import 'package:flutter/material.dart';

import '../design/components/saddle_dialog.dart';

class AppPopupDialog extends StatelessWidget {
  const AppPopupDialog({
    required this.content,
    this.title,
    this.actions = const [],
    super.key,
  });

  final String? title;

  final Widget content;

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) =>
      SaddleDialog(title: title, content: content, actions: actions);
}
