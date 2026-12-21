import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/fill.dart';
import '../../bloc/care_bloc.dart';
import 'add_fill_dialog.dart';

class CarePendingRefuelCard extends StatelessWidget {
  const CarePendingRefuelCard({
    required this.fill,
    required this.text,
    super.key,
  });

  final Fill fill;
  final String text;

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final params = await AddFillDialog.show(context: context, fill: fill);
    if (params != null) {
      bloc.add(CareFillUpdated(fill.edited(params: params)));
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'care_pending_refuel',
    liveRegion: true,
    child: SaddleCard(
      key: const Key('care_pending_refuel'),
      tone: SaddleTone.warning,
      padding: EdgeInsets.zero,
      onTap: () => unawaited(_edit(context)),
      child: SaddleListTile(
        icon: Icons.local_gas_station,
        tone: SaddleTone.warning,
        title: text,
        showChevron: true,
      ),
    ),
  );
}
