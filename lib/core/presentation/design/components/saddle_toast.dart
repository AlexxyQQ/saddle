import 'dart:collection';

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'saddle_toast_request.dart';
import 'saddle_toast_view.dart';

abstract final class SaddleToast {
  static final Queue<SaddleToastRequest> _queue = Queue<SaddleToastRequest>();
  static final ValueNotifier<OverlayEntry?> _current =
      ValueNotifier<OverlayEntry?>(null);

  static void show(
    BuildContext context, {
    required String message,
    SaddleTone tone = SaddleTone.neutral,
    IconData? icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    _queue.add(
      SaddleToastRequest(
        overlay: overlay,
        message: message,
        tone: tone,
        icon: icon,
        duration: duration,
      ),
    );
    if (_current.value == null) {
      _showNext();
    }
  }

  @visibleForTesting
  static void reset() {
    _queue.clear();
    _current.value?.remove();
    _current.value = null;
  }

  static void _showNext() {
    while (_queue.isNotEmpty) {
      final request = _queue.removeFirst();
      if (!request.overlay.mounted) {
        continue;
      }
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (context) => SaddleToastView(
          request: request,
          onDismissed: () {
            entry.remove();
            if (identical(_current.value, entry)) {
              _current.value = null;
            }
            _showNext();
          },
        ),
      );
      _current.value = entry;
      request.overlay.insert(entry);
      return;
    }
  }
}
