import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/ride_history_bloc.dart';
import 'ride_history_filters.dart';

class RideHistoryFilterButton extends StatelessWidget {
  const RideHistoryFilterButton({required this.active, super.key});

  final bool active;

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<RideHistoryBloc>();
    await showSaddleSheet<void>(
      context: context,
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const RideHistoryFilters()),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'ride_history_filter',
    selected: active,
    child: SaddleIconButton(
      key: const Key('ride_history_filter'),
      variant: SaddleIconButtonVariant.plain,
      icon: active ? Icons.filter_alt_rounded : Icons.filter_alt_outlined,
      iconColor: active ? SaddleColors.of(context).accent : null,
      semanticLabel: LocaleKeys.features_analytics_filters.tr(),
      onPressed: () => unawaited(_open(context)),
    ),
  );
}
