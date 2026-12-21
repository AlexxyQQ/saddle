import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:saddle/features/care/domain/entities/service_entry.dart';
import 'package:saddle/features/care/domain/enums/service_due_by.dart';
import 'package:saddle/features/care/domain/enums/service_kind.dart';
import 'package:saddle/features/care/domain/enums/service_status.dart';
import 'package:saddle/features/care/presentation/formatters/service_guide_format.dart';

import '../../../../../widget/helpers/test_app.dart';

void main() {
  const locale = 'en_GB';
  const upcoming = ServiceEntry(
    kind: ServiceKind.free,
    sequence: 2,
    status: ServiceStatus.upcoming,
    work: [],
    dueKm: 4005,
    kmLeft: 1200,
    daysLeft: 20,
    dueBy: ServiceDueBy.date,
  );

  setUpAll(() async {
    loadTestTranslations();
    await initializeDateFormatting(locale);
  });

  test('titles distinguish free, periodic and last services', () {
    expect(ServiceGuideFormat.title(entry: upcoming), 'Free service 2');
    expect(
      ServiceGuideFormat.title(
        entry: upcoming.copyWith(kind: ServiceKind.periodic, sequence: 4),
      ),
      'Service 4',
    );
    expect(
      ServiceGuideFormat.title(
        entry: upcoming.copyWith(
          kind: ServiceKind.periodic,
          status: ServiceStatus.done,
        ),
      ),
      'Last service',
    );
  });

  test('the main measure follows whichever comes first', () {
    expect(ServiceGuideFormat.mainValue(entry: upcoming), 20);
    expect(ServiceGuideFormat.caption(entry: upcoming), 'days left');
    final byKm = upcoming.copyWith(dueBy: ServiceDueBy.km);
    expect(ServiceGuideFormat.mainValue(entry: byKm), 1200);
    expect(ServiceGuideFormat.caption(entry: byKm), 'km left');
    final over = upcoming.copyWith(dueBy: null, kmLeft: -50, daysLeft: null);
    expect(ServiceGuideFormat.mainValue(entry: over), -50);
    expect(ServiceGuideFormat.caption(entry: over), 'km overdue');
    final overDays = upcoming.copyWith(dueBy: ServiceDueBy.date, daysLeft: -3);
    expect(ServiceGuideFormat.caption(entry: overDays), 'days overdue');
  });

  test('nothing is measured without km or date', () {
    const bare = ServiceEntry(
      kind: ServiceKind.periodic,
      sequence: 4,
      status: ServiceStatus.upcoming,
      work: [],
    );
    expect(ServiceGuideFormat.mainMeasure(entry: bare), isNull);
    expect(ServiceGuideFormat.caption(entry: bare), isNull);
    expect(ServiceGuideFormat.subtitle(entry: bare, locale: locale), '');
  });

  test('left text joins km and days', () {
    expect(
      ServiceGuideFormat.leftText(entry: upcoming, locale: locale),
      '1,200 km left · 20 days left',
    );
    expect(
      ServiceGuideFormat.leftText(
        entry: upcoming.copyWith(kmLeft: -10, daysLeft: -2),
        locale: locale,
      ),
      '10 km overdue · 2 days overdue',
    );
  });

  test('due and done text read the km and the date', () {
    final dated = upcoming.copyWith(dueDate: DateTime(2027, 2, 12));
    expect(
      ServiceGuideFormat.dueText(entry: dated, locale: locale),
      'At 4,005 km · By 12 Feb 2027',
    );
    final done = upcoming.copyWith(
      status: ServiceStatus.done,
      doneOdometerKm: 4100,
      doneDate: DateTime(2026, 5, 9),
    );
    expect(
      ServiceGuideFormat.subtitle(entry: done, locale: locale),
      'Done at 4,100 km · Done 9 May 2026',
    );
    expect(
      ServiceGuideFormat.subtitle(entry: upcoming, locale: locale),
      '1,200 km left · 20 days left',
    );
  });

  test('a done entry without details has no text', () {
    final done = upcoming.copyWith(status: ServiceStatus.done);
    expect(ServiceGuideFormat.doneText(entry: done, locale: locale), isNull);
  });
}
