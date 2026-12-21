import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/ride_basemap_cubit.dart';
import '../../enums/ride_basemap.dart';
import 'ride_raster_layer.dart';
import 'ride_vector_layer.dart';

class RideTileLayer extends StatelessWidget {
  const RideTileLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final basemap = RideBasemap.of(brightness: Theme.of(context).brightness);
    return BlocBuilder<RideBasemapCubit, RideBasemapState>(
      builder: (context, state) => Stack(
        fit: StackFit.expand,
        children: [
          if (state.backup)
            RideRasterLayer(
              key: ValueKey(('ride_map_backup', basemap, state.revision)),
              basemap: basemap,
            ),
          if (state.source case final source?)
            RideVectorLayer(
              key: ValueKey(('ride_map_vector', basemap, state.revision)),
              basemap: basemap,
              source: source,
              onFailed: context.read<RideBasemapCubit>().tilesFailed,
            ),
        ],
      ),
    );
  }
}
