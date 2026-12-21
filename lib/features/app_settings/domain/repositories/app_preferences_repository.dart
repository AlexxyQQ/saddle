import '../../../../core/error/typedef.dart';
import '../entities/app_preferences.dart';

abstract interface class IAppPreferencesRepository {
  AppPreferences read();

  ResultFuture<void> setLocaleTag({required String localeTag});

  ResultFuture<void> setHasOnboarded({required bool value});
}
