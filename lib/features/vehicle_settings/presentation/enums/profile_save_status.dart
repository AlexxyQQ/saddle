enum ProfileSaveStatus {
  idle,
  saving,
  saved,
  failed;

  bool get isSaving => this == ProfileSaveStatus.saving;

  bool get isSaved => this == ProfileSaveStatus.saved;

  bool get isFailed => this == ProfileSaveStatus.failed;
}
