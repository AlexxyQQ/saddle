enum CallButton {
  accept(1),
  reject(2),
  rejectWithSms(3),
  voiceAssistant(4);

  const CallButton(this.code);

  final int code;

  static CallButton? fromSwitch({required int? switchStatus}) {
    if (switchStatus == null) {
      return null;
    }
    final action = switchStatus & 0x3F;
    for (final button in values) {
      if (button.code == action) {
        return button;
      }
    }
    return null;
  }
}
