import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/message_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/social_counts.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/ride_assist/data/models/ride_event_model.dart';
import 'package:saddle/features/ride_assist/domain/entities/ride_notice.dart';

void main() {
  const maps = RideEventModel(
    type: RideEventModel.typeMaps,
    key: 'nav',
    title: '300 m',
    text: 'Mohan Khoper Rd',
    subText: '12 min · 4.5 km',
    maneuverIcon: 'maneuver_turn_sharp_left',
  );
  const ringing = RideEventModel(
    type: RideEventModel.typeCall,
    key: 'call',
    title: 'Mom',
    callType: 1,
  );
  const ongoing = RideEventModel(
    type: RideEventModel.typeCall,
    key: 'call',
    title: 'Mom',
    callType: 2,
  );

  test('a Maps event becomes a navigation notice', () {
    final notices = maps.toEntity();
    expect(notices, hasLength(1));
    final notice = notices.single as RideNavigationNotice;
    expect(notice.key, 'nav');
    expect(notice.step.maneuver, Maneuver.sharpLeft);
    expect(notice.step.distanceToTurnM, 300);
  });

  test('unparsable or keyless Maps events are dropped', () {
    expect(
      const RideEventModel(
        type: RideEventModel.typeMaps,
        key: 'nav',
        title: 'Location sharing',
      ).toEntity(),
      isEmpty,
    );
    expect(maps.copyWith(key: null).toEntity(), isEmpty);
  });

  test('a removed Maps notification', () {
    expect(
      const RideEventModel(
        type: RideEventModel.typeMapsRemoved,
        key: 'nav',
      ).toEntity(),
      [const RideNotice.navigationRemoved(key: 'nav')],
    );
  });

  test('call notifications', () {
    expect(ringing.toEntity(), [const RideNotice.incomingCall(caller: 'Mom')]);
    expect(ongoing.toEntity(), [const RideNotice.callActive(caller: 'Mom')]);
    expect(ringing.copyWith(title: null).toEntity(), isEmpty);
  });

  test('a removed call ends only when no calls are left', () {
    expect(
      const RideEventModel(type: RideEventModel.typeCallRemoved).toEntity(),
      [const RideNotice.callEnded()],
    );
    expect(
      const RideEventModel(
        type: RideEventModel.typeCallRemoved,
        callsLeft: true,
      ).toEntity(),
      isEmpty,
    );
  });

  test('phone states', () {
    expect(
      const RideEventModel(
        type: RideEventModel.typePhone,
        state: 'ringing',
        number: '123',
      ).toEntity(),
      [const RideNotice.phoneRinging(number: '123')],
    );
    expect(
      const RideEventModel(
        type: RideEventModel.typePhone,
        state: 'offhook',
      ).toEntity(),
      [const RideNotice.phoneOffhook()],
    );
    expect(
      const RideEventModel(
        type: RideEventModel.typePhone,
        state: 'idle',
      ).toEntity(),
      [const RideNotice.phoneIdle()],
    );
  });

  test('phone states carry the contact name and the call direction', () {
    expect(
      const RideEventModel(
        type: RideEventModel.typePhone,
        state: 'ringing',
        number: '123',
        name: 'Mom',
      ).toEntity(),
      [const RideNotice.phoneRinging(number: '123', name: 'Mom')],
    );
    expect(
      RideEventModel.fromJson(const {
        'type': 'phone',
        'state': 'offhook',
        'number': '123',
        'name': 'Mom',
        'outgoing': true,
      }).toEntity(),
      [
        const RideNotice.phoneOffhook(
          number: '123',
          name: 'Mom',
          outgoing: true,
        ),
      ],
    );
    expect(
      const RideEventModel(
        type: RideEventModel.typePhone,
        state: 'offhook',
        number: ' ',
        name: '',
      ).toEntity(),
      [const RideNotice.phoneOffhook()],
    );
  });

  test('unknown types are ignored', () {
    expect(const RideEventModel(type: 'other').toEntity(), isEmpty);
  });

  group('snapshot', () {
    test('an empty snapshot clears everything', () {
      expect(
        const RideEventModel(type: RideEventModel.typeSnapshot).toEntity(),
        const [
          RideNotice.navigationEnded(),
          RideNotice.callEnded(),
          RideNotice.phoneIdle(),
        ],
      );
    });

    test('replays the route, the ringing call and the phone state', () {
      final notices = const RideEventModel(
        type: RideEventModel.typeSnapshot,
        maps: [maps],
        calls: [ongoing, ringing],
        phone: RideEventModel(
          type: RideEventModel.typePhone,
          state: 'ringing',
          number: '123',
        ),
      ).toEntity();
      expect(notices, hasLength(3));
      expect(notices[0], isA<RideNavigationNotice>());
      expect(notices[1], const RideNotice.incomingCall(caller: 'Mom'));
      expect(notices[2], const RideNotice.phoneRinging(number: '123'));
    });

    test('an answered call replays as active', () {
      final notices = const RideEventModel(
        type: RideEventModel.typeSnapshot,
        calls: [ongoing],
      ).toEntity();
      expect(notices[1], const RideNotice.callActive(caller: 'Mom'));
    });

    test('a phone state without calls keeps the call state', () {
      final notices = const RideEventModel(
        type: RideEventModel.typeSnapshot,
        phone: RideEventModel(type: RideEventModel.typePhone, state: 'idle'),
      ).toEntity();
      expect(notices, const [
        RideNotice.navigationEnded(),
        RideNotice.phoneIdle(),
      ]);
    });
  });

  test('reads nested JSON', () {
    final model = RideEventModel.fromJson({
      'type': 'snapshot',
      'maps': [
        {'type': 'maps', 'key': 'a', 'title': '300 m', 'text': 'Turn left'},
      ],
      'calls': <Object>[],
      'phone': {'type': 'phone', 'state': 'offhook'},
    });
    expect(model.maps.single.key, 'a');
    expect(model.phone?.state, 'offhook');
  });

  test('counts and sms events convert to ride notices', () {
    expect(
      RideEventModel.fromJson(const {
        'type': 'counts',
        'whatsappMessages': 5,
        'whatsappChats': 2,
        'facebook': 1,
        'instagram': 3,
        'unreadSms': 4,
      }).toEntity(),
      const [
        RideNotice.messageCounts(
          counts: MessageCounts(
            social: SocialCounts(
              whatsappMessages: 5,
              whatsappChats: 2,
              facebook: 1,
              instagram: 3,
            ),
            unreadSms: 4,
          ),
        ),
      ],
    );
    expect(
      RideEventModel.fromJson(const {
        'type': 'sms',
        'sender': ' Mom ',
      }).toEntity(),
      const [RideNotice.smsReceived(sender: 'Mom')],
    );
    expect(
      RideEventModel.fromJson(const {'type': 'sms', 'sender': '  '}).toEntity(),
      isEmpty,
    );
  });

  test('snapshot replays message counts when present', () {
    final notices = RideEventModel.fromJson(const {
      'type': 'snapshot',
      'counts': {
        'type': 'counts',
        'whatsappMessages': 2,
        'whatsappChats': 1,
        'unreadSms': 1,
      },
    }).toEntity();
    expect(
      notices.last,
      const RideNotice.messageCounts(
        counts: MessageCounts(
          social: SocialCounts(whatsappMessages: 2, whatsappChats: 1),
          unreadSms: 1,
        ),
      ),
    );
  });
}
