import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/config/constants/locales/app_locales.dart';
import 'package:saddle/features/app_settings/data/repositories/app_preferences_repository_impl.dart';
import 'package:saddle/features/app_settings/domain/usecases/get_app_preferences_use_case.dart';
import 'package:saddle/features/app_settings/domain/usecases/set_locale_tag_use_case.dart';
import 'package:saddle/features/app_settings/presentation/bloc/locale_cubit.dart';
import 'package:saddle/features/app_settings/presentation/views/widgets/language_tile.dart';

import '../../../helpers/in_memory_preferences_store.dart';
import '../../helpers/test_app.dart';

void main() {
  late InMemoryPreferencesStore store;
  late LocaleCubit cubit;

  setUpAll(loadTestTranslations);

  setUp(() {
    store = InMemoryPreferencesStore();
    final repository = AppPreferencesRepositoryImpl(store: store);
    cubit = LocaleCubit(
      setLocaleTag: SetLocaleTagUseCase(repository: repository),
      getPreferences: GetAppPreferencesUseCase(repository: repository),
      startLocale: AppLocales.en,
    );
    addTearDown(cubit.close);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider.value(
              value: cubit,
              child: const LanguageTile(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('offers the phone language, English and Nepali', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('language_choice_system')), findsOneWidget);
    expect(find.byKey(const Key('language_choice_english')), findsOneWidget);
    expect(find.byKey(const Key('language_choice_nepali')), findsOneWidget);
    expect(find.text('नेपाली'), findsOneWidget);
  });

  testWidgets('picking Nepali switches the cubit and saves it', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('language_choice_nepali')));
    await tester.pump();
    await tester.pump();

    expect(cubit.state.currentLocale, AppLocales.ne);
    expect(cubit.state.followsSystem, isFalse);
    expect(store.values[AppPreferencesRepositoryImpl.localeKey], 'ne-NP');
  });

  testWidgets('picking the phone language clears the saved choice', (
    tester,
  ) async {
    await cubit.changeLocale(locale: AppLocales.ne);
    await pump(tester);
    await tester.tap(find.byKey(const Key('language_choice_system')));
    await tester.pump();
    await tester.pump();

    expect(cubit.state.followsSystem, isTrue);
    expect(store.values[AppPreferencesRepositoryImpl.localeKey], '');
  });
}
