import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

class PressGestureRecognizer extends PrimaryPointerGestureRecognizer {
  PressGestureRecognizer({super.debugOwner})
    : super(preAcceptSlopTolerance: null, postAcceptSlopTolerance: null);

  VoidCallback? onUp;
  VoidCallback? onCancel;

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerUpEvent) {
      resolve(GestureDisposition.accepted);
      invokeCallback<void>('onUp', () => onUp?.call());
    } else if (event is PointerCancelEvent) {
      resolve(GestureDisposition.rejected);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    if (state == GestureRecognizerState.defunct) {
      invokeCallback<void>('onCancel', () => onCancel?.call());
    }
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  String get debugDescription => 'press';
}
