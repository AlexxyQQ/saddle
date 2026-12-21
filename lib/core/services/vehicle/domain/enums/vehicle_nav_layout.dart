enum VehicleNavLayout {
  standard,
  smartXonnect,
  apache,
  ronin;

  Duration get resend => this == VehicleNavLayout.standard
      ? const Duration(milliseconds: 2000)
      : const Duration(milliseconds: 2200);

  Duration get frameGap => this == VehicleNavLayout.standard
      ? const Duration(milliseconds: 400)
      : const Duration(milliseconds: 100);
}
