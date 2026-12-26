import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/guidance_snapshot.dart';

part 'navigation_card_state.freezed.dart';

@freezed
abstract class NavigationCardState with _$NavigationCardState {
  const factory NavigationCardState({
    @Default(GuidanceSnapshot()) GuidanceSnapshot guidance,
  }) = _NavigationCardState;
}
