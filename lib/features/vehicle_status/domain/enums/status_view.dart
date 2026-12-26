enum StatusView {
  unsupported,
  unavailable,
  lastKnown,
  waiting,
  live;

  bool get showsSections => this == lastKnown || this == live;

  bool get isLive => this == live;
}
