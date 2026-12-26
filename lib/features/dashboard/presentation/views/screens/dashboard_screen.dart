import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_bloc.dart';
import '../../enums/dashboard_status_content.dart';
import '../widgets/widgets_exports.dart';

@RoutePage(name: 'DashboardHomeRoute')
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const double _maxWidth = 460;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final locale = Localizations.localeOf(context).toString();
    final slots = DashboardSlots.maybeOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom + SaddleSpacing.xxl;
    return Scaffold(
      backgroundColor: c.canvas,
      body: DisplayFeatureSubScreen(
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: BlocBuilder<DashboardBloc, DashboardState>(
                builder: (context, current) {
                  final state = current.copyWith(locale: locale);
                  return LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        SaddleSpacing.screenGutter,
                        SaddleSpacing.sm,
                        SaddleSpacing.screenGutter,
                        bottom,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (box.maxHeight - SaddleSpacing.sm - bottom)
                              .clamp(0, double.infinity),
                        ),
                        child: _body(context, state, slots),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    DashboardState state,
    DashboardSlots? slots,
  ) {
    final sections = EntranceStagger.wrap(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.sm,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DashboardControls(state: state, pill: true),
            ),
            DashboardHeader(state: state),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DashboardHero(
              connected: state.status.connected,
              speedKmh: state.telemetry?.speedKmh,
            ),
            DashboardRange(state: state),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.md,
          children: [
            AnimatedSize(
              duration: SaddleMotion.duration(context, SaddleMotion.standard),
              curve: SaddleMotion.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: state.loading
                  ? const ClipRRect(
                      borderRadius: SaddleRadii.pillAll,
                      child: LinearProgressIndicator(minHeight: 3),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            SaddleAsyncSwitcher(
              stateKey: state.errorText != null,
              child: switch (state.errorText) {
                final message? => DashboardErrorBanner(message: message),
                null => const SizedBox(width: double.infinity),
              },
            ),
            ?slots?.notice,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?slots?.missedRide,
                ?slots?.navigation,
                const DashboardNavigationCard(),
              ],
            ),
            const DashboardWeatherCard(),
            DashboardCards(state: state, care: slots?.care),
            ?slots?.vehicleStatus,
            DashboardControls(state: state, pill: false),
          ],
        ),
      ],
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: sections,
    );
  }
}
