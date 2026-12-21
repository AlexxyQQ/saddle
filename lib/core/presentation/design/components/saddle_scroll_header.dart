import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/saddle_motion.dart';
import '../tokens/tokens.dart';

class SaddleLargeTitleScaffold extends StatefulWidget {
  const SaddleLargeTitleScaffold({
    required this.title,
    super.key,
    this.slivers = const [],
    this.children,
    this.actions = const [],
    this.leading,
    this.onRefresh,
    this.controller,
    this.bottomInset = 0,
    this.floatingActionButton,
  });

  static const double barHeight = 56;

  final String title;
  final List<Widget> slivers;

  final List<Widget>? children;

  final List<Widget> actions;
  final Widget? leading;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  final double bottomInset;
  final Widget? floatingActionButton;

  @override
  State<SaddleLargeTitleScaffold> createState() =>
      _SaddleLargeTitleScaffoldState();
}

class _SaddleLargeTitleScaffoldState extends State<SaddleLargeTitleScaffold> {
  ScrollController? _owned;
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  ScrollController get _controller =>
      widget.controller ?? (_owned ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(SaddleLargeTitleScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _owned)?.removeListener(_onScroll);
      _controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _owned?.dispose();
    _offset.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_controller.hasClients) {
      _offset.value = _controller.offset;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final t = SaddleType.of(context);
    final reduced = SaddleMotion.reduced(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final barTotal = topInset + SaddleLargeTitleScaffold.barHeight;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    final scroll = CustomScrollView(
      controller: _controller,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: ValueListenableBuilder<double>(
            valueListenable: _offset,
            builder: (context, offset, _) {
              final collapse = ((offset - 4) / 40).clamp(0.0, 1.0);
              final pull = reduced ? 0.0 : (-offset / 800).clamp(0.0, 0.12);
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  SaddleSpacing.screenGutter,
                  barTotal,
                  SaddleSpacing.screenGutter,
                  SaddleSpacing.lg,
                ),
                child: Opacity(
                  opacity: 1 - collapse,
                  child: Transform.scale(
                    scale: 1 + pull,
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: t.title1.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        ...widget.slivers,
        if (widget.children != null)
          SliverList(delegate: SliverChildListDelegate(widget.children!)),
        SliverToBoxAdapter(
          child: SizedBox(height: widget.bottomInset + bottomSafe),
        ),
      ],
    );

    final body = widget.onRefresh == null
        ? scroll
        : RefreshIndicator.adaptive(
            onRefresh: widget.onRefresh!,
            edgeOffset: barTotal,
            color: c.accent,
            backgroundColor: c.surfaceRaised,
            child: scroll,
          );

    final bar = ValueListenableBuilder<double>(
      valueListenable: _offset,
      builder: (context, offset, _) {
        final material = (offset / 12).clamp(0.0, 1.0);
        final titleT = ((offset - 20) / 32).clamp(0.0, 1.0);
        return SizedBox(
          height: barTotal,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (material > 0)
                IgnorePointer(
                  child: Opacity(
                    opacity: material,
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: m.blurThick,
                          sigmaY: m.blurThick,
                        ),
                        child: ColoredBox(color: c.glassFill),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  top: topInset,
                  left: SaddleSpacing.sm,
                  right: SaddleSpacing.sm,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: SaddleSpacing.minTouchTarget,
                      child: widget.leading,
                    ),
                    Expanded(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: titleT,
                          child: Transform.translate(
                            offset: Offset(0, reduced ? 0 : (1 - titleT) * 6),
                            child: Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.headline.copyWith(color: c.ink),
                            ),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: SaddleSpacing.minTouchTarget,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: widget.actions,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    return Scaffold(
      backgroundColor: c.canvas,
      floatingActionButton: widget.floatingActionButton,
      body: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(top: 0, left: 0, right: 0, child: bar),
        ],
      ),
    );
  }
}
