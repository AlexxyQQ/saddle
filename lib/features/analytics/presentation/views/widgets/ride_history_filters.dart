import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/ride_period.dart';
import '../../../domain/enums/ride_sort.dart';
import '../../../domain/params/ride_filter.dart';
import '../../bloc/ride_history_bloc.dart';
import '../../enums/ride_period_content.dart';
import '../../enums/ride_sort_content.dart';

class RideHistoryFilters extends StatefulWidget {
  const RideHistoryFilters({super.key});

  @override
  State<RideHistoryFilters> createState() => _RideHistoryFiltersState();
}

class _RideHistoryFiltersState extends State<RideHistoryFilters> {
  late RideFilter _filter = context.read<RideHistoryBloc>().state.query;
  late final TextEditingController _search = TextEditingController(
    text: _filter.query,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _change(RideFilter next) {
    if (next.query == _filter.query) {
      unawaited(Haptics.play(SaddleHaptic.selection));
    }
    setState(() => _filter = next);
    context.read<RideHistoryBloc>().add(PagedListQueryChanged(next));
  }

  void _clear() {
    _search.clear();
    _change(const RideFilter());
  }

  @override
  Widget build(BuildContext context) {
    final colors = SaddleColors.of(context);
    final type = SaddleType.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaddleSpacing.screenGutter,
        0,
        SaddleSpacing.screenGutter,
        SaddleSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.md,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  LocaleKeys.features_analytics_filters.tr(),
                  style: type.title2.copyWith(color: colors.ink),
                ),
              ),
              if (_filter != const RideFilter())
                Semantics(
                  identifier: 'ride_filters_clear',
                  child: SaddleButton(
                    key: const Key('ride_filters_clear'),
                    variant: SaddleButtonVariant.ghost,
                    label: LocaleKeys.features_analytics_clearFilters.tr(),
                    onPressed: _clear,
                  ),
                ),
            ],
          ),
          Semantics(
            identifier: 'ride_filters_search',
            child: TextField(
              key: const Key('ride_filters_search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                labelText: LocaleKeys.common_words_search.tr(),
              ),
              onChanged: (text) => _change(_filter.copyWith(query: text)),
            ),
          ),
          SaddleSegmentedControl<RidePeriod>(
            keyPrefix: 'ride_filters_period',
            segments: [
              for (final period in RidePeriod.values)
                SaddleSegment(value: period, label: period.label),
            ],
            selected: _filter.period,
            onChanged: (period) => _change(_filter.copyWith(period: period)),
          ),
          Semantics(
            identifier: 'ride_filters_starred',
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SaddleChip(
                key: const Key('ride_filters_starred'),
                icon: Icons.star_outline_rounded,
                label: LocaleKeys.features_analytics_starredOnly.tr(),
                selected: _filter.starred,
                onSelected: (value) =>
                    _change(_filter.copyWith(starred: value)),
              ),
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              LocaleKeys.features_analytics_sort.tr(),
              style: type.headline.copyWith(color: colors.ink),
            ),
          ),
          Wrap(
            spacing: SaddleSpacing.sm,
            runSpacing: SaddleSpacing.sm,
            children: [
              for (final sort in RideSort.values)
                Semantics(
                  identifier: 'ride_filters_sort_${sort.name}',
                  child: SaddleChip(
                    key: Key('ride_filters_sort_${sort.name}'),
                    label: sort.label,
                    selected: _filter.sort == sort,
                    onSelected: (_) => _change(_filter.copyWith(sort: sort)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
