enum ServiceKind {
  free,
  periodic;

  bool get isFree => this == ServiceKind.free;
}
