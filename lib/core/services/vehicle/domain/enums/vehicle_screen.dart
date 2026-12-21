enum VehicleScreen {
  home(id: 0x00),
  weather(id: 0x78);

  const VehicleScreen({required this.id});

  final int id;
}
