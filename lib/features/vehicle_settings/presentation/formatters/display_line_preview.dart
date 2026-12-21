import '../../../../core/services/vehicle/domain/display_template.dart';
import '../../../../core/services/vehicle/domain/enums/display_token.dart';

abstract final class DisplayLinePreview {
  static const int clusterMax = 17;

  static const Map<DisplayToken, String> samples = {
    DisplayToken.rider: 'RIDER',
    DisplayToken.caller: 'ALEX',
    DisplayToken.time: '9 41 AM',
    DisplayToken.date: '5 DEC',
    DisplayToken.battery: '80',
    DisplayToken.temp: '24C',
    DisplayToken.weather: 'CLEAR',
    DisplayToken.aqi: '42',
    DisplayToken.place: 'HOME',
    DisplayToken.song: 'SONG',
    DisplayToken.artist: 'ARTIST',
    DisplayToken.speed: '54',
    DisplayToken.odo: '12450',
    DisplayToken.trip: '36',
    DisplayToken.range: '142',
    DisplayToken.fuel: '4',
    DisplayToken.mileage: '42',
    DisplayToken.whatsapp: '2',
    DisplayToken.missed: '1',
  };

  static final RegExp _notShown = RegExp('[^A-Za-z0-9 ]');

  static String render({required String template}) => DisplayTemplate.render(
    template: template,
    values: samples,
  ).replaceAll(_notShown, 'X');

  static bool overflows({required String rendered}) =>
      rendered.length > clusterMax;

  static String shown({required String rendered}) =>
      (overflows(rendered: rendered)
              ? rendered.substring(0, clusterMax)
              : rendered)
          .trim();
}
