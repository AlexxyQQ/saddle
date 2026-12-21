import 'package:freezed_annotation/freezed_annotation.dart';

part 'drive_backup_file_model.freezed.dart';
part 'drive_backup_file_model.g.dart';

@freezed
abstract class DriveBackupFileModel with _$DriveBackupFileModel {
  const DriveBackupFileModel._();

  const factory DriveBackupFileModel({
    required String id,
    required String name,
    String? size,
    DateTime? createdTime,
  }) = _DriveBackupFileModel;

  factory DriveBackupFileModel.fromJson(Map<String, dynamic> json) =>
      _$DriveBackupFileModelFromJson(json);

  int? get bytes => size == null ? null : int.tryParse(size!);
}
