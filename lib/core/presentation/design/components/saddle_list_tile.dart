import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleListTile extends StatefulWidget {
  const SaddleListTile({
    required this.title,
    super.key,
    this.subtitle,
    this.icon,
    this.leading,
    this.tone = SaddleTone.accent,
    this.value,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.padding = SaddleSpacing.listTileInsets,
  });

  final String title;
  final String? subtitle;

  final IconData? icon;

  final Widget? leading;
  final SaddleTone tone;

  final String? value;

  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  State<SaddleListTile> createState() => _SaddleListTileState();
}

class _SaddleListTileState extends State<SaddleListTile> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final tappable = widget.onTap != null;

    Widget? leading = widget.leading;
    if (leading == null && widget.icon != null) {
      leading = DecoratedBox(
        decoration: ShapeDecoration(
          color: widget.tone.soft(c),
          shape: SaddleRadii.shape(SaddleRadii.sm),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Icon(widget.icon, size: 22, color: widget.tone.foreground(c)),
        ),
      );
    }

    Widget? trailing = widget.trailing;
    if (trailing == null && (widget.value != null || widget.showChevron)) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.value != null)
            Text(
              widget.value!,
              style: t.callout.copyWith(color: c.inkSecondary),
            ),
          if (widget.showChevron)
            Icon(Icons.chevron_right_rounded, size: 22, color: c.inkTertiary),
        ],
      );
    }

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: widget.padding,
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: SaddleSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    style: t.bodyStrong.copyWith(color: c.ink),
                  ),
                  if (widget.subtitle != null)
                    Text(
                      widget.subtitle!,
                      style: t.footnote.copyWith(color: c.inkSecondary),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: SaddleSpacing.md),
              trailing,
            ],
          ],
        ),
      ),
    );

    final tinted = AnimatedContainer(
      duration: _pressed || SaddleMotion.reduced(context)
          ? Duration.zero
          : SaddleMotion.quick,
      curve: SaddleMotion.standardCurve,
      decoration: ShapeDecoration(
        color: _pressed
            ? c.ink.withValues(alpha: 0.07)
            : c.ink.withValues(alpha: 0),
        shape: SaddleRadii.shape(SaddleRadii.md),
      ),
      child: row,
    );

    if (!tappable) {
      return tinted;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: Pressable(
        onTap: widget.onTap,
        pressedScale: 1,
        focusBorderRadius: SaddleRadii.mdAll,
        child: tinted,
      ),
    );
  }
}
