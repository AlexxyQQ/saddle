enum DisplayToken {
  rider('rider'),
  caller('caller'),
  time('time'),
  date('date'),
  battery('battery'),
  temp('temp'),
  weather('weather'),
  aqi('aqi'),
  place('place'),
  song('song'),
  artist('artist'),
  speed('speed'),
  odo('odo'),
  trip('trip'),
  range('range'),
  fuel('fuel'),
  mileage('mileage'),
  whatsapp('whatsapp'),
  missed('missed');

  const DisplayToken(this.key);

  final String key;
}
