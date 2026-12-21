import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_pin.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_display_info.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/vehicle_settings_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/vehicle_settings_status.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/widgets/vehicle_text_fields.dart';

import '../../helpers/test_app.dart';

class _Bloc extends MockBloc<VehicleSettingsEvent, VehicleSettingsState>
    implements VehicleSettingsBloc {}

void main() {
  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(const VehicleSettingsStarted());
  });

  late _Bloc bloc;

  setUp(() => bloc = _Bloc());

  VehicleSettingsState stateOf({
    String lineOne = '',
    String lineTwo = '',
    VehicleModel model = VehicleModel.ntorqU812,
  }) => VehicleSettingsState(
    status: VehicleSettingsStatus.ready,
    settings: VehicleSettings(
      vehicleName: 'LCD',
      lineOne: lineOne,
      lineTwo: lineTwo,
    ),
    info: VehicleDisplayInfo(model: model, connected: true),
  );

  Future<void> pump(WidgetTester tester, VehicleSettingsState state) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      bloc,
      const Stream<VehicleSettingsState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<VehicleSettingsBloc>.value(
          value: bloc,
          child: Scaffold(
            body: SingleChildScrollView(child: VehicleTextFields(state: state)),
          ),
        ),
      ),
    );
  }

  String textOf(WidgetTester tester, String id) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key(id)),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  testWidgets('the range preset inserts the range token into line one', (
    tester,
  ) async {
    await pump(tester, stateOf());
    await tester.tap(
      find.byKey(const Key('vehicle_settings_line_one_preset_range')),
    );
    await tester.pump();
    expect(textOf(tester, 'vehicle_settings_line_one'), '{range} KM');
    verify(
      () => bloc.add(const VehicleSettingsLineOneChanged('{range} KM')),
    ).called(1);
    verifyNever(
      () => bloc.add(any(that: isA<VehicleSettingsLineTwoChanged>())),
    );
  });

  testWidgets('presets append to what is already on the line', (tester) async {
    await pump(tester, stateOf(lineTwo: 'RIDE'));
    await tester.tap(
      find.byKey(const Key('vehicle_settings_line_two_preset_time')),
    );
    await tester.pump();
    expect(textOf(tester, 'vehicle_settings_line_two'), 'RIDE {time}');
    verify(
      () => bloc.add(const VehicleSettingsLineTwoChanged('RIDE {time}')),
    ).called(1);
  });

  testWidgets('every useful token has a preset chip', (tester) async {
    await pump(tester, stateOf());
    for (final name in [
      'range',
      'time',
      'odo',
      'trip',
      'fuel',
      'mileage',
      'temp',
    ]) {
      expect(
        find.byKey(Key('vehicle_settings_line_one_preset_$name')),
        findsOneWidget,
        reason: name,
      );
    }
  });

  testWidgets('a live preview renders the line with sample values', (
    tester,
  ) async {
    await pump(tester, stateOf(lineOne: '{range} KM'));
    expect(find.text('On the display: 142 KM'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('vehicle_settings_line_one')),
        matching: find.byType(EditableText),
      ),
      '{trip} KM',
    );
    await tester.pump();
    expect(find.text('On the display: 36 KM'), findsOneWidget);
  });

  testWidgets('an empty preview says nothing shows yet', (tester) async {
    await pump(tester, stateOf());
    expect(find.text('On the display: nothing yet'), findsNWidgets(2));
  });

  testWidgets('lines longer than the cluster are flagged and cut', (
    tester,
  ) async {
    await pump(tester, stateOf(lineOne: '{odo} KM {trip} KM {range} KM'));
    expect(find.text('On the display: 12450 KM 36 KM 14'), findsOneWidget);
    expect(
      find.text('The display shows only the first 17 characters.'),
      findsOneWidget,
    );
  });

  testWidgets('an empty line on an Ntorq suggests the range preset', (
    tester,
  ) async {
    await pump(tester, stateOf(lineTwo: '{time}'));
    expect(
      find.byKey(const Key('vehicle_settings_line_one_suggestion')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('vehicle_settings_line_two_suggestion')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const Key('vehicle_settings_line_one_preset_range')),
    );
    await tester.pump();
    expect(
      find.byKey(const Key('vehicle_settings_line_one_suggestion')),
      findsNothing,
    );
  });

  testWidgets('other scooters get no range suggestion', (tester) async {
    await pump(tester, stateOf(model: VehicleModel.raider));
    expect(
      find.byKey(const Key('vehicle_settings_line_one_suggestion')),
      findsNothing,
    );
  });

  testWidgets('a preset that would overflow the field is disabled', (
    tester,
  ) async {
    await pump(tester, stateOf(lineOne: List.filled(50, 'A').join()));
    final chip = tester.widget<SaddleChip>(
      find.byKey(const Key('vehicle_settings_line_one_preset_mileage')),
    );
    expect(chip.onSelected, isNull);
    final time = tester.widget<SaddleChip>(
      find.byKey(const Key('vehicle_settings_line_one_preset_time')),
    );
    expect(time.onSelected, isNotNull);
  });

  testWidgets('chips carry semantics identifiers', (tester) async {
    await pump(tester, stateOf());
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.identifier ==
                'vehicle_settings_line_two_preset_range',
      ),
      findsOneWidget,
    );
  });

  testWidgets('inserting a preset gives selection haptic feedback', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester, stateOf());
    await tester.tap(
      find.byKey(const Key('vehicle_settings_line_one_preset_range')),
    );
    await tester.pump();
    expect(haptics, contains('HapticFeedbackType.selectionClick'));
  });

  testWidgets('choosing what stays on the display saves the pick', (
    tester,
  ) async {
    await pump(tester, stateOf());

    await tester.tap(find.byKey(const Key('vehicle_settings_pinned_range')));
    await tester.pump();

    verify(
      () =>
          bloc.add(const VehicleSettingsPinnedDisplayChanged(DisplayPin.range)),
    ).called(1);
  });
}
