import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import 'dashboard_numeral.dart';

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    required this.label,
    required this.value,
    this.highlight = false,
    this.prominent = false,
    this.icon,
    this.detail = '',
    this.action,
    this.number,
    this.format,
    this.onTap,
    super.key,
  });

  factory DashboardCard.metric({
    required String label,
    required String text,
    required int? live,
    required String Function(int value) format,
    bool highlight = false,
    String detail = '',
    Widget? action,
  }) => DashboardCard(
    label: label,
    value: text,
    highlight: highlight,
    detail: detail,
    action: action,
    number: live?.toDouble(),
    format: (value) => format(value.round()),
  );

  final String label, value, detail;
  final bool highlight;

  final bool prominent;
  final IconData? icon;
  final Widget? action;

  final double? number;
  final String Function(double value)? format;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final tone = highlight ? SaddleTone.accent : SaddleTone.neutral;
    final live = number;
    final formatter = format;

    if (icon == null) {
      return SaddleCard(
        tone: tone,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            live != null && formatter != null
                ? SaddleMetricTile(
                    label: label,
                    value: live,
                    format: formatter,
                    size: SaddleMetricSize.compact,
                  )
                : SaddleMetricTile(
                    label: label,
                    valueText: value,
                    size: SaddleMetricSize.compact,
                  ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: SaddleSpacing.xs),
              Text(detail, style: t.caption.copyWith(color: c.inkSecondary)),
            ],
            if (action != null) ...[
              const SizedBox(height: SaddleSpacing.sm),
              action!,
            ],
          ],
        ),
      );
    }

    final badge = prominent ? 56.0 : 40.0;
    final numeralStyle = (prominent ? t.display : t.numericLarge).copyWith(
      fontFamily: t.numericLarge.fontFamily,
      fontSize: prominent ? 40 : 24,
      height: 1.1,
      color: tone == SaddleTone.accent ? c.accent : c.ink,
    );
    return SaddleCard(
      tone: tone,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: c.accentSoft,
                  shape: SaddleRadii.shape(SaddleRadii.md),
                ),
                child: SizedBox.square(
                  dimension: badge,
                  child: Icon(icon, size: prominent ? 30 : 22, color: c.accent),
                ),
              ),
              const SizedBox(width: SaddleSpacing.md),
              if (value.isNotEmpty)
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: DashboardNumeral(
                        value: value,
                        number: live,
                        format: formatter,
                        style: numeralStyle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SaddleSpacing.md),
          Text(
            label,
            style: (prominent ? t.title2 : t.bodyStrong).copyWith(color: c.ink),
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: SaddleSpacing.xxs),
            Text(detail, style: t.footnote.copyWith(color: c.inkSecondary)),
          ],
          if (action != null) ...[
            const SizedBox(height: SaddleSpacing.sm),
            action!,
          ],
        ],
      ),
    );
  }
}
