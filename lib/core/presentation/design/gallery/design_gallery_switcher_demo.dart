// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';

import '../components/components_feedback.dart';

class DesignGallerySwitcherDemo extends StatefulWidget {
  const DesignGallerySwitcherDemo({super.key});

  @override
  State<DesignGallerySwitcherDemo> createState() =>
      _DesignGallerySwitcherDemoState();
}

class _DesignGallerySwitcherDemoState extends State<DesignGallerySwitcherDemo> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final child = switch (_step) {
      0 => const SaddleSkeletonList(itemCount: 2, padding: EdgeInsets.zero),
      1 => const SaddleStateView.empty(title: 'Nothing here'),
      _ => const SaddleStateView.error(title: 'Failed'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SaddleAsyncSwitcher(stateKey: _step, child: child),
        TextButton(
          onPressed: () => setState(() => _step = (_step + 1) % 3),
          child: const Text('Next state'),
        ),
      ],
    );
  }
}
