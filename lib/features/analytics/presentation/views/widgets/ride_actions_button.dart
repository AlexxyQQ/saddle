import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/ride_actions_bloc.dart';
import 'ride_actions_sheet.dart';

class RideActionsButton extends StatelessWidget {
  const RideActionsButton({super.key});

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<RideActionsBloc>();
    await showSaddleSheet<void>(
      context: context,
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const RideActionsSheet()),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'ride_history_menu',
    child: SaddleIconButton(
      key: const Key('ride_history_menu'),
      variant: SaddleIconButtonVariant.plain,
      icon: Icons.more_horiz_rounded,
      semanticLabel: LocaleKeys.features_analytics_moreActions.tr(),
      onPressed: () => unawaited(_open(context)),
    ),
  );
}
