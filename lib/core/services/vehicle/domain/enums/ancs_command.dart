enum AncsCommand {
  normal(1),
  lastCaller(2);

  const AncsCommand(this.code);

  final int code;
}
