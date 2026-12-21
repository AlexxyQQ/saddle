import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/display_template.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_token.dart';

void main() {
  const values = {
    DisplayToken.rider: 'Ayaan',
    DisplayToken.battery: '85',
    DisplayToken.time: '9 45 PM',
    DisplayToken.caller: null,
    DisplayToken.temp: '27C',
  };

  String render(String template, [Map<DisplayToken, String?> map = values]) =>
      DisplayTemplate.render(template: template, values: map);

  test('plain text passes through', () {
    expect(render('Ride safe'), 'Ride safe');
    expect(DisplayTemplate.isDynamic(template: 'Ride safe'), isFalse);
  });

  test('tokens are filled', () {
    expect(render('Batt {battery} {time}'), 'Batt 85 9 45 PM');
    expect(DisplayTemplate.isDynamic(template: 'Batt {battery}'), isTrue);
  });

  test('fallback picks the first value', () {
    expect(render('{caller|rider}'), 'Ayaan');
    expect(
      render('{caller|rider}', {...values, DisplayToken.caller: 'Mom'}),
      'Mom',
    );
  });

  test('empty tokens collapse spaces', () {
    expect(render('Hi {song} {temp}'), 'Hi 27C');
    expect(render('{caller}'), '');
  });

  test('unknown tokens render empty', () {
    expect(render('x {nope}'), 'x');
  });
}
