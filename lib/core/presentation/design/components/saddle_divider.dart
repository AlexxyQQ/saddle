import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

class SaddleDivider extends StatelessWidget {
  const SaddleDivider({super.key, this.inset = 0, this.endInset = 0});

  final double inset;
  final double endInset;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: EdgeInsetsDirectional.only(start: inset, end: endInset),
      child: SizedBox(
        height: 1,
        width: double.infinity,
        child: ColoredBox(color: SaddleColors.of(context).stroke),
      ),
    ),
  );
}
