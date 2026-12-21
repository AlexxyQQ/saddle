import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../bloc/ride_detail_bloc.dart';
import '../../enums/ride_detail_status.dart';
import '../../formatters/ride_format.dart';
import '../widgets/widgets_exports.dart';

class RideDetailScreen extends StatelessWidget {
  const RideDetailScreen({super.key});

  static const double _maxWidth = 720;

  Future<void> _rename(BuildContext context, RideDetailState state) async {
    final bloc = context.read<RideDetailBloc>();
    final name = await ModalService.showPopup<String>(
      context: context,
      builder: (_) => AppTextInputDialog(
        title: LocaleKeys.features_analytics_rename.tr(),
        label: LocaleKeys.features_analytics_renameHint.tr(),
        fieldId: 'ride_rename_field',
        initialText: state.record?.name ?? '',
      ),
    );
    if (name != null) {
      bloc.add(RideDetailRenamed(name));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final bloc = context.read<RideDetailBloc>();
    final confirmed = await ModalService.showPopup<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: LocaleKeys.features_analytics_delete.tr(),
        message: LocaleKeys.features_analytics_deleteConfirm.tr(),
        confirmLabel: LocaleKeys.common_words_delete.tr(),
        confirmId: 'ride_delete_confirm',
        destructive: true,
      ),
    );
    if (confirmed ?? false) {
      bloc.add(const RideDetailDeleted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return BlocConsumer<RideDetailBloc, RideDetailState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          (current.failure != null && previous.failure != current.failure),
      listener: (context, state) {
        if (state.status == RideDetailStatus.deleted) {
          unawaited(context.router.maybePop());
        } else if (state.status.isReady && state.errorText != null) {
          SaddleToast.show(
            context,
            message: state.errorText!,
            tone: SaddleTone.danger,
          );
        }
      },
      builder: (context, state) {
        final localized = state.copyWith(locale: locale);
        final record = state.record;
        final c = SaddleColors.of(context);
        return SaddleLargeTitleScaffold(
          title: record == null
              ? LocaleKeys.features_analytics_detailTitle.tr()
              : RideFormat.title(ride: record, locale: locale),
          leading: SaddleIconButton(
            variant: SaddleIconButtonVariant.plain,
            icon: Icons.arrow_back_ios_new_rounded,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => unawaited(context.router.maybePop()),
          ),
          actions: [
            if (record != null) ...[
              Semantics(
                identifier: 'ride_detail_star',
                child: SaddleIconButton(
                  key: const Key('ride_detail_star'),
                  variant: SaddleIconButtonVariant.plain,
                  semanticLabel: record.starred
                      ? LocaleKeys.features_analytics_unstar.tr()
                      : LocaleKeys.features_analytics_star.tr(),
                  icon: record.starred
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  iconColor: record.starred ? c.warning : null,
                  onPressed: () {
                    unawaited(Haptics.play(SaddleHaptic.light));
                    context.read<RideDetailBloc>().add(
                      const RideDetailStarToggled(),
                    );
                  },
                ),
              ),
              Semantics(
                identifier: 'ride_detail_rename',
                child: SaddleIconButton(
                  key: const Key('ride_detail_rename'),
                  variant: SaddleIconButtonVariant.plain,
                  semanticLabel: LocaleKeys.features_analytics_rename.tr(),
                  icon: Icons.edit_outlined,
                  onPressed: () => unawaited(_rename(context, state)),
                ),
              ),
              Semantics(
                identifier: 'ride_detail_delete',
                child: SaddleIconButton(
                  key: const Key('ride_detail_delete'),
                  variant: SaddleIconButtonVariant.plain,
                  semanticLabel: LocaleKeys.features_analytics_delete.tr(),
                  icon: Icons.delete_outline_rounded,
                  iconColor: c.danger,
                  onPressed: () => unawaited(_delete(context)),
                ),
              ),
            ],
          ],
          slivers: [
            SliverToBoxAdapter(
              child: Semantics(
                identifier: 'ride_detail_title',
                header: true,
                child: const SizedBox(key: Key('ride_detail_title')),
              ),
            ),
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: RideDetailBody(state: localized),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
