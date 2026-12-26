part of 'locale_cubit.dart';

final class LocaleState extends Equatable {
  const LocaleState({
    this.currentLocale = AppLocales.fallback,
    this.followsSystem = false,
  });

  final Locale currentLocale;
  final bool followsSystem;

  @override
  List<Object> get props => [currentLocale, followsSystem];
}
