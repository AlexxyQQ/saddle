enum AppPermission {
  notification,
  location,
  contacts,
  bluetooth,
  phone,
  sms,
  callLog,
  background,
  notificationListener;

  bool isAvailable({required bool isAndroid}) => switch (this) {
    phone || sms || callLog || background || notificationListener => isAndroid,
    _ => true,
  };

  AppPermission get requestGroup => this == callLog ? phone : this;

  static AppPermission? tryParse(String? value) {
    for (final permission in values) {
      if (permission.name == value) {
        return permission;
      }
    }
    return null;
  }
}
