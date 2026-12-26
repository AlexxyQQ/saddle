import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../helpers/crash_call.dart';

class CrashCallButton extends StatelessWidget {
  const CrashCallButton({
    required this.id,
    required this.label,
    required this.number,
    this.variant = SaddleButtonVariant.tonal,
    super.key,
  });

  final String id;
  final String label;
  final String number;
  final SaddleButtonVariant variant;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    child: SaddleButton(
      key: Key(id),
      variant: variant,
      icon: Icons.call_rounded,
      expand: true,
      label: label,
      onPressed: () => unawaited(CrashCall.dial(number: number)),
    ),
  );
}
