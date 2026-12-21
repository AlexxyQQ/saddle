import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

Color saddleSkeletonBase(SaddleColors c) =>
    Color.alphaBlend(c.stroke, c.surface);

Color saddleSkeletonHighlight(SaddleColors c) =>
    Color.alphaBlend(c.strokeStrong, c.surface);
