enum VehicleCallState {
  ringing(0),
  accepted(1),
  disconnected(2),
  ended(5),
  idle(0xFF);

  const VehicleCallState(this.code);

  final int code;
}
