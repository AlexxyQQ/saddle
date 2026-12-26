import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_alert_settings.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_alert_texts.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_countdown.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_position.dart';
import 'package:saddle/features/crash_alert/domain/entities/emergency_contact.dart';
import 'package:saddle/features/crash_alert/domain/enums/sms_delivery_status.dart';
import 'package:saddle/features/crash_alert/domain/helpers/contact_number.dart';
import 'package:saddle/features/crash_alert/domain/helpers/crash_map_link.dart';
import 'package:saddle/features/crash_alert/domain/helpers/crash_speed_picker.dart';

void main() {
  group('ContactNumber', () {
    test('keeps digits and a leading plus', () {
      expect(
        ContactNumber.normalise(raw: ' +977 98-4123 4567 '),
        '+9779841234567',
      );
      expect(ContactNumber.normalise(raw: '(984) 123-4567'), '9841234567');
    });

    test('rejects letters, short and long numbers', () {
      expect(ContactNumber.normalise(raw: 'call me'), isNull);
      expect(ContactNumber.normalise(raw: '12345'), isNull);
      expect(ContactNumber.normalise(raw: '1' * 16), isNull);
      expect(ContactNumber.normalise(raw: '9841234567x'), isNull);
    });
  });

  group('CrashMapLink', () {
    const position = CrashPosition(
      latitude: 27.7172,
      longitude: 85.324,
      atMs: 0,
    );

    test('builds Google Maps and OpenStreetMap links', () {
      expect(
        CrashMapLink.google(position: position),
        'https://maps.google.com/?q=27.71720,85.32400',
      );
      expect(
        CrashMapLink.openStreetMap(position: position),
        'https://www.openstreetmap.org/?mlat=27.71720&mlon=85.32400'
        '#map=17/27.71720/85.32400',
      );
    });

    test('both puts each link on its own line', () {
      expect(CrashMapLink.both(position: position).split('\n'), hasLength(2));
    });
  });

  group('CrashSpeedPicker', () {
    ({double kmh, int atMs})? pick({
      double? link,
      int? linkAt,
      double? gps,
      int? gpsAt,
      int now = 10000,
    }) => CrashSpeedPicker.pick(
      linkKmh: link,
      linkAtMs: linkAt,
      gpsKmh: gps,
      gpsAtMs: gpsAt,
      nowMs: now,
    );

    test('prefers a fresh link speed', () {
      expect(pick(link: 30, linkAt: 9500, gps: 28, gpsAt: 9900)?.kmh, 30);
    });

    test('falls back to GPS when the link speed is old or missing', () {
      expect(pick(link: 30, linkAt: 1000, gps: 28, gpsAt: 9900)?.kmh, 28);
      expect(pick(gps: 28, gpsAt: 9900)?.kmh, 28);
    });

    test('returns nothing when both are stale', () {
      expect(pick(link: 30, linkAt: 1000, gps: 28, gpsAt: 2000), isNull);
    });
  });

  group('CrashCountdown', () {
    const countdown = CrashCountdown(startedAtMs: 1000, deadlineMs: 61000);

    test('counts seconds up to the full length', () {
      expect(countdown.remainingSeconds(nowMs: 1000), 60);
      expect(countdown.remainingSeconds(nowMs: 31000), 30);
      expect(countdown.remainingSeconds(nowMs: 60001), 1);
      expect(countdown.remainingSeconds(nowMs: 90000), 0);
    });

    test('reports the fraction left and expiry', () {
      expect(countdown.fractionLeft(nowMs: 31000), closeTo(0.5, 0.001));
      expect(countdown.hasExpired(nowMs: 60999), isFalse);
      expect(countdown.hasExpired(nowMs: 61000), isTrue);
    });
  });

  group('CrashAlertSettings', () {
    test('allows at most five contacts', () {
      final full = CrashAlertSettings(
        contacts: [
          for (var i = 0; i < CrashAlertSettings.maxContacts; i++)
            EmergencyContact(id: '$i', name: 'n$i', number: '98412345$i'),
        ],
      );

      expect(CrashAlertSettings.maxContacts, 5);
      expect(full.canAddContact, isFalse);
      expect(const CrashAlertSettings().canAddContact, isTrue);
    });
  });

  group('CrashAlertTexts', () {
    const texts = CrashAlertTexts(
      title: 't',
      body: 'b',
      okLabel: 'o',
      endBody: 'e',
      smsTemplate: 'Crash: ${CrashAlertTexts.linkToken}',
      noPositionText: 'unknown',
    );

    test('puts the links or the fallback into the message', () {
      expect(texts.smsBody(mapLinks: 'LINKS'), 'Crash: LINKS');
      expect(texts.smsBody(mapLinks: null), 'Crash: unknown');
    });
  });

  group('SmsDeliveryStatus.parse', () {
    test('maps native result codes', () {
      expect(SmsDeliveryStatus.parse(code: 'sent'), SmsDeliveryStatus.sent);
      expect(
        SmsDeliveryStatus.parse(code: 'no_permission'),
        SmsDeliveryStatus.permissionDenied,
      );
      expect(SmsDeliveryStatus.parse(code: 'no_sim'), SmsDeliveryStatus.noSim);
      expect(
        SmsDeliveryStatus.parse(code: 'radio_off'),
        SmsDeliveryStatus.noService,
      );
      expect(SmsDeliveryStatus.parse(code: null), SmsDeliveryStatus.failed);
    });
  });
}
