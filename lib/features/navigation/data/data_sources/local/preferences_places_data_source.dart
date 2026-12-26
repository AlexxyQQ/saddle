import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../../core/services/logger/data/app_logger.dart';
import '../../../../../core/storage/key_value_stores.dart';
import '../../../domain/entities/places_book.dart';
import '../../models/places_book_model.dart';
import 'places_local_data_source.dart';

@LazySingleton(as: IPlacesLocalDataSource)
class PreferencesPlacesDataSource implements IPlacesLocalDataSource {
  const PreferencesPlacesDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String placesKey = 'navigation.places';
  static const String disclosedKey = 'navigation.disclosed';

  final IPreferencesStore _prefs;

  @override
  PlacesBook read() {
    final disclosed = _prefs.getBool(key: disclosedKey) ?? false;
    final raw = _prefs.getString(key: placesKey);
    if (raw == null) {
      return PlacesBook(disclosed: disclosed);
    }
    try {
      return PlacesBookModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      ).toEntity(disclosed: disclosed);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Saved places unreadable',
        error: error,
        stackTrace: stack,
      );
      return PlacesBook(disclosed: disclosed);
    }
  }

  @override
  Future<void> write({required PlacesBook book}) => _prefs.setString(
    key: placesKey,
    value: jsonEncode(PlacesBookModel.fromEntity(book).toJson()),
  );

  @override
  Future<void> markDisclosed() =>
      _prefs.setBool(key: disclosedKey, value: true);
}
