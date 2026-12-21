enum ServiceStatus {
  done,
  overdue,
  soon,
  upcoming;

  bool get isDone => this == ServiceStatus.done;

  bool get isDue => this == ServiceStatus.overdue || this == ServiceStatus.soon;
}
