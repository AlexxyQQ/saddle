import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../bloc/navigation_bloc.dart';
import '../../enums/navigation_stage.dart';
import '../widgets/widgets_exports.dart';

class NavigationScreen extends StatelessWidget {
  const NavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        final stage = state.stage;
        final inner =
            stage == NavigationStage.pick || stage == NavigationStage.preview;
        return PopScope(
          canPop: !inner,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              context.read<NavigationBloc>().add(
                const NavigationSearchRequested(),
              );
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(LocaleKeys.features_navigation_title.tr()),
              leading: Semantics(
                identifier: 'navigation_back',
                child: BackButton(
                  key: const Key('navigation_back'),
                  onPressed: () => inner
                      ? context.read<NavigationBloc>().add(
                          const NavigationSearchRequested(),
                        )
                      : context.router.maybePop(),
                ),
              ),
            ),
            body: AppContent(
              maxWidth: stage.showsMap ? double.infinity : 720,
              child: stage.showsMap
                  ? NavigationMapStage(
                      state: state,
                      onLongPress: (point) => context
                          .read<NavigationBloc>()
                          .add(NavigationPinDropped(point)),
                    )
                  : const NavigationSearchBody(),
            ),
          ),
        );
      },
    );
  }
}
