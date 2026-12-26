enum EmergencyService {
  police('100'),
  ambulance('102'),
  trafficPolice('103');

  const EmergencyService(this.number);

  final String number;
}
