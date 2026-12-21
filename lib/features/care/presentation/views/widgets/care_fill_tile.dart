import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/fill.dart';
import '../../bloc/care_bloc.dart';
import 'add_fill_dialog.dart';

class CareFillTile extends StatelessWidget {
  const CareFillTile({required this.fill, required this.state, super.key});

  final Fill fill;
  final CareState state;

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final params = await AddFillDialog.show(context: context, fill: fill);
    if (params != null) {
      bloc.add(CareFillUpdated(fill.edited(params: params)));
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'care_fill_${fill.id}',
    child: SaddleListTile(
      key: Key('care_fill_${fill.id}'),
      icon: fill.auto ? Icons.auto_awesome_outlined : Icons.local_gas_station,
      tone: fill.auto ? SaddleTone.accent : SaddleTone.neutral,
      title: state.fillTitle(fill: fill),
      subtitle: state.fillDetail(fill: fill),
      onTap: () => unawaited(_edit(context)),
      trailing: Semantics(
        identifier: 'care_fill_delete_${fill.id}',
        child: SaddleIconButton(
          key: Key('care_fill_delete_${fill.id}'),
          variant: SaddleIconButtonVariant.plain,
          icon: Icons.delete_outline,
          semanticLabel: state.fillDeleteLabel(fill: fill),
          onPressed: () {
            unawaited(Haptics.play(SaddleHaptic.medium));
            context.read<CareBloc>().add(CareFillDeleted(fill.id));
          },
        ),
      ),
    ),
  );
}
