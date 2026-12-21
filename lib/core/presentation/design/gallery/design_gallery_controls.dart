// ignore_for_file: prefer_const_constructors, avoid_redundant_argument_values, avoid_hardcoded_strings_in_widgets
import 'package:flutter/material.dart';

import '../components/components_controls.dart';
import '../tokens/tokens.dart';
import 'enums/gallery_period.dart';

class DesignGalleryControls extends StatefulWidget {
  const DesignGalleryControls({super.key});

  @override
  State<DesignGalleryControls> createState() => _DesignGalleryControlsState();
}

class _DesignGalleryControlsState extends State<DesignGalleryControls> {
  GalleryPeriod _period = GalleryPeriod.week;
  bool _switch = true;
  bool _chip = true;
  double _speed = 72;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: SaddleSpacing.screenInsets,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SaddleSection(
          title: 'Buttons',
          overline: 'Controls',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final v in SaddleButtonVariant.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: SaddleSpacing.sm),
                  child: SaddleButton(
                    label: v.name,
                    variant: v,
                    icon: Icons.bolt_rounded,
                    onPressed: () {},
                  ),
                ),
              SaddleButton(
                label: 'Compact',
                size: SaddleButtonSize.compact,
                onPressed: () {},
              ),
              SizedBox(height: SaddleSpacing.sm),
              SaddleButton(label: 'Disabled', onPressed: null),
              SizedBox(height: SaddleSpacing.sm),
              SaddleButton(label: 'Loading', loading: true, onPressed: () {}),
              SizedBox(height: SaddleSpacing.sm),
              SaddleButton(label: 'Expanded', expand: true, onPressed: () {}),
            ],
          ),
        ),
        SaddleSection(
          title: 'Icon buttons',
          child: Row(
            children: [
              for (final v in SaddleIconButtonVariant.values)
                SaddleIconButton(
                  icon: Icons.settings_rounded,
                  variant: v,
                  semanticLabel: v.name,
                  onPressed: () {},
                ),
              SaddleIconButton(
                icon: Icons.close_rounded,
                round: false,
                semanticLabel: 'squircle',
                onPressed: () {},
              ),
              SaddleIconButton(
                icon: Icons.close_rounded,
                semanticLabel: 'disabled',
                onPressed: null,
              ),
            ],
          ),
        ),
        SaddleSection(
          title: 'Cards',
          child: Column(
            children: [
              for (final tone in SaddleTone.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: SaddleSpacing.sm),
                  child: SaddleCard(
                    tone: tone,
                    child: Text('Card ${tone.name}'),
                  ),
                ),
              SaddleCard(onTap: () {}, child: Text('Tappable card')),
              SizedBox(height: SaddleSpacing.sm),
              SaddleCard.glass(child: Text('Glass card')),
            ],
          ),
        ),
        SaddleSection(
          title: 'List tiles',
          actionLabel: 'See all',
          onAction: () {},
          child: SaddleCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SaddleListTile(
                  icon: Icons.build_rounded,
                  title: 'Chain lube',
                  subtitle: 'Due in 120 km',
                  tone: SaddleTone.warning,
                  showChevron: true,
                  onTap: () {},
                ),
                SaddleDivider(inset: 68),
                SaddleListTile(
                  icon: Icons.local_gas_station_rounded,
                  title: 'Fuel',
                  value: '12.4 L',
                  tone: SaddleTone.success,
                  onTap: () {},
                ),
                SaddleDivider(inset: 68),
                SaddleListTile(
                  icon: Icons.notifications_rounded,
                  title: 'Alerts',
                  subtitle: 'Notify when service is due',
                  trailing: SaddleSwitch(
                    value: _switch,
                    semanticLabel: 'Alerts',
                    onChanged: (v) => setState(() => _switch = v),
                  ),
                ),
              ],
            ),
          ),
        ),
        SaddleSection(
          title: 'Metrics',
          child: Column(
            children: [
              SaddleCard(
                child: SaddleMetricTile(
                  label: 'Speed',
                  value: _speed,
                  unit: 'km/h',
                  size: SaddleMetricSize.hero,
                  delta: '+4',
                  trend: SaddleMetricTrend.up,
                ),
              ),
              SizedBox(height: SaddleSpacing.sm),
              SaddleButton(
                label: 'Randomise speed',
                variant: SaddleButtonVariant.tonal,
                size: SaddleButtonSize.compact,
                onPressed: () => setState(() => _speed = (_speed + 37) % 140),
              ),
              SizedBox(height: SaddleSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: SaddleCard(
                      child: SaddleMetricTile(
                        label: 'Distance',
                        value: 128.4,
                        format: (v) => v.toStringAsFixed(1),
                        unit: 'km',
                        icon: Icons.route_rounded,
                        delta: '-3%',
                        trend: SaddleMetricTrend.down,
                      ),
                    ),
                  ),
                  SizedBox(width: SaddleSpacing.sm),
                  Expanded(
                    child: SaddleCard(
                      child: SaddleMetricTile(
                        label: 'Avg',
                        valueText: '--',
                        size: SaddleMetricSize.compact,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SaddleSection(
          title: 'Segmented control',
          child: SaddleSegmentedControl<GalleryPeriod>(
            keyPrefix: 'gallery_period',
            selected: _period,
            onChanged: (v) => setState(() => _period = v),
            segments: [
              for (final p in GalleryPeriod.values)
                SaddleSegment(value: p, label: p.name),
            ],
          ),
        ),
        SaddleSection(
          title: 'Chips and switch',
          child: Wrap(
            spacing: SaddleSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SaddleChip(
                label: 'Fuel',
                icon: Icons.local_gas_station_rounded,
                selected: _chip,
                onSelected: (v) => setState(() => _chip = v),
              ),
              SaddleChip(label: 'Service', selected: false, onSelected: (_) {}),
              SaddleChip(label: 'Disabled', selected: false, onSelected: null),
              SaddleSwitch(
                value: _switch,
                onChanged: (v) => setState(() => _switch = v),
              ),
              SaddleSwitch(value: true, onChanged: null),
            ],
          ),
        ),
        SaddleSection(
          title: 'Progress',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SaddleProgressRing(value: 0.72, child: Text('72')),
                  SaddleProgressRing(value: 0.4, tone: SaddleTone.warning),
                  SaddleProgressRing(value: 0.95, tone: SaddleTone.danger),
                  SaddleProgressRing(value: 1, tone: SaddleTone.success),
                ],
              ),
              SizedBox(height: SaddleSpacing.lg),
              SaddleProgressBar(value: 0.65),
              SizedBox(height: SaddleSpacing.md),
              SaddleProgressBar(value: 0.3, tone: SaddleTone.warning),
            ],
          ),
        ),
      ],
    ),
  );
}
