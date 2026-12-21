import 'package:freezed_annotation/freezed_annotation.dart';

part 'local_backup_file_model.freezed.dart';
part 'local_backup_file_model.g.dart';

@freezed
abstract class LocalBackupFileModel with _$LocalBackupFileModel {
  const factory LocalBackupFileModel({
    required String path,
    required String fileName,
    required int bytes,
    required DateTime createdAt,
  }) = _LocalBackupFileModel;

  factory LocalBackupFileModel.fromJson(Map<String, dynamic> json) =>
      _$LocalBackupFileModelFromJson(json);
}
